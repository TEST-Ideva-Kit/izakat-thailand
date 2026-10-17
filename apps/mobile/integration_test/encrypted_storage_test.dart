// T003 device storage spike: SQLite3MultipleCiphers, platform secure storage
// and app-private files on a real Android/iOS runtime. Synthetic data only.
//
// Run: flutter test integration_test/encrypted_storage_test.dart -d <device>
import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mobile/features/ledger/data/encrypted_connection.dart';
import 'package:mobile/platform/dataset_bootstrap.dart';
import 'package:mobile/platform/key_store.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../test/support/posix_mode.dart';

const String syntheticMarker = 'SYNTHETIC-T003-MARKER-7f3a';

/// The production secure-storage configuration (one shared constant).
const FlutterSecureStorage secureStorage = datasetSecureStorage;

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

Future<void> _removeAllDatasetKeys() async {
  final all = await secureStorage.readAll();
  for (final alias in all.keys) {
    if (alias.startsWith(datasetKeyAliasPrefix)) {
      await secureStorage.delete(key: alias);
    }
  }
}

/// Runs [body] while capturing `print`/`debugPrint` output.
Future<T> _capturingLogs<T>(List<String> log, Future<T> Function() body) {
  final previous = debugPrint;
  debugPrint = (String? message, {int? wrapWidth}) => log.add('$message');
  return runZoned(
    body,
    zoneSpecification: ZoneSpecification(
      print: (self, parent, zone, line) => log.add(line),
    ),
  ).whenComplete(() => debugPrint = previous);
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  final keyStore = SecureKeyStore(secureStorage);
  late Directory root;
  late IoDatasetFileSystem files;

  DatasetBootstrap bootstrap([IoDatasetFileSystem? other]) =>
      DatasetBootstrap(files: other ?? files, keyStore: keyStore);

  Future<void> createWithRows(int rows) async {
    final owner = bootstrap();
    final state = await owner.createDataset();
    expect(state, isA<DatasetOpen>(), reason: '$state');
    await _ProbeDatabase((state as DatasetOpen).connection.connection)
        .insertSynthetic(rows);
    await owner.close();
  }

  Future<String> onlyAlias() async {
    final aliases = await keyStore.listDatasetAliases();
    return (aliases as KeyAliases).aliases.single;
  }

  Future<DatasetUnavailableReason> unavailableReason(
    DatasetBootstrap owner,
    Future<DatasetState> Function(DatasetBootstrap) action,
  ) async {
    final state = await action(owner);
    expect(state, isA<DatasetUnavailable>(), reason: '$state');
    return (state as DatasetUnavailable).reason;
  }

  setUp(() async {
    final support = await getApplicationSupportDirectory();
    root = Directory(p.join(support.path, 't003_spike'));
    if (await root.exists()) await root.delete(recursive: true);
    files = IoDatasetFileSystem(Directory(p.join(root.path, 'dataset')));
    await _removeAllDatasetKeys();
  });

  tearDown(() async {
    if (await root.exists()) await root.delete(recursive: true);
    await _removeAllDatasetKeys();
  });

  testWidgets('build mode is recorded (non-financial)', (tester) async {
    debugPrint(
      'T003 mode=${kReleaseMode
          ? 'release'
          : kProfileMode
          ? 'profile'
          : 'debug'}'
      ' os=${Platform.operatingSystem} ${Platform.operatingSystemVersion}',
    );
  });

  testWidgets('right key: create, close, reopen; file is not plaintext', (
    tester,
  ) async {
    await tester.runAsync(() async {
      await createWithRows(200);
      final alias = await onlyAlias();
      final key = (await keyStore.read(alias) as KeyPresent).key;
      expect(key, hasLength(32));

      final bytes = await File(files.databasePath).readAsBytes();
      expect(_contains(bytes, 'SQLite format 3'.codeUnits), isFalse);
      expect(_contains(bytes, syntheticMarker.codeUnits), isFalse);
      expect(_contains(bytes, 'synthetic_probe'.codeUnits), isFalse);
      expect(_contains(bytes, encodeDatasetKey(key).codeUnits), isFalse);

      final marker = await File(
        p.join(files.directory.path, IoDatasetFileSystem.markerFileName),
      ).readAsString();
      expect(marker, isNot(contains(encodeDatasetKey(key))));
      expect(DatasetMarker.decode(marker)!.keyAlias, alias);

      final owner = bootstrap();
      final state = await owner.open();
      expect(state, isA<DatasetOpen>());
      expect(
        await _ProbeDatabase((state as DatasetOpen).connection.connection)
            .count(),
        200,
      );
      await owner.close();
    });
  });

  testWidgets('wrong and absent key are unavailable, preserve, no leak', (
    tester,
  ) async {
    await tester.runAsync(() async {
      await createWithRows(20);
      final alias = await onlyAlias();
      final original = (await keyStore.read(alias) as KeyPresent).key;
      final dbBytes = await File(files.databasePath).readAsBytes();
      final wrongKey = Uint8List.fromList(List<int>.filled(32, 0x42));
      final log = <String>[];

      expect(await keyStore.write(alias, wrongKey), KeyWriteResult.written);
      final wrong = await _capturingLogs(log, () => bootstrap().open());
      expect(
        (wrong as DatasetUnavailable).reason,
        DatasetUnavailableReason.decryptionFailed,
      );
      expect(
        await unavailableReason(bootstrap(), (b) => b.createDataset()),
        DatasetUnavailableReason.decryptionFailed,
      );

      await secureStorage.delete(key: alias);
      final absent = await _capturingLogs(log, () => bootstrap().open());
      expect(
        (absent as DatasetUnavailable).reason,
        DatasetUnavailableReason.keyAbsent,
      );

      expect(await File(files.databasePath).readAsBytes(), dbBytes);
      for (final secret in [original, wrongKey]) {
        final hex = encodeDatasetKey(secret);
        expect(log.join('\n'), isNot(contains(hex)));
        expect('$wrong $absent', isNot(contains(hex)));
      }

      expect(await keyStore.write(alias, original), KeyWriteResult.written);
      final owner = bootstrap();
      final restored = await owner.open();
      expect(
        await _ProbeDatabase((restored as DatasetOpen).connection.connection)
            .count(),
        20,
      );
      await owner.close();
    });
  });

  testWidgets('corrupt stored key value is keyCorrupt', (tester) async {
    await tester.runAsync(() async {
      await createWithRows(1);
      final alias = await onlyAlias();
      await secureStorage.write(key: alias, value: 'not-a-key');
      expect(
        await unavailableReason(bootstrap(), (b) => b.open()),
        DatasetUnavailableReason.keyCorrupt,
      );
    });
  });

  testWidgets('orphan database and orphan key are not reused', (tester) async {
    await tester.runAsync(() async {
      await createWithRows(5);

      // Database without marker: copy DB only into a second directory.
      final orphanDbDir = Directory(p.join(root.path, 'orphan_db'));
      await orphanDbDir.create(recursive: true);
      final orphanDb = IoDatasetFileSystem(orphanDbDir);
      await File(files.databasePath).copy(orphanDb.databasePath);
      expect(
        await unavailableReason(bootstrap(orphanDb), (b) => b.createDataset()),
        DatasetUnavailableReason.orphanDatabase,
      );

      // Key without marker or DB: the first dataset's key is still stored.
      final empty = IoDatasetFileSystem(Directory(p.join(root.path, 'empty')));
      expect(
        await unavailableReason(bootstrap(empty), (b) => b.createDataset()),
        DatasetUnavailableReason.orphanKey,
      );
      expect(await empty.readMarker(), isA<MarkerMissing>());
      expect(File(empty.databasePath).existsSync(), isFalse);

      // Ready marker and key but DB removed: never recreated.
      await File(files.databasePath).delete();
      expect(
        await unavailableReason(bootstrap(), (b) => b.open()),
        DatasetUnavailableReason.databaseMissing,
      );
      expect(File(files.databasePath).existsSync(), isFalse);
    });
  });

  testWidgets('interrupted initialization is unavailable, then resumable', (
    tester,
  ) async {
    await tester.runAsync(() async {
      const marker = DatasetMarker(
        datasetId: '00112233445566778899aabbccddeeff',
        generation: 1,
        lifecycle: DatasetLifecycle.initializing,
      );
      await files.writeMarker(marker.encode());
      expect(
        await unavailableReason(bootstrap(), (b) => b.open()),
        DatasetUnavailableReason.interruptedInitialization,
      );
      expect(
        await unavailableReason(bootstrap(), (b) => b.createDataset()),
        DatasetUnavailableReason.interruptedInitialization,
      );
      expect(File(files.databasePath).existsSync(), isFalse);

      final owner = bootstrap();
      expect(await owner.resumeInitialization(), isA<DatasetOpen>());
      await owner.close();
      expect(await onlyAlias(), marker.keyAlias);
    });
  });

  testWidgets('valid-key corruption is databaseCorrupt and preserved', (
    tester,
  ) async {
    await tester.runAsync(() async {
      await createWithRows(200);
      final file = File(files.databasePath);
      final length = await file.length();
      expect(length, greaterThan(4096 * 4));
      final raf = await file.open(mode: FileMode.append);
      await raf.setPosition(4096 * 3 + 200);
      await raf.writeFrom(List<int>.filled(64, 0x55));
      await raf.close();
      final damaged = await file.readAsBytes();
      expect(damaged.length, length);

      expect(
        await unavailableReason(bootstrap(), (b) => b.open()),
        DatasetUnavailableReason.databaseCorrupt,
      );
      expect(
        await unavailableReason(bootstrap(), (b) => b.createDataset()),
        DatasetUnavailableReason.databaseCorrupt,
      );
      expect(await file.readAsBytes(), damaged);
    });
  });

  testWidgets('storage I/O failure is ioFailure and preserved', (tester) async {
    await tester.runAsync(() async {
      await createWithRows(10);
      final file = File(files.databasePath);
      final before = await file.readAsBytes();

      expect(setPosixMode(file.path, octal('000')), 0);
      try {
        expect(
          await unavailableReason(bootstrap(), (b) => b.open()),
          DatasetUnavailableReason.ioFailure,
        );
      } finally {
        setPosixMode(file.path, octal('600'));
      }

      expect(setPosixMode(files.directory.path, octal('000')), 0);
      try {
        expect(
          await unavailableReason(bootstrap(), (b) => b.createDataset()),
          DatasetUnavailableReason.ioFailure,
        );
      } finally {
        setPosixMode(files.directory.path, octal('700'));
      }

      expect(await file.readAsBytes(), before);
      final owner = bootstrap();
      expect(await owner.open(), isA<DatasetOpen>());
      await owner.close();
    });
  });

  testWidgets('cipher guard passes and openExisting never creates a file', (
    tester,
  ) async {
    await tester.runAsync(() async {
      await root.create(recursive: true);
      final path = p.join(root.path, 'direct.db');
      const opener = NativeEncryptedDatabaseOpener();
      final missing = await opener.open(
        path,
        generateDatasetKey(),
        EncryptedOpenMode.openExisting,
      );
      expect(
        (missing as EncryptedOpenFailed).failure,
        EncryptedOpenFailure.databaseMissing,
      );
      expect(File(path).existsSync(), isFalse);

      // Success means the release-active guard saw PRAGMA cipher = chacha20.
      final created = await opener.open(
        path,
        generateDatasetKey(),
        EncryptedOpenMode.createNew,
      );
      expect(created, isA<EncryptedOpenSuccess>(), reason: '$created');
      await (created as EncryptedOpenSuccess).connection.close();
      final header = (await File(path).readAsBytes()).take(16).toList();
      expect(header, isNot('SQLite format 3\u0000'.codeUnits));
    });
  });

  testWidgets('single background owner per database file', (tester) async {
    await tester.runAsync(() async {
      await createWithRows(1);
      final first = bootstrap();
      expect(await first.open(), isA<DatasetOpen>());
      expect(
        await unavailableReason(bootstrap(), (b) => b.open()),
        DatasetUnavailableReason.alreadyOpen,
      );
      await first.close();
      final second = bootstrap();
      expect(await second.open(), isA<DatasetOpen>());
      await second.close();
    });
  });
}
