// Real SQLite3MultipleCiphers tests on the development host (macOS VM via the
// sqlite3 build hook). They complement, not replace, the device tests in
// integration_test/encrypted_storage_test.dart.
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/ledger/data/encrypted_connection.dart';
import 'package:mobile/platform/dataset_bootstrap.dart';
import 'package:mobile/platform/key_store.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart' as plain;

import '../support/storage_fakes.dart';

const String syntheticMarker = 'SYNTHETIC-T003-MARKER-7f3a';

/// Minimal schema-owning user for the spike; real tables arrive later.
class _ProbeDatabase extends GeneratedDatabase {
  _ProbeDatabase(super.executor);

  @override
  int get schemaVersion => 1;

  @override
  Iterable<TableInfo<Table, Object?>> get allTables => const [];

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => customStatement(
      'CREATE TABLE synthetic_probe (id INTEGER PRIMARY KEY, label TEXT)',
    ),
  );

  Future<void> insertSynthetic(int count) => transaction(() async {
    for (var i = 0; i < count; i++) {
      await customInsert(
        'INSERT INTO synthetic_probe (label) VALUES (?)',
        variables: [Variable.withString('$syntheticMarker-$i-${'x' * 120}')],
      );
    }
  });

  Future<int> count() async {
    final row = await customSelect('SELECT count(*) AS c FROM synthetic_probe')
        .getSingle();
    return row.read<int>('c');
  }
}

Uint8List _key(int seed) =>
    Uint8List.fromList(List<int>.generate(32, (i) => (i * 7 + seed) & 0xff));

bool _contains(List<int> haystack, List<int> needle) {
  outer:
  for (var i = 0; i + needle.length <= haystack.length; i++) {
    for (var j = 0; j < needle.length; j++) {
      if (haystack[i + j] != needle[j]) continue outer;
    }
    return true;
  }
  return false;
}

void main() {
  // Each _ProbeDatabase wraps its own connection; the warning targets reuse.
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  const opener = NativeEncryptedDatabaseOpener();
  late Directory dir;
  late String dbPath;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('izakat_t003_');
    dbPath = p.join(dir.path, 'ledger.db');
  });

  tearDown(() async {
    await dir.delete(recursive: true);
  });

  Future<EncryptedLedgerConnection> openOk(
    Uint8List key,
    EncryptedOpenMode mode,
  ) async {
    final result = await opener.open(dbPath, Uint8List.fromList(key), mode);
    expect(result, isA<EncryptedOpenSuccess>(), reason: '$result');
    return (result as EncryptedOpenSuccess).connection;
  }

  Future<void> createWithRows(Uint8List key, int rows) async {
    final handle = await openOk(key, EncryptedOpenMode.createNew);
    final db = _ProbeDatabase(handle.connection);
    await db.insertSynthetic(rows);
    expect(await db.count(), rows);
    await handle.close();
  }

  Future<EncryptedOpenFailure?> failureOf(
    Uint8List key,
    EncryptedOpenMode mode,
  ) async {
    final result = await opener.open(dbPath, Uint8List.fromList(key), mode);
    if (result is EncryptedOpenSuccess) {
      await result.connection.close();
      return null;
    }
    return (result as EncryptedOpenFailed).failure;
  }

  test('cipher guard rejects an upstream-SQLite PRAGMA cipher result', () {
    expect(isCipherReported(const []), isFalse);
    expect(
      isCipherReported(const [
        {'cipher': ''},
      ]),
      isFalse,
    );
    expect(
      isCipherReported(const [
        {'cipher': null},
      ]),
      isFalse,
    );
    expect(
      isCipherReported(const [
        {'cipher': 'chacha20'},
      ]),
      isTrue,
    );
  });

  test(
    'right key round-trips; file has no plaintext header or marker',
    () async {
      final key = _key(1);
      await createWithRows(key, 50);

      final bytes = await File(dbPath).readAsBytes();
      expect(bytes.length, greaterThan(4096));
      expect(_contains(bytes, 'SQLite format 3'.codeUnits), isFalse);
      expect(_contains(bytes, syntheticMarker.codeUnits), isFalse);
      expect(_contains(bytes, 'synthetic_probe'.codeUnits), isFalse);
      expect(_contains(bytes, encodeDatasetKey(key).codeUnits), isFalse);

      final handle = await openOk(key, EncryptedOpenMode.openExisting);
      expect(await _ProbeDatabase(handle.connection).count(), 50);
      await handle.close();
    },
  );

  test(
    'wrong key fails as decryptionFailed and leaves file unchanged',
    () async {
      await createWithRows(_key(1), 10);
      final before = await File(dbPath).readAsBytes();
      expect(
        await failureOf(_key(2), EncryptedOpenMode.openExisting),
        EncryptedOpenFailure.decryptionFailed,
      );
      expect(
        await failureOf(_key(2), EncryptedOpenMode.createNew),
        EncryptedOpenFailure.decryptionFailed,
        reason: 'createNew must not overwrite an existing encrypted file',
      );
      expect(await File(dbPath).readAsBytes(), before);
      final handle = await openOk(_key(1), EncryptedOpenMode.openExisting);
      expect(await _ProbeDatabase(handle.connection).count(), 10);
      await handle.close();
    },
  );

  test('openExisting never creates a missing file', () async {
    expect(
      await failureOf(_key(1), EncryptedOpenMode.openExisting),
      EncryptedOpenFailure.databaseMissing,
    );
    expect(File(dbPath).existsSync(), isFalse);
  });

  test('damaged first page with valid key is unavailable', () async {
    await createWithRows(_key(1), 10);
    final length = await File(dbPath).length();
    final raf = await File(dbPath).open(mode: FileMode.append);
    await raf.setPosition(100);
    await raf.writeFrom(List<int>.filled(64, 0xAA));
    await raf.close();
    final damaged = await File(dbPath).readAsBytes();
    expect(damaged.length, length, reason: 'damage is in place');
    expect(damaged.sublist(100, 164), everyElement(0xAA));
    final failure = await failureOf(_key(1), EncryptedOpenMode.openExisting);
    expect(failure, EncryptedOpenFailure.decryptionFailed);
    expect(await File(dbPath).readAsBytes(), damaged);
  });

  test('damaged later page with valid key is databaseCorrupt', () async {
    await createWithRows(_key(1), 200);
    final length = await File(dbPath).length();
    expect(length, greaterThan(4096 * 4));
    final raf = await File(dbPath).open(mode: FileMode.append);
    await raf.setPosition(4096 * 3 + 200);
    await raf.writeFrom(List<int>.filled(64, 0x55));
    await raf.close();
    final damaged = await File(dbPath).readAsBytes();
    expect(damaged.length, length, reason: 'damage is in place');
    expect(
      await failureOf(_key(1), EncryptedOpenMode.openExisting),
      EncryptedOpenFailure.databaseCorrupt,
    );
    expect(await File(dbPath).readAsBytes(), damaged);
  });

  test('unreadable file is ioFailure and preserved', () async {
    await createWithRows(_key(1), 10);
    final before = await File(dbPath).readAsBytes();
    await Process.run('chmod', ['000', dbPath]);
    try {
      expect(
        await failureOf(_key(1), EncryptedOpenMode.openExisting),
        EncryptedOpenFailure.ioFailure,
      );
    } finally {
      await Process.run('chmod', ['600', dbPath]);
    }
    expect(await File(dbPath).readAsBytes(), before);
  });

  test('only one owner may hold the file open', () async {
    final handle = await openOk(_key(1), EncryptedOpenMode.createNew);
    expect(
      await failureOf(_key(1), EncryptedOpenMode.openExisting),
      EncryptedOpenFailure.alreadyOpen,
    );
    await handle.close();
    final reopened = await openOk(_key(1), EncryptedOpenMode.openExisting);
    await reopened.close();
  });

  group('bootstrap over real files and cipher (fake key store)', () {
    late StorageEvents events;
    late FakeKeyStore keys;
    late IoDatasetFileSystem files;

    setUp(() {
      events = StorageEvents();
      keys = FakeKeyStore(events);
      files = IoDatasetFileSystem(Directory(p.join(dir.path, 'dataset')));
    });

    DatasetBootstrap bootstrap() =>
        DatasetBootstrap(files: files, keyStore: keys);

    test('create, close, reopen; marker holds no key material', () async {
      final first = bootstrap();
      final created = await first.createDataset();
      expect(created, isA<DatasetOpen>());
      await _ProbeDatabase((created as DatasetOpen).connection.connection)
          .insertSynthetic(5);
      await first.close();

      final marker = await File(
        p.join(files.directory.path, IoDatasetFileSystem.markerFileName),
      ).readAsString();
      final key = keys.keys.values.single;
      expect(marker, isNot(contains(encodeDatasetKey(key))));
      expect(DatasetMarker.decode(marker)!.lifecycle, DatasetLifecycle.ready);

      final second = bootstrap();
      final reopened = await second.open();
      expect(reopened, isA<DatasetOpen>());
      expect(
        await _ProbeDatabase((reopened as DatasetOpen).connection.connection)
            .count(),
        5,
      );
      await second.close();
    });

    test('wrong and absent key keep files and never create a new DB', () async {
      final first = bootstrap();
      await first.createDataset();
      await first.close();
      final alias = keys.keys.keys.single;
      final original = keys.keys[alias]!;
      final dbBytes = await File(files.databasePath).readAsBytes();

      keys.keys[alias] = _key(99);
      final wrong = await bootstrap().open();
      expect(
        (wrong as DatasetUnavailable).reason,
        DatasetUnavailableReason.decryptionFailed,
      );
      final wrongCreate = await bootstrap().createDataset();
      expect(wrongCreate, isA<DatasetUnavailable>());

      keys.keys.remove(alias);
      final absent = await bootstrap().open();
      expect(
        (absent as DatasetUnavailable).reason,
        DatasetUnavailableReason.keyAbsent,
      );
      expect(await File(files.databasePath).readAsBytes(), dbBytes);

      keys.keys[alias] = original;
      final restored = bootstrap();
      expect(await restored.open(), isA<DatasetOpen>());
      await restored.close();
    });

    test('database removed behind a ready marker is not recreated', () async {
      final first = bootstrap();
      await first.createDataset();
      await first.close();
      await File(files.databasePath).delete();
      final state = await bootstrap().open();
      expect(
        (state as DatasetUnavailable).reason,
        DatasetUnavailableReason.databaseMissing,
      );
      expect(File(files.databasePath).existsSync(), isFalse);
    });

    test('unreadable marker directory is ioFailure, never empty', () async {
      final first = bootstrap();
      await first.createDataset();
      await first.close();
      await Process.run('chmod', ['000', files.directory.path]);
      try {
        final state = await bootstrap().createDataset();
        expect(
          (state as DatasetUnavailable).reason,
          DatasetUnavailableReason.ioFailure,
        );
      } finally {
        await Process.run('chmod', ['700', files.directory.path]);
      }
      final restored = bootstrap();
      expect(await restored.open(), isA<DatasetOpen>());
      await restored.close();
    });
  });

  test('a plaintext SQLite file at the dataset path is rejected, unchanged '
      '(security review regression)', () async {
    // Written without any key: an ordinary, unencrypted SQLite database.
    final db = plain.sqlite3.open(dbPath);
    db.execute('CREATE TABLE synthetic_probe (label TEXT)');
    db.execute("INSERT INTO synthetic_probe VALUES ('$syntheticMarker')");
    db.close();
    final before = File(dbPath).readAsBytesSync();
    expect(String.fromCharCodes(before.take(15)), 'SQLite format 3');
    for (final mode in EncryptedOpenMode.values) {
      final failure = await failureOf(_key(1), mode);
      expect(
        failure,
        anyOf(
          EncryptedOpenFailure.decryptionFailed,
          EncryptedOpenFailure.databaseCorrupt,
        ),
        reason: mode.name,
      );
    }
    expect(File(dbPath).readAsBytesSync(), before);
  });
}
