// T015 (005): backup → restore round trip over real SQLite3MultipleCiphers
// files on the host. The restored dataset equals the backed-up one except the
// documented identity row (`dataset_meta.dataset_id`/`generation`) and the
// dropped `backup_manifest`; it lives under a fresh random key and dataset
// ID. Covers re-keying, migration of an older staged schema, explicit
// confirmation and the unavailable-dataset reset confirmation. Synthetic
// data only.
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show Migrator;
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/storage_lifecycle.dart';
import 'package:mobile/features/ledger/data/ledger_database.dart';
import 'package:mobile/features/ledger/data/migrations.dart';
import 'package:mobile/features/ledger/domain/ledger_models.dart';
import 'package:mobile/features/ledger/domain/entries.dart';
import 'package:mobile/features/recovery/application/backup_service.dart';
import 'package:mobile/features/recovery/application/restore_service.dart';
import 'package:mobile/features/recovery/data/restore_stager.dart';
import 'package:mobile/features/recovery/domain/backup_container.dart';
import 'package:mobile/features/recovery/domain/recovery_outcomes.dart';
import 'package:mobile/platform/dataset_bootstrap.dart';
import 'package:mobile/platform/dataset_deletion.dart';
import 'package:mobile/platform/key_store.dart';
import 'package:sqlite3/sqlite3.dart';

import '../fixtures/ledger_cases.dart';
import '../fixtures/performance_seed.dart';
import '../support/performance_probe.dart' show bulkLoad;
import '../support/recovery_harness.dart';

Future<void> _probeStep(LedgerDatabase db, Migrator m) => db.customStatement(
  'CREATE TABLE upgrade_probe (id TEXT PRIMARY KEY) STRICT',
);

/// A test-only step one version above the shipped schema, so a backup made
/// by this build is "older" than the probe build (as in migrations_test).
final int _current = LedgerMigrationPlan.current.targetVersion;
final int _next = _current + 1;
final _vNext = LedgerMigrationPlan(
  targetVersion: _next,
  steps: {...LedgerMigrationPlan.current.steps, _next: _probeStep},
);

/// [dump] without the documented restore differences: the identity row and
/// the provenance row each restore appends (schema v3).
Map<String, List<String>> _withoutIdentity(Map<String, List<String>> dump) => {
  for (final entry in dump.entries)
    if (entry.key != 'dataset_meta' && entry.key != 'restore_provenance')
      entry.key: entry.value,
};

void main() {
  late RecoveryHarness seeded;
  late String backupName;
  late Map<String, List<String>> backedUp;

  setUpAll(() async {
    seeded = await RecoveryHarness.create();
    await seeded.seed();
    final key = newPassphraseKey();
    final backup = await seeded.backupService().createBackup(key);
    key.dispose();
    expect(backup.outcome, BackupOutcome.verified);
    backupName = backup.name!;
    backedUp = await seeded.dumpLive();
    await seeded.lifecycle.background();
  });

  tearDownAll(() => seeded.dispose());

  Future<RecoveryHarness> open({
    LedgerMigrationPlan plan = LedgerMigrationPlan.current,
  }) async {
    final h = await seeded.clone();
    h.launch(plan: plan);
    expect((await h.lifecycle.start()).phase, StoragePhase.open);
    return h;
  }

  Future<StagedRestore> stage(
    RecoveryHarness h, {
    RestoreService? service,
  }) async {
    final key = restoreKey();
    try {
      final result = await (service ?? h.restoreService()).stageFromOutbox(
        backupName,
        key,
      );
      expect(result, isA<StageOk>(), reason: '$result');
      return (result as StageOk).staged;
    } finally {
      key.dispose();
    }
  }

  Future<RestoreReplaceResult> replace(
    RecoveryHarness h,
    StagedRestore staged, {
    RestoreService? service,
    DeletionConfirmation? reset,
  }) async {
    final key = restoreKey();
    try {
      return await (service ?? h.restoreService()).replace(
        staged,
        key,
        ReplaceConfirmation(staged),
        reset: reset,
      );
    } finally {
      key.dispose();
    }
  }

  test('round trip: equal tables except identity; fresh key and dataset ID; '
      'later changes are replaced', () async {
    final h = await open();
    addTearDown(h.dispose);
    final old = (await h.marker())!;
    // A change after the backup, which the restore replaces.
    await h.ok(
      EntryPayload(
        type: RoutineEntryType.expense,
        accountId: const AccountId('cash'),
        amount: baht(9),
        effectiveDate: on(3, 30),
      ),
    );
    expect(await h.dumpLive(), isNot(backedUp));

    final staged = await stage(h);
    final result = await replace(h, staged);
    expect(result, isA<RestoreCompleted>(), reason: '$result');
    final identity = (result as RestoreCompleted).identity;

    // The lifecycle reopened the restored dataset under its new identity.
    expect(h.lifecycle.status.phase, StoragePhase.open);
    expect(h.lifecycle.status.identity, identity);
    final marker = (await h.marker())!;
    expect(marker.datasetId, identity.datasetId);
    expect(marker.datasetId, isNot(old.datasetId));
    expect(marker.generation, 1);
    expect(marker.restore, isNull);
    expect(marker.cleanup, isNull);

    // Only the new key remains, and it differs from the old one.
    expect(h.keyStore.keys.keys.toSet(), {marker.keyAlias});
    expect(
      encodeDatasetKey(h.keyStore.keys[marker.keyAlias]!),
      isNot(encodeDatasetKey(seeded.keyStore.keys[old.keyAlias]!)),
    );

    // Tables equal the backed-up dataset except the identity row; the
    // manifest table is gone; the revision is the backed-up one.
    final dump = await h.dumpLive();
    expect(_withoutIdentity(dump), _withoutIdentity(backedUp));
    expect(dump.containsKey('backup_manifest'), isFalse);
    // One provenance row: this restore's ID, the backup's origin and
    // versions; no path, passphrase or amount.
    expect(backedUp['restore_provenance'], isEmpty);
    final provenance = dump['restore_provenance']!.single;
    expect(provenance, contains('restore_id: ${staged.restoreId}'));
    expect(provenance, contains('origin_dataset_id: ${old.datasetId}'));
    expect(provenance, contains('source_schema_version: $_current'));
    expect(provenance, contains('container_version: 1'));
    final meta = dump['dataset_meta']!.single;
    expect(meta, contains(identity.datasetId));
    expect(meta, isNot(contains(old.datasetId)));
    expect((await h.service.currentRevision()).value, _revisionOf(backedUp));
    final view = await h.service.readLedgerView(asOf: day(3, 31));
    expect(view.accounts, hasLength(2));

    // Neither the passphrase nor the old key opens the restored file.
    expect(
      _opens(
        h.files.databasePath,
        utf8.encode(testPassphrase),
        kdfIter: fastKdfIter,
      ),
      isFalse,
    );
    expect(
      _opens(h.files.databasePath, seeded.keyStore.keys[old.keyAlias]!),
      isFalse,
    );
    expect(h.listUnder('staging'), isEmpty);
    expect(h.listUnder('outbox'), [backupName]);
  });

  test(
    'an older staged schema is migrated forward during preparation',
    () async {
      final h = await open(plan: _vNext);
      addTearDown(h.dispose);
      final service = h.restoreService(
        stager: h.stager(currentSchemaVersion: _vNext.targetVersion),
      );
      final staged = await stage(h, service: service);
      expect(staged.manifest.schemaVersion, _current);
      final result = await replace(h, staged, service: service);
      expect(result, isA<RestoreCompleted>(), reason: '$result');
      expect(h.lifecycle.status.phase, StoragePhase.open);
      final dump = await h.dumpLive();
      expect(dump.containsKey('upgrade_probe'), isTrue);
      expect(dump['dataset_meta']!.single, contains('schema_version: $_next'));
      expect(dump['accounts'], backedUp['accounts']);
    },
  );

  test(
    'replace requires the confirmation of the same staged restore',
    () async {
      final h = await open();
      addTearDown(h.dispose);
      final staged = await stage(h);
      final other = await stage(h);
      final key = restoreKey();
      final result = await h.restoreService().replace(
        staged,
        key,
        ReplaceConfirmation(other),
      );
      key.dispose();
      expect(result, isA<RestoreRefused>());
      expect((result as RestoreRefused).reason, RestoreRefusal.notConfirmed);
      expect((await h.marker())!.restore, isNull);
      await h.restoreService().discard(staged);
      await h.restoreService().discard(other);
      expect(h.listUnder('staging'), isEmpty);
    },
  );

  group('over an unavailable dataset', () {
    Future<RecoveryHarness> unavailable() async {
      final h = await seeded.clone();
      final old = (await h.marker())!;
      h.keyStore.keys[old.keyAlias] = generateDatasetKey();
      h.launch();
      final status = await h.lifecycle.start();
      expect(status.phase, StoragePhase.unavailable);
      expect(status.reason, DatasetUnavailableReason.decryptionFailed);
      return h;
    }

    test('requires the reset confirmation for its identity', () async {
      final h = await unavailable();
      addTearDown(h.dispose);
      final old = (await h.marker())!;
      final staged = await stage(h);

      final refused = await replace(h, staged);
      expect(
        (refused as RestoreRefused).reason,
        RestoreRefusal.resetConfirmationRequired,
      );
      final wrong = await replace(
        h,
        staged,
        reset: const DeletionConfirmation(
          DatasetIdentity('ffffffffffffffffffffffffffffffff', 1),
        ),
      );
      expect((wrong as RestoreRefused).reason, RestoreRefusal.identityConflict);
      expect((await h.marker())!.datasetId, old.datasetId);

      final done = await replace(
        h,
        staged,
        reset: DeletionConfirmation(DatasetIdentity(old.datasetId, 1)),
      );
      expect(done, isA<RestoreCompleted>(), reason: '$done');
      expect(h.lifecycle.status.phase, StoragePhase.open);
      final marker = (await h.marker())!;
      expect(h.keyStore.keys.keys.toSet(), {marker.keyAlias});
      expect(_withoutIdentity(await h.dumpLive()), _withoutIdentity(backedUp));
    });
  });

  test('a failed preparation rolls back to exactly the old dataset', () async {
    final h = await open();
    addTearDown(h.dispose);
    final before = await h.dumpLive();
    final staged = await stage(h);
    // The staged payload is damaged after validation, before preparation.
    final payload = File(staged.payloadPath);
    payload.writeAsBytesSync(List<int>.filled(payload.lengthSync(), 0));
    final result = await replace(h, staged);
    expect(result, isA<RestoreFailed>(), reason: '$result');
    expect((result as RestoreFailed).outcome, RecoveryOutcome.damaged);
    expect(h.lifecycle.status.phase, StoragePhase.open);
    expect(await h.dumpLive(), before);
    final marker = (await h.marker())!;
    expect(marker.restore, isNull);
    expect(h.keyStore.keys.keys.toSet(), {marker.keyAlias});
    expect(h.listUnder('staging'), isEmpty);
  });

  test('10,000-operation fixture: stage and replace timing (host)', () async {
    final h = await RecoveryHarness.create();
    addTearDown(h.dispose);
    h.launch();
    expect((await h.lifecycle.createDataset()).phase, StoragePhase.open);
    final seed = buildPerformanceSeed();
    await h.lifecycle.session!.repository.exclusive((db) => bulkLoad(db, seed));
    final key = newPassphraseKey();
    final backup = await h
        .backupService(kdfIter: defaultKdfIter)
        .createBackup(key);
    key.dispose();
    expect(backup.outcome, BackupOutcome.verified);
    final before = await h.dumpLive();

    final watch = Stopwatch()..start();
    final restore = restoreKey();
    final staged = await h.restoreService().stageFromOutbox(
      backup.name!,
      restore,
    );
    final stagedMs = watch.elapsedMilliseconds;
    final ok = (staged as StageOk).staged;
    final result = await h.restoreService().replace(
      ok,
      restore,
      ReplaceConfirmation(ok),
    );
    restore.dispose();
    watch.stop();
    expect(result, isA<RestoreCompleted>(), reason: '$result');
    expect(_withoutIdentity(await h.dumpLive()), _withoutIdentity(before));
    // ignore: avoid_print
    print(
      'T015 TIMING ${jsonEncode({'operations': seed.logicalOperations, 'kdfIter': defaultKdfIter, 'stageMs': stagedMs, 'totalMs': watch.elapsedMilliseconds})}',
    );
    expect(watch.elapsed, lessThan(const Duration(seconds: 30)));
  });
}

int _revisionOf(Map<String, List<String>> dump) {
  final meta = dump['dataset_meta']!.single;
  final match = RegExp(r'ledger_revision: (\d+)').firstMatch(meta)!;
  return int.parse(match.group(1)!);
}

bool _opens(String path, List<int> key, {int? kdfIter}) {
  final db = sqlite3.open(path, mode: OpenMode.readOnly);
  try {
    db.execute("PRAGMA cipher = 'chacha20'");
    if (kdfIter != null) db.execute('PRAGMA kdf_iter = $kdfIter');
    db.execute(
      "PRAGMA hexkey = '${[for (final b in key) b.toRadixString(16).padLeft(2, '0')].join()}'",
    );
    db.select('SELECT count(*) FROM sqlite_master');
    return true;
  } on SqliteException {
    return false;
  } finally {
    db.close();
  }
}
