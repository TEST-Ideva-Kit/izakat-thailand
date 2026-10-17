import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../features/ledger/data/encrypted_connection.dart';
import 'key_store.dart';

/// Lifecycle recorded in the non-financial bootstrap marker.
///
/// [deletionPending] is set before the first destructive deletion step and
/// cleared last, so an interrupted deletion resumes before any normal open.
enum DatasetLifecycle { initializing, ready, deletionPending }

/// Non-financial identity of the local dataset, stored outside the encrypted
/// database. It holds a random ID, generation and lifecycle only.
final class DatasetMarker {
  const DatasetMarker({
    required this.datasetId,
    required this.generation,
    required this.lifecycle,
  });

  static const int formatVersion = 1;

  final String datasetId;
  final int generation;
  final DatasetLifecycle lifecycle;

  String get keyAlias => datasetKeyAlias(datasetId, generation);

  DatasetMarker withLifecycle(DatasetLifecycle next) => DatasetMarker(
    datasetId: datasetId,
    generation: generation,
    lifecycle: next,
  );

  String encode() => jsonEncode(<String, Object>{
    'format': formatVersion,
    'datasetId': datasetId,
    'generation': generation,
    'keyAlias': keyAlias,
    'state': lifecycle.name,
  });

  static final RegExp _idPattern = RegExp(r'^[0-9a-f]{32}$');

  /// Whether [id] has the shape of a random dataset ID (32 lowercase hex).
  static bool isValidDatasetId(String id) => _idPattern.hasMatch(id);
  static const Set<String> _fields = {
    'format',
    'datasetId',
    'generation',
    'keyAlias',
    'state',
  };

  /// Parses an untrusted marker. Returns null for any unexpected shape, a
  /// foreign or traversal-like key alias, or an unknown lifecycle state.
  static DatasetMarker? decode(String text) {
    final Object? json;
    try {
      json = jsonDecode(text);
    } on FormatException {
      return null;
    }
    if (json is! Map<String, Object?> ||
        json.length != _fields.length ||
        !json.keys.every(_fields.contains)) {
      return null;
    }
    final format = json['format'];
    final id = json['datasetId'];
    final generation = json['generation'];
    final alias = json['keyAlias'];
    final state = json['state'];
    if (format != formatVersion ||
        id is! String ||
        !_idPattern.hasMatch(id) ||
        generation is! int ||
        generation < 1 ||
        alias != datasetKeyAlias(id, generation)) {
      return null;
    }
    final lifecycle = DatasetLifecycle.values
        .where((value) => value.name == state)
        .firstOrNull;
    if (lifecycle == null) return null;
    return DatasetMarker(
      datasetId: id,
      generation: generation,
      lifecycle: lifecycle,
    );
  }
}

/// Key alias for a dataset generation. Derived only from validated hex ID and
/// integer generation, so it cannot address another app's or dataset's key.
String datasetKeyAlias(String datasetId, int generation) =>
    '$datasetKeyAliasPrefix$datasetId.g$generation';

sealed class MarkerReadResult {
  const MarkerReadResult();
}

final class MarkerMissing extends MarkerReadResult {
  const MarkerMissing();
}

final class MarkerText extends MarkerReadResult {
  const MarkerText(this.text);

  final String text;
}

/// Which database files exist. [present] means a non-empty main file or any
/// sidecar (journal/WAL/SHM) that may hold committed data.
enum DatabaseFiles { none, emptyMainOnly, present }

/// Sanitized storage failure raised by [DatasetFileSystem].
final class DatasetIoException implements Exception {
  const DatasetIoException();

  @override
  String toString() => 'DatasetIoException';
}

/// App-private dataset files. Paths are fixed by the implementation and are
/// never taken from the marker.
abstract interface class DatasetFileSystem {
  String get databasePath;

  Future<MarkerReadResult> readMarker();

  /// Replaces the marker atomically.
  Future<void> writeMarker(String contents);

  Future<DatabaseFiles> databaseFiles();

  /// Fixed app-private dataset directory. Never derived from the marker.
  String get directoryPath;

  /// Names of every entry in the dataset directory except the marker.
  /// An absent directory has no entries.
  Future<List<String>> datasetEntries();

  /// Deletes one entry named by [datasetEntries]. Links are removed without
  /// following them. An already absent entry is not an error.
  Future<void> deleteEntry(String name);

  /// Deletes the marker. An already absent marker is not an error.
  Future<void> deleteMarker();
}

class IoDatasetFileSystem implements DatasetFileSystem {
  IoDatasetFileSystem(this.directory);

  static const String directoryName = 'izakat_dataset';
  static const String markerFileName = 'dataset.marker';
  static const String databaseFileName = 'ledger.db';
  static const List<String> sidecarSuffixes = ['-journal', '-wal', '-shm'];

  /// Dataset directory inside the private application-support directory.
  static Future<IoDatasetFileSystem> appPrivate() async {
    final support = await getApplicationSupportDirectory();
    return IoDatasetFileSystem(Directory(p.join(support.path, directoryName)));
  }

  final Directory directory;

  File get _marker => File(p.join(directory.path, markerFileName));

  @override
  String get databasePath => p.join(directory.path, databaseFileName);

  // `exists()` reports false for paths it cannot stat (for example after a
  // permission failure), which would make an unreadable dataset look absent.
  // Only ENOENT (PathNotFoundException) counts as absence here.

  @override
  Future<MarkerReadResult> readMarker() async {
    try {
      return MarkerText(await _marker.readAsString());
    } on PathNotFoundException {
      return const MarkerMissing();
    } on FileSystemException {
      throw const DatasetIoException();
    } on FormatException {
      return const MarkerText('');
    }
  }

  @override
  Future<void> writeMarker(String contents) async {
    final temp = File('${_marker.path}.tmp');
    try {
      await directory.create(recursive: true);
      await temp.writeAsString(contents, flush: true);
      await temp.rename(_marker.path);
    } on FileSystemException {
      throw const DatasetIoException();
    }
  }

  @override
  Future<DatabaseFiles> databaseFiles() async {
    try {
      for (final suffix in sidecarSuffixes) {
        if (await _lengthOrNull('$databasePath$suffix') != null) {
          return DatabaseFiles.present;
        }
      }
      return switch (await _lengthOrNull(databasePath)) {
        null => DatabaseFiles.none,
        0 => DatabaseFiles.emptyMainOnly,
        _ => DatabaseFiles.present,
      };
    } on FileSystemException {
      throw const DatasetIoException();
    }
  }

  @override
  String get directoryPath => directory.path;

  @override
  Future<List<String>> datasetEntries() async {
    try {
      final names = <String>[];
      await for (final entity in directory.list(followLinks: false)) {
        final name = p.basename(entity.path);
        if (name != markerFileName) names.add(name);
      }
      return names;
    } on PathNotFoundException {
      return const [];
    } on FileSystemException {
      throw const DatasetIoException();
    }
  }

  @override
  Future<void> deleteEntry(String name) async {
    if (name.isEmpty ||
        name == '.' ||
        name == '..' ||
        name == markerFileName ||
        name.contains('/') ||
        name.contains(r'\')) {
      throw const DatasetIoException();
    }
    final path = p.join(directory.path, name);
    try {
      switch (await FileSystemEntity.type(path, followLinks: false)) {
        case FileSystemEntityType.notFound:
          return;
        case FileSystemEntityType.link:
          await Link(path).delete();
        case FileSystemEntityType.directory:
          // Directory.delete does not follow links inside the tree.
          await Directory(path).delete(recursive: true);
        default:
          await File(path).delete();
      }
    } on PathNotFoundException {
      return;
    } on FileSystemException {
      throw const DatasetIoException();
    }
  }

  @override
  Future<void> deleteMarker() async {
    try {
      await _marker.delete();
    } on PathNotFoundException {
      return;
    } on FileSystemException {
      throw const DatasetIoException();
    }
  }

  static Future<int?> _lengthOrNull(String path) async {
    try {
      return await File(path).length();
    } on PathNotFoundException {
      return null;
    }
  }
}

/// Confirms the dataset directory is excluded from OS backups before a new
/// key or database is created in it.
abstract interface class BackupExclusion {
  /// True only when the platform confirms the exclusion. Errors are false.
  Future<bool> datasetDirectoryExcluded();
}

/// iOS: asks the native AppDelegate (method channel) to re-apply and read
/// back `isExcludedFromBackup` on the dataset directory. Android: backup and
/// device-transfer exclusion is declared in the manifest rules, so there is
/// nothing to query at runtime and this returns true. Other hosts (tests)
/// return true.
class PlatformBackupExclusion implements BackupExclusion {
  const PlatformBackupExclusion();

  static const MethodChannel _channel = MethodChannel(
    'com.izakat.mobile/backup_exclusion',
  );

  @override
  Future<bool> datasetDirectoryExcluded() async {
    if (!Platform.isIOS) return true;
    try {
      return await _channel.invokeMethod<bool>('datasetDirectoryExcluded') ==
          true;
    } on Object {
      return false;
    }
  }
}

/// Why the dataset cannot be shown. Every reason preserves files and keys.
enum DatasetUnavailableReason {
  /// Marker exists but is malformed, foreign or has an unknown state.
  markerInvalid,

  /// Database files exist without a marker identity.
  orphanDatabase,

  /// An app-owned dataset key exists without a marker identity.
  orphanKey,

  /// A previous creation stopped before the marker reached `ready`.
  interruptedInitialization,

  /// The marker is `ready` but the database file is absent.
  databaseMissing,

  /// A confirmed deletion was interrupted. It must be resumed (see
  /// `DatasetDeletion`) before the dataset can be opened or replaced.
  deletionPending,
  keyAbsent,
  keyLocked,
  keyCorrupt,
  keyStoreFailure,
  cipherUnavailable,
  decryptionFailed,
  databaseCorrupt,
  ioFailure,
  alreadyOpen,
}

/// Dataset identity without key material, safe to show or log as codes.
final class DatasetIdentity {
  const DatasetIdentity(this.datasetId, this.generation);

  final String datasetId;
  final int generation;

  @override
  bool operator ==(Object other) =>
      other is DatasetIdentity &&
      other.datasetId == datasetId &&
      other.generation == generation;

  @override
  int get hashCode => Object.hash(datasetId, generation);
}

sealed class DatasetState {
  const DatasetState();
}

/// Nothing exists yet. Creation remains an explicit [DatasetBootstrap] call.
final class DatasetEmpty extends DatasetState {
  const DatasetEmpty();
}

final class DatasetOpen extends DatasetState {
  const DatasetOpen(this.identity, this.connection);

  final DatasetIdentity identity;
  final EncryptedLedgerConnection connection;
}

/// The dataset exists or may exist but cannot be read. Exposes no connection,
/// balance or key; recovery is a separate explicit action.
final class DatasetUnavailable extends DatasetState {
  const DatasetUnavailable(this.reason, [this.identity]);

  final DatasetUnavailableReason reason;
  final DatasetIdentity? identity;

  @override
  String toString() => 'DatasetUnavailable(${reason.name})';
}

/// Marker-first bootstrap for the single local dataset.
///
/// [open] only reads. [createDataset] and [resumeInitialization] are the only
/// writers and refuse to run over existing or unidentified files or keys.
///
/// Single flight: the three operations run one at a time on one lock, and a
/// repeated call while the same operation is in flight (a double tap) gets
/// the same result instead of a second creation. Deletion takes the same
/// lock through [runExclusive], so an open that already read `ready` cannot
/// hand out a connection after deletion started.
class DatasetBootstrap {
  DatasetBootstrap({
    required this._files,
    required this._keyStore,
    this._opener = const NativeEncryptedDatabaseOpener(),
    this._backupExclusion = const PlatformBackupExclusion(),
    Random? secureRandom,
  }) : _random = secureRandom ?? Random.secure();

  final DatasetFileSystem _files;
  final KeyStore _keyStore;
  final EncryptedDatabaseOpener _opener;
  final BackupExclusion _backupExclusion;
  final Random _random;
  DatasetOpen? _current;
  Future<void> _lock = Future<void>.value();
  Future<DatasetState>? _opening;
  Future<DatasetState>? _creating;
  Future<DatasetState>? _resuming;

  /// Runs [body] after every earlier bootstrap or deletion step finished.
  Future<T> runExclusive<T>(Future<T> Function() body) {
    final run = _lock.then((_) => body());
    _lock = run.then<void>((_) {}, onError: (Object _) {});
    return run;
  }

  /// Inspects marker, files and key, then opens an existing dataset.
  Future<DatasetState> open() =>
      _opening ??= runExclusive(_openUnlocked)
          .whenComplete(() => _opening = null);

  Future<DatasetState> _openUnlocked() async {
    final current = _current;
    if (current != null && !current.connection.isClosed) return current;

    return _resolve(await _inspect());
  }

  /// Creates a new dataset only when nothing (marker, files or key) exists.
  Future<DatasetState> createDataset() =>
      _creating ??= runExclusive(_createUnlocked)
          .whenComplete(() => _creating = null);

  Future<DatasetState> _createUnlocked() async {
    final current = _current;
    if (current != null && !current.connection.isClosed) return current;

    final inspected = await _inspect();
    if (inspected is! _Terminal || inspected.state is! DatasetEmpty) {
      return _resolve(inspected);
    }
    if (!await _excludedFromBackup()) {
      return const DatasetUnavailable(DatasetUnavailableReason.ioFailure);
    }

    final marker = DatasetMarker(
      datasetId: _randomHex(16),
      generation: 1,
      lifecycle: DatasetLifecycle.initializing,
    );
    final identity = DatasetIdentity(marker.datasetId, marker.generation);
    if (!await _writeMarker(marker)) {
      return const DatasetUnavailable(DatasetUnavailableReason.ioFailure);
    }
    final key = generateDatasetKey(_random);
    final written = await _writeKey(marker.keyAlias, key);
    if (written != null) return DatasetUnavailable(written, identity);
    return _finishInitialization(marker, key);
  }

  /// Explicitly retries an interrupted creation bound to the same marker.
  /// A key is generated only when neither key nor database content exists.
  Future<DatasetState> resumeInitialization() =>
      _resuming ??= runExclusive(_resumeUnlocked)
          .whenComplete(() => _resuming = null);

  Future<DatasetState> _resumeUnlocked() async {
    final current = _current;
    if (current != null && !current.connection.isClosed) return current;

    final inspected = await _inspect();
    if (inspected is! _InitializingDataset) return _resolve(inspected);
    final marker = inspected.marker;
    final identity = DatasetIdentity(marker.datasetId, marker.generation);
    if (!await _excludedFromBackup()) {
      return DatasetUnavailable(DatasetUnavailableReason.ioFailure, identity);
    }
    final DatabaseFiles files;
    try {
      files = await _files.databaseFiles();
    } on Object {
      return DatasetUnavailable(DatasetUnavailableReason.ioFailure, identity);
    }
    final Uint8List key;
    switch (await _readKey(marker.keyAlias)) {
      case KeyPresent(key: final existing):
        key = existing;
      case KeyAbsent():
        if (files == DatabaseFiles.present) {
          return DatasetUnavailable(
            DatasetUnavailableReason.keyAbsent,
            identity,
          );
        }
        key = generateDatasetKey(_random);
        final written = await _writeKey(marker.keyAlias, key);
        if (written != null) return DatasetUnavailable(written, identity);
      case final KeyReadResult failure:
        return DatasetUnavailable(_keyFailureReason(failure), identity);
    }
    return _finishInitialization(marker, key);
  }

  Future<bool> _excludedFromBackup() async {
    try {
      return await _backupExclusion.datasetDirectoryExcluded();
    } on Object {
      return false;
    }
  }

  /// Closes the open connection, if any. Does not take the lock, so
  /// deletion can quiesce from inside [runExclusive].
  Future<void> close() async {
    final current = _current;
    _current = null;
    await current?.connection.close();
  }

  Future<DatasetState> _resolve(_Inspection inspected) async =>
      switch (inspected) {
        _Terminal(:final state) => state,
        _InitializingDataset(:final marker) => DatasetUnavailable(
          DatasetUnavailableReason.interruptedInitialization,
          DatasetIdentity(marker.datasetId, marker.generation),
        ),
        _ReadyDataset(:final marker) => await _openReady(marker),
      };

  Future<DatasetState> _finishInitialization(
    DatasetMarker marker,
    Uint8List key,
  ) async {
    final identity = DatasetIdentity(marker.datasetId, marker.generation);
    final result = await _openDatabase(key, EncryptedOpenMode.createNew);
    switch (result) {
      case EncryptedOpenFailed(:final failure):
        return DatasetUnavailable(_openFailureReason(failure), identity);
      case EncryptedOpenSuccess(:final connection):
        if (!await _writeMarker(marker.withLifecycle(DatasetLifecycle.ready))) {
          await connection.close();
          return DatasetUnavailable(
            DatasetUnavailableReason.ioFailure,
            identity,
          );
        }
        return _current = DatasetOpen(identity, connection);
    }
  }

  Future<DatasetState> _openReady(DatasetMarker marker) async {
    final identity = DatasetIdentity(marker.datasetId, marker.generation);
    final DatabaseFiles files;
    try {
      files = await _files.databaseFiles();
    } on Object {
      return DatasetUnavailable(DatasetUnavailableReason.ioFailure, identity);
    }
    if (files == DatabaseFiles.none) {
      return DatasetUnavailable(
        DatasetUnavailableReason.databaseMissing,
        identity,
      );
    }
    final keyResult = await _readKey(marker.keyAlias);
    if (keyResult is! KeyPresent) {
      return DatasetUnavailable(_keyFailureReason(keyResult), identity);
    }
    final result = await _openDatabase(
      keyResult.key,
      EncryptedOpenMode.openExisting,
    );
    return switch (result) {
      EncryptedOpenFailed(:final failure) => DatasetUnavailable(
        _openFailureReason(failure),
        identity,
      ),
      EncryptedOpenSuccess(:final connection) => _current = DatasetOpen(
        identity,
        connection,
      ),
    };
  }

  /// Opens the database and clears this copy of the key afterwards.
  Future<EncryptedOpenResult> _openDatabase(
    Uint8List key,
    EncryptedOpenMode mode,
  ) async {
    try {
      return await _opener.open(_files.databasePath, key, mode);
    } on Object {
      return const EncryptedOpenFailed(EncryptedOpenFailure.ioFailure);
    } finally {
      key.fillRange(0, key.length, 0);
    }
  }

  Future<_Inspection> _inspect() async {
    final MarkerReadResult markerRead;
    try {
      markerRead = await _files.readMarker();
    } on Object {
      return const _Terminal(
        DatasetUnavailable(DatasetUnavailableReason.ioFailure),
      );
    }
    switch (markerRead) {
      case MarkerMissing():
        return _Terminal(await _inspectWithoutMarker());
      case MarkerText(:final text):
        final marker = DatasetMarker.decode(text);
        if (marker == null) {
          return const _Terminal(
            DatasetUnavailable(DatasetUnavailableReason.markerInvalid),
          );
        }
        return switch (marker.lifecycle) {
          DatasetLifecycle.initializing => _InitializingDataset(marker),
          DatasetLifecycle.ready => _ReadyDataset(marker),
          DatasetLifecycle.deletionPending => _Terminal(
            DatasetUnavailable(
              DatasetUnavailableReason.deletionPending,
              DatasetIdentity(marker.datasetId, marker.generation),
            ),
          ),
        };
    }
  }

  Future<DatasetState> _inspectWithoutMarker() async {
    try {
      if (await _files.databaseFiles() != DatabaseFiles.none) {
        return const DatasetUnavailable(
          DatasetUnavailableReason.orphanDatabase,
        );
      }
    } on Object {
      return const DatasetUnavailable(DatasetUnavailableReason.ioFailure);
    }
    final KeyAliasListResult aliases;
    try {
      aliases = await _keyStore.listDatasetAliases();
    } on Object {
      return const DatasetUnavailable(DatasetUnavailableReason.keyStoreFailure);
    }
    return switch (aliases) {
      KeyAliases(aliases: final found) when found.isEmpty =>
        const DatasetEmpty(),
      KeyAliases() => const DatasetUnavailable(
        DatasetUnavailableReason.orphanKey,
      ),
      KeyAliasesLocked() => const DatasetUnavailable(
        DatasetUnavailableReason.keyLocked,
      ),
      KeyAliasesFailed() => const DatasetUnavailable(
        DatasetUnavailableReason.keyStoreFailure,
      ),
    };
  }

  Future<bool> _writeMarker(DatasetMarker marker) async {
    try {
      await _files.writeMarker(marker.encode());
      return true;
    } on Object {
      return false;
    }
  }

  Future<KeyReadResult> _readKey(String alias) async {
    try {
      return await _keyStore.read(alias);
    } on Object {
      return const KeyStoreFailure();
    }
  }

  /// Returns null on success, otherwise the unavailable reason.
  Future<DatasetUnavailableReason?> _writeKey(
    String alias,
    Uint8List key,
  ) async {
    final KeyWriteResult result;
    try {
      result = await _keyStore.write(alias, key);
    } on Object {
      return DatasetUnavailableReason.keyStoreFailure;
    }
    return switch (result) {
      KeyWriteResult.written => null,
      KeyWriteResult.locked => DatasetUnavailableReason.keyLocked,
      KeyWriteResult.failed => DatasetUnavailableReason.keyStoreFailure,
    };
  }

  String _randomHex(int bytes) {
    final buffer = StringBuffer();
    for (var i = 0; i < bytes; i++) {
      buffer.write(_random.nextInt(256).toRadixString(16).padLeft(2, '0'));
    }
    return buffer.toString();
  }
}

DatasetUnavailableReason _keyFailureReason(KeyReadResult result) =>
    switch (result) {
      KeyAbsent() => DatasetUnavailableReason.keyAbsent,
      KeyLocked() => DatasetUnavailableReason.keyLocked,
      KeyCorrupt() => DatasetUnavailableReason.keyCorrupt,
      KeyStoreFailure() ||
      KeyPresent() => DatasetUnavailableReason.keyStoreFailure,
    };

DatasetUnavailableReason _openFailureReason(EncryptedOpenFailure failure) =>
    switch (failure) {
      EncryptedOpenFailure.cipherUnavailable =>
        DatasetUnavailableReason.cipherUnavailable,
      EncryptedOpenFailure.decryptionFailed =>
        DatasetUnavailableReason.decryptionFailed,
      EncryptedOpenFailure.databaseCorrupt =>
        DatasetUnavailableReason.databaseCorrupt,
      EncryptedOpenFailure.databaseMissing =>
        DatasetUnavailableReason.databaseMissing,
      EncryptedOpenFailure.ioFailure => DatasetUnavailableReason.ioFailure,
      EncryptedOpenFailure.alreadyOpen => DatasetUnavailableReason.alreadyOpen,
    };

sealed class _Inspection {
  const _Inspection();
}

final class _Terminal extends _Inspection {
  const _Terminal(this.state);

  final DatasetState state;
}

final class _InitializingDataset extends _Inspection {
  const _InitializingDataset(this.marker);

  final DatasetMarker marker;
}

final class _ReadyDataset extends _Inspection {
  const _ReadyDataset(this.marker);

  final DatasetMarker marker;
}
