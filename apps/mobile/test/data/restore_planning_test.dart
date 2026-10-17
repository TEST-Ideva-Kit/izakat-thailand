// 005 backup and restore over the 004 planning schema (v2), on real
// SQLite3MultipleCiphers files on the host:
// - a v2 dataset with benchmark prices, a saved (sealed) snapshot and a
//   payment backs up with its policy IDs and 004 counts, and restores with
//   every planning row, all 32 planning triggers and `planning_meta`
//   intact; the restored file passes the v2 `beforeOpen` checks and the
//   snapshot is byte-identical; the identity rewrite (drop and re-create
//   `dataset_meta_identity`) leaves every other trigger unchanged;
// - a v1 backup (the real v1 fixture) restored into this build is migrated
//   forward to the current schema and opens.
// The "newer than this build" refusal is in restore_validation_test.dart.
// Synthetic data only; the policy is UNAPPROVED and every amount is a
// provisional planning estimate.
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/storage_lifecycle.dart';
import 'package:mobile/features/ledger/data/migrations.dart';
import 'package:mobile/features/ledger/domain/ledger_command.dart';
import 'package:mobile/features/recovery/application/backup_service.dart';
import 'package:mobile/features/recovery/application/restore_service.dart';
import 'package:mobile/features/recovery/data/restore_stager.dart';
import 'package:mobile/features/recovery/domain/backup_manifest.dart';
import 'package:mobile/features/recovery/domain/passphrase_policy.dart';
import 'package:mobile/features/zakat/application/benchmark_records.dart';
import 'package:mobile/features/zakat/application/planning_commands.dart';
import 'package:mobile/features/zakat/application/snapshots.dart';
import 'package:mobile/platform/dataset_bootstrap.dart';
import 'package:mobile/platform/key_store.dart';
import 'package:sqlite3/sqlite3.dart';

import '../fixtures/schema_v1_fixture.dart';
import '../support/ledger_harness.dart';
import '../support/recovery_harness.dart';
import '../zakat/support/planning_store.dart';

final int _current = LedgerMigrationPlan.current.targetVersion;

/// [dump] without the documented restore differences: the identity row and
/// the provenance row each restore appends (schema v3).
Map<String, List<String>> _withoutIdentity(Map<String, List<String>> dump) => {
  for (final entry in dump.entries)
    if (entry.key != 'dataset_meta' && entry.key != 'restore_provenance')
      entry.key: entry.value,
};

/// The key of the dataset the marker on disk names.
Future<Uint8List> _liveKey(RecoveryHarness h) async =>
    h.keyStore.keys[(await h.marker())!.keyAlias]!;

Database _openRaw(String path, List<int> key, OpenMode mode) {
  final db = sqlite3.open(path, mode: mode);
  db.execute("PRAGMA cipher = 'chacha20'");
  db.execute("PRAGMA hexkey = '${encodeDatasetKey(Uint8List.fromList(key))}'");
  return db;
}

/// Name to stored SQL of every trigger of an encrypted ledger file.
Map<String, String> _triggers(String path, List<int> key) {
  final db = _openRaw(path, key, OpenMode.readOnly);
  try {
    return {
      for (final row in db.select(
        "SELECT name, sql FROM sqlite_master WHERE type = 'trigger'",
      ))
        row['name'] as String: row['sql'] as String,
    };
  } finally {
    db.close();
  }
}

/// Every column value (blobs as bytes) of [tables], in rowid order.
Map<String, List<List<Object?>>> _rawRows(
  String path,
  List<int> key,
  List<String> tables,
) {
  final db = _openRaw(path, key, OpenMode.readOnly);
  try {
    return {
      for (final table in tables)
        table: [
          for (final row in db.select('SELECT * FROM "$table" ORDER BY rowid'))
            row.values.toList(),
        ],
    };
  } finally {
    db.close();
  }
}

int _userVersion(String path, List<int> key) {
  final db = _openRaw(path, key, OpenMode.readOnly);
  try {
    return db.select('PRAGMA user_version').single.values.single as int;
  } finally {
    db.close();
  }
}

/// Runs [sql] on a closed dataset file and returns the abort message.
String _abortOf(String path, List<int> key, String sql) {
  final db = _openRaw(path, key, OpenMode.readWrite);
  try {
    db.execute(sql);
    fail('$sql committed');
  } on SqliteException catch (e) {
    return e.message;
  } finally {
    db.close();
  }
}

RecordBenchmarkPricePayload _price(String id, String date) =>
    RecordBenchmarkPricePayload(
      priceId: id,
      priceDate: d(date),
      priceText: '4100.00',
      unit: BenchmarkUnitCode.fineGram,
      source: 'Synthetic board',
    );

Future<StagedRestore> _stage(
  RecoveryHarness h,
  Future<StageResult> Function(RestoreService service, PassphraseKey key) stage,
) async {
  final key = restoreKey();
  try {
    final result = await stage(h.restoreService(), key);
    expect(result, isA<StageOk>(), reason: '$result');
    return (result as StageOk).staged;
  } finally {
    key.dispose();
  }
}

Future<void> _replace(RecoveryHarness h, StagedRestore staged) async {
  final key = restoreKey();
  try {
    final result = await h.restoreService().replace(
      staged,
      key,
      ReplaceConfirmation(staged),
    );
    expect(result, isA<RestoreCompleted>(), reason: '$result');
  } finally {
    key.dispose();
  }
}

void main() {
  test('the planning trigger set has 32 triggers', () {
    expect(planningSchemaTriggers, hasLength(32));
  });

  group('schema v2 dataset with planning rows', () {
    late RecoveryHarness source;
    late AssessmentSnapshot snapshot;
    late String backupName;
    late BackupManifest manifest;
    late int planningRevision;
    late Map<String, List<String>> backedUp;
    late Map<String, String> backedUpTriggers;
    late Map<String, List<List<Object?>>> sealed;

    setUpAll(() async {
      source = await RecoveryHarness.create();
      source.launch();
      expect((await source.lifecycle.createDataset()).phase, StoragePhase.open);
      final planning = PlanningHarness.attached(
        source.service,
        source.lifecycle.session!.repository,
      );
      await planning.seedFx03Ledger();
      await planning.seedFx03Prices();
      snapshot = await planning.preview('snap1');
      expect(await planning.save('c_save', snapshot), isA<PlanningCommitted>());
      await planning.ok(
        'c_pay',
        RecordPaymentPayload(
          paymentId: 'pay1',
          amountText: '10000.00',
          currencyCode: 'THB',
          effectiveDate: dateOnlyOn('2026-02-15'),
        ),
      );
      planningRevision = await planning.planningRevision();

      final key = newPassphraseKey();
      final backup = await source.backupService().createBackup(key);
      key.dispose();
      expect(backup.outcome, BackupOutcome.verified, reason: '$backup');
      backupName = backup.name!;
      manifest = backup.manifest!;
      backedUp = await source.dumpLive();
      final liveKey = await _liveKey(source);
      backedUpTriggers = _triggers(source.files.databasePath, liveKey);
      sealed = _rawRows(source.files.databasePath, liveKey, snapshotTables);
      await source.lifecycle.background();
    });

    tearDownAll(() => source.dispose());

    test('the manifest names the saved policy and counts assessments and '
        'payments', () {
      expect(manifest.schemaVersion, _current);
      expect(manifest.policyIds, [snapshot.policyId]);
      expect(manifest.recordCounts['assessments'], 1);
      expect(manifest.recordCounts['payments'], 1);
      expect(manifest.recordCounts, {
        for (final key in BackupManifest.recordCountKeys)
          if (backedUp[manifestCountTables[key]] case final rows?)
            key: rows.length,
      });
      for (final table in planningTables) {
        expect(backedUp, contains(table));
      }
      expect(backedUp['benchmark_prices'], hasLength(3));
      expect(backedUp['zakat_payments'], hasLength(1));
      expect(sealed['assessment_snapshots'], hasLength(1));
    });

    test('restores every planning row, trigger and planning_meta; the sealed '
        'snapshot is byte-identical; the file opens at v2', () async {
      final h = await source.clone();
      addTearDown(h.dispose);
      h.launch();
      expect((await h.lifecycle.start()).phase, StoragePhase.open);
      // A planning change after the backup, which the restore replaces.
      final later = PlanningHarness.attached(
        h.service,
        h.lifecycle.session!.repository,
      );
      await later.ok('c_later', _price('p_later', '2026-03-01'));
      expect(await later.planningRevision(), planningRevision + 1);

      final staged = await _stage(
        h,
        (service, key) => service.stageFromOutbox(backupName, key),
      );
      expect(staged.manifest.toRows(), manifest.toRows());
      expect(staged.unknownPolicyIds, isEmpty);
      await _replace(h, staged);
      expect(h.lifecycle.status.phase, StoragePhase.open);

      // Every table, planning included, equals the backup except the
      // identity row.
      final dump = await h.dumpLive();
      expect(_withoutIdentity(dump), _withoutIdentity(backedUp));
      for (final table in planningTables) {
        expect(dump[table], backedUp[table], reason: table);
      }
      final key = await _liveKey(h);
      final path = h.files.databasePath;
      expect(_rawRows(path, key, snapshotTables), sealed);
      expect(_userVersion(path, key), _current);

      // The identity rewrite re-created only `dataset_meta_identity`, with
      // its exact SQL; every planning trigger is present and unchanged.
      final triggers = _triggers(path, key);
      expect(triggers, backedUpTriggers);
      expect(triggers.keys, containsAll(schemaTriggersFor(_current).keys));
      for (final MapEntry(:key, :value) in planningSchemaTriggers.entries) {
        expect(triggers[key], value, reason: key);
      }

      // The planning repository reads the restored state: the later change
      // is gone, the saved estimate still reproduces, and a new command
      // commits at the next planning revision.
      final restored = PlanningHarness.attached(
        h.service,
        h.lifecycle.session!.repository,
      );
      expect(await restored.planningRevision(), planningRevision);
      final read = await restored.planning.read(
        today: testToday,
        recordedAtUtc: fixedClock(),
      );
      final stored = read.planning.snapshots.single.snapshot;
      expect(stored.inputsDigest, snapshot.inputsDigest);
      expect(
        canonicalEncode(snapshotCanonicalFields(stored)),
        canonicalEncode(snapshotCanonicalFields(snapshot)),
      );
      expect(reevaluateSnapshot(stored), isA<Reproduced>());
      await restored.ok('c_after', _price('p_after', '2026-03-02'));
      expect(await restored.planningRevision(), planningRevision + 1);

      // A relaunch opens the restored file through the production opener
      // and the v2 `beforeOpen` checks; both identity triggers still hold.
      await h.lifecycle.background();
      h.launch();
      expect((await h.lifecycle.start()).phase, StoragePhase.open);
      await h.lifecycle.background();
      expect(
        _abortOf(path, key, 'UPDATE dataset_meta SET generation = 2'),
        contains('ledger_identity'),
      );
      expect(
        _abortOf(path, key, 'UPDATE planning_meta SET created_at_utc = 0'),
        contains('planning_identity'),
      );
      expect(
        _abortOf(path, key, 'DELETE FROM assessment_contributions'),
        contains('planning_append_only'),
      );
    });
  });

  test('a schema v1 backup is migrated forward to the current schema and '
      'opens', () async {
    // A v1 installation holding the real v1 fixture (rows in every v1
    // table), under the fixture's identity and key.
    final fixture = await TempDataset.create('izakat_005_v1_');
    addTearDown(fixture.delete);
    await createSchemaV1Database(fixture);
    await seedSchemaV1Database(fixture);
    final v1 = await RecoveryHarness.create();
    addTearDown(v1.dispose);
    v1.launch(plan: schemaV1Plan);
    expect((await v1.lifecycle.createDataset()).phase, StoragePhase.open);
    await v1.lifecycle.background();
    v1.keyStore.keys.remove((await v1.marker())!.keyAlias);
    final marker = DatasetMarker(
      datasetId: testIdentity.datasetId,
      generation: testIdentity.generation,
      lifecycle: DatasetLifecycle.ready,
    );
    await v1.files.writeMarker(marker.encode());
    v1.keyStore.keys[marker.keyAlias] = testKey();
    File(fixture.path).copySync(v1.files.databasePath);
    v1.launch(plan: schemaV1Plan);
    expect((await v1.lifecycle.start()).phase, StoragePhase.open);

    final key = newPassphraseKey();
    final backup = await v1.backupService().createBackup(key);
    key.dispose();
    expect(backup.outcome, BackupOutcome.verified, reason: '$backup');
    final v1Dump = await v1.dumpLive();
    final v1Triggers = _triggers(v1.files.databasePath, testKey());
    expect(v1Triggers.keys.toSet(), ledgerSchemaTriggers.keys.toSet());
    final container = '${v1.outbox.path}/${backup.name}';

    // This build (schema v2) restores it over its own dataset.
    final h = await RecoveryHarness.create();
    addTearDown(h.dispose);
    await h.seed();
    final staged = await _stage(
      h,
      (service, key) => h.stager().stageFile(container, key),
    );
    expect(staged.manifest.schemaVersion, schemaV1Version);
    expect(staged.manifest.policyIds, isEmpty);
    expect(staged.manifest.recordCounts.keys, isNot(contains('assessments')));
    expect(staged.manifest.recordCounts.keys, isNot(contains('payments')));
    await _replace(h, staged);
    expect(h.lifecycle.status.phase, StoragePhase.open);

    final dump = await h.dumpLive();
    for (final table in schemaV1Tables) {
      if (table == 'dataset_meta') continue;
      expect(dump[table], v1Dump[table], reason: table);
      expect(dump[table], isNotEmpty, reason: table);
    }
    expect(dump['dataset_meta']!.single, contains('schema_version: $_current'));
    for (final table in planningTables) {
      expect(
        dump[table],
        hasLength(table == 'planning_meta' ? 1 : 0),
        reason: table,
      );
    }
    final path = h.files.databasePath;
    final liveKey = await _liveKey(h);
    expect(_userVersion(path, liveKey), _current);
    final triggers = _triggers(path, liveKey);
    expect(triggers.keys.toSet(), schemaTriggersFor(_current).keys.toSet());
    for (final MapEntry(:key, :value) in v1Triggers.entries) {
      expect(triggers[key], value, reason: key);
    }

    final planning = PlanningHarness.attached(
      h.service,
      h.lifecycle.session!.repository,
    );
    expect(await planning.planningRevision(), 0);
    await planning.ok('c_first', _price('p_first', '2026-03-01'));
    expect(await planning.planningRevision(), 1);
  });
}
