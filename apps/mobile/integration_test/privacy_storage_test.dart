// T004 device privacy probe: a real encrypted dataset in the production
// app-private location, plaintext-marker scans of every app-owned file
// (DB, journal, temp, prefs, caches) and the Dart privacy cover driving a
// real close/reopen. Synthetic data only. Native snapshot covers and backup
// rules are checked with adb (see validation/storage-spike.md).
//
// Run: flutter test integration_test/privacy_storage_test.dart -d <device>
// Add --dart-define=T004_KEEP_DATASET=true to leave the synthetic dataset in
// place for the adb backup/restore inspection.
import 'dart:io';
import 'dart:math';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' hide Table;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mobile/features/ledger/data/encrypted_connection.dart';
import 'package:mobile/platform/dataset_bootstrap.dart';
import 'package:mobile/platform/key_store.dart';
import 'package:mobile/platform/privacy_cover.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

const bool keepDataset = bool.fromEnvironment('T004_KEEP_DATASET');

/// Same options as the production [SecureKeyStore] default.
const FlutterSecureStorage secureStorage = FlutterSecureStorage(
  aOptions: AndroidOptions(resetOnError: false),
  iOptions: IOSOptions(
    accessibility: KeychainAccessibility.unlocked_this_device,
    synchronizable: false,
  ),
);

/// Built at runtime so the full marker never appears in compiled code or
/// assets that the file scan also reads.
final String runtimeMarker = () {
  final random = Random.secure();
  final suffix = List<String>.generate(
    8,
    (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();
  return 'T004SYN${suffix.toUpperCase()}';
}();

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

  Future<void> insertRows(int count, {Future<void> Function()? before}) =>
      transaction(() async {
        for (var i = 0; i < count; i++) {
          await customInsert(
            'INSERT INTO synthetic_probe (label) VALUES (?)',
            variables: [Variable.withString('$runtimeMarker-$i-${'y' * 200}')],
          );
        }
        await before?.call();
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

/// App data root: parent of the application-support directory
/// (Android `/data/user/0/<package>`, iOS the app container).
Future<Directory> _appDataRoot() async {
  final support = await getApplicationSupportDirectory();
  return Platform.isIOS ? support.parent.parent : support.parent;
}

/// Every regular file under [root] (links not followed) whose bytes contain
/// any of [needles]. Also returns how many files were scanned.
Future<(List<String>, int)> _scan(
  Directory root,
  List<List<int>> needles,
) async {
  final hits = <String>[];
  var scanned = 0;
  await for (final entity in root.list(recursive: true, followLinks: false)) {
    if (entity is! File) continue;
    final List<int> bytes;
    try {
      bytes = await entity.readAsBytes();
    } on FileSystemException {
      continue;
    }
    scanned++;
    if (needles.any((needle) => _contains(bytes, needle))) {
      hits.add(p.relative(entity.path, from: root.path));
    }
  }
  return (hits, scanned);
}

Future<void> _removeAllDatasetKeys() async {
  final all = await secureStorage.readAll();
  for (final alias in all.keys) {
    if (alias.startsWith(datasetKeyAliasPrefix)) {
      await secureStorage.delete(key: alias);
    }
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final keyStore = SecureKeyStore(secureStorage);
  late IoDatasetFileSystem files;

  DatasetBootstrap bootstrap() =>
      DatasetBootstrap(files: files, keyStore: keyStore);

  Future<void> wipe() async {
    if (await files.directory.exists()) {
      for (final name in await files.datasetEntries()) {
        await files.deleteEntry(name);
      }
      await files.deleteMarker();
    }
    await _removeAllDatasetKeys();
  }

  setUp(() async {
    files = await IoDatasetFileSystem.appPrivate();
    await wipe();
  });

  tearDown(() async {
    if (!keepDataset) await wipe();
  });

  testWidgets('build mode is recorded (non-financial)', (tester) async {
    debugPrint(
      'T004 mode=${kReleaseMode
          ? 'release'
          : kProfileMode
          ? 'profile'
          : 'debug'}'
      ' os=${Platform.operatingSystem} ${Platform.operatingSystemVersion}'
      ' datasetDir=${p.basename(files.directoryPath)}'
      ' parent=${p.basename(files.directory.parent.path)}',
    );
  });

  testWidgets('no plaintext marker or key in any app file, mid-transaction '
      'and after commit; temp_store is memory', (tester) async {
    await tester.runAsync(() async {
      final owner = bootstrap();
      // Release the process-wide path even if a privacy assertion fails.
      addTearDown(owner.close);
      final state = await owner.createDataset();
      expect(state, isA<DatasetOpen>(), reason: '$state');
      final db = _ProbeDatabase((state as DatasetOpen).connection.connection);

      final tempStore = await db.customSelect('PRAGMA temp_store').getSingle();
      expect(tempStore.data.values.single, 2, reason: 'MEMORY');
      if (Platform.isAndroid) {
        final mode = await db.customSelect('PRAGMA journal_mode').getSingle();
        final sync = await db.customSelect('PRAGMA synchronous').getSingle();
        expect(mode.data.values.single, 'wal');
        expect(sync.data.values.single, 2, reason: 'FULL');
      }

      final alias = datasetKeyAlias(
        state.identity.datasetId,
        state.identity.generation,
      );
      final key = (await keyStore.read(alias) as KeyPresent).key;
      // Whole app data root: runtime-only marker and key hex. The dataset
      // directory additionally: table name and plaintext SQLite header
      // (those literals legitimately occur in compiled code elsewhere).
      final needles = [
        runtimeMarker.codeUnits,
        encodeDatasetKey(key).codeUnits,
      ];
      final datasetNeedles = [
        ...needles,
        'synthetic_probe'.codeUnits,
        'SQLite format 3'.codeUnits,
      ];
      final appRoot = await _appDataRoot();
      final temp = await getTemporaryDirectory();
      final tempBefore = await temp
          .list(recursive: true)
          .map((e) => e.path)
          .toSet();

      final sawEntries = <String>{};
      List<String> midHits = const [];
      // ~3 MB of rows exceeds SQLite's default 2 MB page cache, so dirty
      // pages spill to the DB file and journal before the commit.
      await db.insertRows(
        12000,
        before: () async {
          // Inspect every sidecar while the write transaction is open.
          sawEntries.addAll(await files.datasetEntries());
          (midHits, _) = await _scan(appRoot, needles);
          final (datasetHits, _) = await _scan(files.directory, datasetNeedles);
          midHits = [...midHits, ...datasetHits];
        },
      );
      expect(midHits, isEmpty, reason: 'mid-transaction plaintext');
      if (Platform.isAndroid) expect(sawEntries, contains('ledger.db-wal'));
      final (committedHits, _) = await _scan(files.directory, datasetNeedles);
      expect(committedHits, isEmpty, reason: 'committed sidecar plaintext');
      debugPrint('T004 entries during transaction: ${sawEntries.toList()}');

      // Large sort over an unindexed expression: would spill to a temp file
      // if temp_store were FILE.
      final sorted = await db
          .customSelect(
            'SELECT label FROM synthetic_probe ORDER BY substr(label, 30) '
            'DESC LIMIT 1',
          )
          .get();
      expect(sorted, hasLength(1));
      expect(await db.count(), 12000);
      await owner.close();

      final (afterHits, scanned) = await _scan(appRoot, needles);
      expect(afterHits, isEmpty, reason: 'post-commit plaintext');
      final (datasetHits, _) = await _scan(files.directory, datasetNeedles);
      expect(datasetHits, isEmpty, reason: 'post-commit dataset plaintext');
      expect(scanned, greaterThan(0));
      final tempAfter = await temp
          .list(recursive: true)
          .map((e) => e.path)
          .toSet();
      expect(tempAfter.difference(tempBefore), isEmpty, reason: 'temp files');
      debugPrint(
        'T004 scanned=$scanned files under app data root, hits=0, '
        'new temp entries=0',
      );

      // A keyless open (plaintext client) cannot read the schema.
      final plain = await const NativeEncryptedDatabaseOpener().open(
        files.databasePath,
        Uint8List(32),
        EncryptedOpenMode.openExisting,
      );
      expect(plain, isA<EncryptedOpenFailed>());
    });
  });

  testWidgets('privacy cover closes the real dataset in background and '
      'reopens committed data on return', (tester) async {
    final owner = bootstrap();
    addTearDown(owner.close);
    late final DatasetOpen created;
    await tester.runAsync(() async {
      created = await owner.createDataset() as DatasetOpen;
      await _ProbeDatabase(created.connection.connection).insertRows(10);
    });
    final reopened = <DatasetState>[];

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpWidget(
      MaterialApp(
        home: PrivacyCover(
          onBackground: owner.close,
          onForeground: () async => reopened.add(await owner.open()),
          child: const Text('T004 synthetic balance'),
        ),
      ),
    );
    expect(find.text('T004 synthetic balance'), findsOneWidget);

    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pump();
    expect(find.byKey(PrivacyCover.coverKey), findsOneWidget);
    expect(find.text('T004 synthetic balance'), findsNothing);
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    expect(created.connection.isClosed, isTrue);
    expect(NativeEncryptedDatabaseOpener.isOwned(files.databasePath), isFalse);

    for (final state in [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.runAsync(() async {
      for (var i = 0; i < 50 && reopened.isEmpty; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
    });
    await tester.pump();
    expect(reopened.single, isA<DatasetOpen>());
    expect(find.byKey(PrivacyCover.coverKey), findsNothing);
    await tester.runAsync(() async {
      final open = reopened.single as DatasetOpen;
      expect(await _ProbeDatabase(open.connection.connection).count(), 10);
      await owner.close();
    });
  });
}
