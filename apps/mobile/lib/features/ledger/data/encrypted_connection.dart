import 'dart:async';
import 'dart:io';
import 'dart:isolate';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:drift/isolate.dart';
import 'package:drift/native.dart';
import 'package:sqlite3/sqlite3.dart';

import '../../../platform/key_store.dart';

/// Non-financial SQLite `application_id` identifying a JaiZakat ledger file.
const int ledgerApplicationId = 0x495a4b31;

/// Cipher pinned for every dataset (SQLite3MultipleCiphers ChaCha20-Poly1305).
const String ledgerCipherName = 'chacha20';

enum EncryptedOpenMode {
  /// Create the file if it is absent. Only used for a genuinely new dataset or
  /// an explicit initialization retry bound to the same marker identity.
  createNew,

  /// The file must already exist; SQLite is never allowed to create it.
  openExisting,
}

/// Sanitized open failure. No variant carries SQL, platform text or key data.
enum EncryptedOpenFailure {
  /// The loaded SQLite library is not SQLite3MultipleCiphers. Plaintext SQLite
  /// is never used as a fallback.
  cipherUnavailable,

  /// The first page could not be decrypted: wrong key or damaged header.
  decryptionFailed,

  /// The key was accepted but the content is not a valid ledger database.
  databaseCorrupt,

  /// [EncryptedOpenMode.openExisting] was requested for an absent file.
  databaseMissing,

  /// The file or its directory could not be read or written.
  ioFailure,

  /// This process already owns an open connection to the same file.
  alreadyOpen,
}

sealed class EncryptedOpenResult {
  const EncryptedOpenResult();
}

final class EncryptedOpenSuccess extends EncryptedOpenResult {
  const EncryptedOpenSuccess(this.connection);

  final EncryptedLedgerConnection connection;
}

final class EncryptedOpenFailed extends EncryptedOpenResult {
  const EncryptedOpenFailed(this.failure);

  final EncryptedOpenFailure failure;

  @override
  String toString() => 'EncryptedOpenFailed(${failure.name})';
}

/// Opens an encrypted ledger database. Abstracted so the bootstrap state
/// machine can be exercised without native SQLite.
abstract interface class EncryptedDatabaseOpener {
  Future<EncryptedOpenResult> open(
    String path,
    Uint8List key,
    EncryptedOpenMode mode,
  );
}

/// Open connection owned by one background isolate. Use [connection] as the
/// executor of a Drift database; close through [close] to release ownership.
class EncryptedLedgerConnection {
  EncryptedLedgerConnection._(this.path, this.connection);

  /// Wraps an arbitrary executor so state-machine tests need no native SQLite.
  @visibleForTesting
  EncryptedLedgerConnection.forTesting(this.path, this.connection);

  final String path;
  final DatabaseConnection connection;
  bool _closed = false;

  bool get isClosed => _closed;

  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    try {
      await connection.close();
    } finally {
      NativeEncryptedDatabaseOpener._ownedPaths.remove(path);
    }
  }
}

/// Opens SQLite3MultipleCiphers databases on a dedicated background isolate.
///
/// The background isolate is the only owner of the native handle. Before any
/// schema access it verifies, in all build modes, that the cipher extension is
/// active, pins the cipher, applies the key, reads the encrypted header and
/// runs `PRAGMA quick_check`. Only after every check passes is the handle
/// served to Drift. Failures are reported as [EncryptedOpenFailure] codes.
class NativeEncryptedDatabaseOpener implements EncryptedDatabaseOpener {
  const NativeEncryptedDatabaseOpener();

  static final Set<String> _ownedPaths = <String>{};

  /// Whether this process currently owns an open connection to [path].
  /// Deletion refuses to remove files while a connection is open.
  static bool isOwned(String path) =>
      _ownedPaths.contains(File(path).absolute.path);

  @override
  Future<EncryptedOpenResult> open(
    String path,
    Uint8List key,
    EncryptedOpenMode mode,
  ) async {
    final absolute = File(path).absolute.path;
    if (!_ownedPaths.add(absolute)) {
      return const EncryptedOpenFailed(EncryptedOpenFailure.alreadyOpen);
    }
    try {
      final result = await _openInBackground(absolute, key, mode);
      if (result is! EncryptedOpenSuccess) _ownedPaths.remove(absolute);
      return result;
    } on Object {
      _ownedPaths.remove(absolute);
      return const EncryptedOpenFailed(EncryptedOpenFailure.ioFailure);
    }
  }

  static Future<EncryptedOpenResult> _openInBackground(
    String path,
    Uint8List key,
    EncryptedOpenMode mode,
  ) async {
    final reply = ReceivePort('encrypted ledger open');
    try {
      await Isolate.spawn(
        _ownerIsolateMain,
        _OpenRequest(reply.sendPort, path, Uint8List.fromList(key), mode),
        onExit: reply.sendPort,
        onError: reply.sendPort,
        debugName: 'encrypted ledger owner',
      );
      final message = await reply.first;
      if (message is DriftIsolate) {
        final DatabaseConnection connection;
        try {
          connection = await message.connect(singleClientMode: true);
        } on Object {
          // Do not leave a verified handle open without an owner.
          await message.shutdownAll().catchError((Object _) {});
          rethrow;
        }
        return EncryptedOpenSuccess(
          EncryptedLedgerConnection._(path, connection),
        );
      }
      if (message is int && message < EncryptedOpenFailure.values.length) {
        return EncryptedOpenFailed(EncryptedOpenFailure.values[message]);
      }
      // Unexpected isolate exit or uncaught error: never inspect its text.
      return const EncryptedOpenFailed(EncryptedOpenFailure.ioFailure);
    } finally {
      reply.close();
    }
  }
}

/// Returns true only when `PRAGMA cipher` reports an active cipher. Upstream
/// SQLite does not implement this pragma and returns no rows.
bool isCipherReported(List<Map<String, Object?>> pragmaCipherRows) {
  if (pragmaCipherRows.isEmpty) return false;
  final value = pragmaCipherRows.first.values.firstOrNull;
  return value is String && value.isNotEmpty;
}

final class _OpenRequest {
  const _OpenRequest(this.reply, this.path, this.key, this.mode);

  final SendPort reply;
  final String path;
  final Uint8List key;
  final EncryptedOpenMode mode;
}

enum _Stage { open, cipher, key, header, integrity }

final class _OpenFailure implements Exception {
  const _OpenFailure(this.failure);

  final EncryptedOpenFailure failure;
}

void _ownerIsolateMain(_OpenRequest request) {
  final Database db;
  try {
    db = _openVerified(request);
  } on _OpenFailure catch (failure) {
    request.reply.send(failure.failure.index);
    return;
  }
  final driftIsolate = DriftIsolate.inCurrent(
    () => NativeDatabase.opened(db),
    killIsolateWhenDone: true,
  );
  request.reply.send(driftIsolate);
}

Database _openVerified(_OpenRequest request) {
  if (request.mode == EncryptedOpenMode.openExisting) {
    // Only ENOENT means missing; an unreadable path is an I/O failure.
    try {
      File(request.path).lengthSync();
    } on PathNotFoundException {
      throw const _OpenFailure(EncryptedOpenFailure.databaseMissing);
    } on FileSystemException {
      throw const _OpenFailure(EncryptedOpenFailure.ioFailure);
    }
  }
  var stage = _Stage.open;
  Database? db;
  try {
    db = sqlite3.open(
      request.path,
      mode: request.mode == EncryptedOpenMode.createNew
          ? OpenMode.readWriteCreate
          : OpenMode.readWrite,
    );

    stage = _Stage.cipher;
    if (!isCipherReported(db.select('PRAGMA cipher'))) {
      throw const _OpenFailure(EncryptedOpenFailure.cipherUnavailable);
    }
    db.execute("PRAGMA cipher = '$ledgerCipherName'");
    final active = db.select('PRAGMA cipher');
    if (!isCipherReported(active) ||
        active.first.values.first != ledgerCipherName) {
      throw const _OpenFailure(EncryptedOpenFailure.cipherUnavailable);
    }

    stage = _Stage.key;
    // Hex digits only, so the literal cannot alter the statement. The
    // statement is never logged.
    db.execute("PRAGMA hexkey = '${encodeDatasetKey(request.key)}'");
    request.key.fillRange(0, request.key.length, 0);

    stage = _Stage.header;
    final applicationId = _readInt(db, 'PRAGMA application_id');
    if (applicationId != ledgerApplicationId) {
      final emptyNewFile =
          request.mode == EncryptedOpenMode.createNew &&
          applicationId == 0 &&
          _readInt(db, 'SELECT count(*) FROM sqlite_master') == 0;
      if (!emptyNewFile) {
        throw const _OpenFailure(EncryptedOpenFailure.databaseCorrupt);
      }
      db.execute('PRAGMA application_id = $ledgerApplicationId');
    }

    stage = _Stage.integrity;
    final check = db.select('PRAGMA quick_check');
    if (check.length != 1 || check.first.values.first != 'ok') {
      throw const _OpenFailure(EncryptedOpenFailure.databaseCorrupt);
    }

    // Temporary tables, indices and sort spills stay in memory, so no
    // unencrypted temporary file is written outside the dataset files.
    db.execute('PRAGMA temp_store = MEMORY');
    if (_readInt(db, 'PRAGMA temp_store') != _tempStoreMemory) {
      throw const _OpenFailure(EncryptedOpenFailure.ioFailure);
    }
    if (Platform.isAndroid) {
      // The Android rollback journal exposed the schema during a write.
      // Use the encrypted WAL path and sync every committed transaction.
      final mode = db.select('PRAGMA journal_mode = WAL').single.values.single;
      if (mode != 'wal') {
        throw const _OpenFailure(EncryptedOpenFailure.ioFailure);
      }
      db.execute('PRAGMA synchronous = FULL');
      if (_readInt(db, 'PRAGMA synchronous') != 2) {
        throw const _OpenFailure(EncryptedOpenFailure.ioFailure);
      }
    }
    return db;
  } on _OpenFailure {
    db?.close();
    rethrow;
  } on SqliteException catch (e) {
    db?.close();
    throw _OpenFailure(_classify(stage, e.resultCode));
  } on Object {
    db?.close();
    throw _OpenFailure(
      stage == _Stage.cipher
          ? EncryptedOpenFailure.cipherUnavailable
          : EncryptedOpenFailure.ioFailure,
    );
  }
}

/// `PRAGMA temp_store` value for MEMORY.
const int _tempStoreMemory = 2;

// SQLite primary result codes.
const int _sqlitePerm = 3;
const int _sqliteBusy = 5;
const int _sqliteLocked = 6;
const int _sqliteNoMem = 7;
const int _sqliteReadOnly = 8;
const int _sqliteIoErr = 10;
const int _sqliteCorrupt = 11;
const int _sqliteFull = 13;
const int _sqliteCantOpen = 14;

const Set<int> _ioCodes = {
  _sqlitePerm,
  _sqliteBusy,
  _sqliteLocked,
  _sqliteNoMem,
  _sqliteReadOnly,
  _sqliteIoErr,
  _sqliteFull,
  _sqliteCantOpen,
};

EncryptedOpenFailure _classify(_Stage stage, int resultCode) {
  if (_ioCodes.contains(resultCode)) return EncryptedOpenFailure.ioFailure;
  switch (stage) {
    case _Stage.open:
      return EncryptedOpenFailure.ioFailure;
    case _Stage.cipher:
      return EncryptedOpenFailure.cipherUnavailable;
    case _Stage.key:
    case _Stage.header:
      return resultCode == _sqliteCorrupt
          ? EncryptedOpenFailure.databaseCorrupt
          : EncryptedOpenFailure.decryptionFailed;
    case _Stage.integrity:
      // The key already decrypted page 1, so later unreadable pages
      // (including NOTADB/authentication failures) are corruption.
      return EncryptedOpenFailure.databaseCorrupt;
  }
}

int _readInt(Database db, String sql) {
  final value = db.select(sql).first.values.first;
  if (value is! int) {
    throw const _OpenFailure(EncryptedOpenFailure.databaseCorrupt);
  }
  return value;
}
