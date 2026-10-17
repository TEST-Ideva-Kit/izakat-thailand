// 005 backup and restore over the capture schema (v3), on real
// SQLite3MultipleCiphers files on the host (T003 with the T013/T015
// carry-overs):
// - a v3 dataset with capture items, attachments, fields, flags and a posted
//   slip backs up with `attachments`, `capture_items` and `templates` counts
//   and the attachments flag, and restores with every capture row and every
//   attachment byte intact; the capture triggers hold and the inbox works;
// - `backup_history` is persisted (codes, versions and the outbox name only)
//   and travels with later backups, as do `restore_provenance` rows, one per
//   completed restore;
// - a schema v2 backup (the real v2 fixture with 002 and 004 rows) restored
//   into this build is migrated to v3 with every v2 row and trigger
//   unchanged.
// Synthetic data only; no slip text, amount or passphrase is logged.
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/storage_lifecycle.dart';
import 'package:mobile/core/time/effective_date.dart';
import 'package:mobile/features/capture/application/capture_service.dart';
import 'package:mobile/features/capture/application/ports.dart';
import 'package:mobile/features/capture/domain/capture_item.dart';
import 'package:mobile/features/capture/domain/slip_parsing.dart';
import 'package:mobile/features/capture/domain/slip_templates.dart';
import 'package:mobile/features/ledger/application/ports.dart';
import 'package:mobile/features/ledger/data/migrations.dart';
import 'package:mobile/features/ledger/domain/ledger_models.dart';
import 'package:mobile/features/recovery/application/backup_service.dart';
import 'package:mobile/features/recovery/application/restore_service.dart';
import 'package:mobile/features/recovery/data/backup_history_store.dart';
import 'package:mobile/features/recovery/data/restore_stager.dart';
import 'package:mobile/features/recovery/domain/backup_manifest.dart';
import 'package:mobile/features/recovery/domain/passphrase_policy.dart';
import 'package:mobile/platform/dataset_bootstrap.dart';
import 'package:mobile/platform/key_store.dart';
import 'package:sqlite3/sqlite3.dart';

import '../fixtures/capture_cases.dart';
import '../fixtures/schema_v2_fixture.dart';
import '../support/fake_capture_ports.dart';
import '../support/ledger_harness.dart';
import '../support/recovery_harness.dart';
import '../zakat/support/planning_store.dart' show planningTables;

const List<String> _captureTables = [
  'attachments',
  'capture_items',
  'capture_fields',
  'capture_duplicate_flags',
  'capture_links',
  'backup_history',
];

final OcrText _slip = ocr('''
SYNTHETIC-A TEST SLIP
15 มี.ค. 69 09:10 น.
จำนวนเงิน 1,250.00 บาท
เลขที่รายการ: SYN-RESTORE-0001
''');

Uint8List _image(int seed) =>
    Uint8List.fromList(List<int>.generate(512, (i) => (i * 31 + seed) & 0xff));

Map<String, List<String>> _withoutRestoreRows(Map<String, List<String>> dump) =>
    {
      for (final entry in dump.entries)
        if (entry.key != 'dataset_meta' && entry.key != 'restore_provenance')
          entry.key: entry.value,
    };

CaptureService _capture(RecoveryHarness h, FakeOcr ocr) => CaptureService(
  store: h.lifecycle,
  ledger: h.service,
  ocr: ocr,
  templates: SlipTemplateRegistry([syntheticA]),
  clock: h.clock,
  ids: SecureIdGenerator(),
);

/// Imports [seed]'s image recognized as [_slip].
Future<CaptureItemId> _import(
  CaptureService service,
  FakeOcr ocr,
  int seed,
) async {
  ocr.script([OcrRecognized(_slip, engineId: 'fake-ocr', engineVersion: '1')]);
  final result = await service.pickAndImport(
    FakeImageSource([ImagePicked(_image(seed), ImageMediaType.jpeg)]),
  );
  return (result as CaptureImportCreated).record.item.id;
}

ConfirmationChoices get _spending => ConfirmationChoices(
  direction: CaptureDirection.spending,
  accountId: const AccountId('cash'),
  confirmedDate: (parseSlipDate('15 มี.ค. 69') as DateRequiresConfirmation)
      .candidates
      .singleWhere((c) => c.date.year == 2026),
);

/// Every value (blobs as bytes) of [table] of an encrypted ledger file.
List<List<Object?>> _raw(String path, List<int> key, String table) {
  final db = sqlite3.open(path, mode: OpenMode.readOnly);
  try {
    db.execute("PRAGMA cipher = 'chacha20'");
    db.execute(
      "PRAGMA hexkey = '${encodeDatasetKey(Uint8List.fromList(key))}'",
    );
    return [
      for (final row in db.select('SELECT * FROM "$table" ORDER BY rowid'))
        row.values.toList(),
    ];
  } finally {
    db.close();
  }
}

Map<String, String> _triggers(String path, List<int> key) {
  final db = sqlite3.open(path, mode: OpenMode.readOnly);
  try {
    db.execute("PRAGMA cipher = 'chacha20'");
    db.execute(
      "PRAGMA hexkey = '${encodeDatasetKey(Uint8List.fromList(key))}'",
    );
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

Future<Uint8List> _liveKey(RecoveryHarness h) async =>
    h.keyStore.keys[(await h.marker())!.keyAlias]!;

Future<BackupResult> _backup(RecoveryHarness h) async {
  final key = newPassphraseKey();
  try {
    final result = await h
        .backupService(history: LedgerBackupHistoryLog(h.lifecycle))
        .createBackup(key);
    expect(result.outcome, BackupOutcome.verified, reason: '$result');
    return result;
  } finally {
    key.dispose();
  }
}

Future<StagedRestore> _stage(
  Future<StageResult> Function(PassphraseKey key) stage,
) async {
  final key = restoreKey();
  try {
    final result = await stage(key);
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
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  group('schema v3 dataset with capture rows', () {
    late RecoveryHarness source;
    late BackupResult backup;
    late Map<String, List<String>> backedUp;
    late List<List<Object?>> attachments;
    late CaptureItemId posted;

    setUpAll(() async {
      source = await RecoveryHarness.create();
      await source.seed(entries: 4);
      final ocr = FakeOcr();
      final service = _capture(source, ocr);
      posted = await _import(service, ocr, 1);
      expect(await service.confirm(posted, _spending), isA<CapturePosted>());
      final dismissed = await _import(service, ocr, 2);
      expect(await service.dismiss(dismissed), isA<CaptureUpdated>());
      expect(await service.createManual(), isA<CaptureUpdated>());
      // An earlier backup, whose history row the next backup carries. The
      // next backup's own row is written after its snapshot, so the live
      // state just before it is exactly what it holds.
      await _backup(source);
      backedUp = await source.dumpLive();
      attachments = _raw(
        source.files.databasePath,
        await _liveKey(source),
        'attachments',
      );
      backup = await _backup(source);
      await source.lifecycle.background();
    });
    tearDownAll(() => source.dispose());

    test('the manifest counts attachments, capture items and templates; the '
        'header flags attachments', () async {
      final manifest = backup.manifest!;
      expect(manifest.schemaVersion, captureSchemaVersion);
      expect(manifest.recordCounts['attachments'], 2);
      expect(manifest.recordCounts['capture_items'], 3);
      expect(manifest.recordCounts['templates'], 1);
      expect(manifest.recordCounts, {
        for (final key in BackupManifest.recordCountKeys)
          if (backedUp[manifestCountTables[key]] case final rows?)
            key: rows.length,
      });
      expect(
        manifest.recordCounts.keys.toSet(),
        BackupManifest.recordCountKeys,
      );
      // The earlier backup's history row is inside this backup.
      expect(backedUp['backup_history'], hasLength(1));
      expect(backedUp['capture_links'], hasLength(1));
      expect(backedUp['capture_fields'], hasLength(21));
      expect(attachments, hasLength(2));
    });

    test(
      'backup history holds codes, versions and the outbox name only',
      () async {
        final h = await source.clone();
        addTearDown(h.dispose);
        h.launch();
        expect((await h.lifecycle.start()).phase, StoragePhase.open);
        final entries = await LedgerBackupHistoryLog(h.lifecycle).entries();
        expect(entries, hasLength(2));
        for (final entry in entries) {
          expect(entry.kind, BackupHistoryKind.backup);
          expect(entry.outcome, BackupOutcome.verified);
          expect(entry.schemaVersion, captureSchemaVersion);
          expect(entry.containerVersion, 1);
          expect(entry.verifiedAtUtc, isNotNull);
          expect(entry.outboxName, startsWith('izakat-backup-'));
          expect(entry.outboxName, isNot(contains('/')));
        }
        expect(entries.map((e) => e.outboxName), contains(backup.name));
        final rows = (await h.dumpLive())['backup_history']!.join('\n');
        expect(rows, isNot(contains(testPassphrase)));
        expect(rows, isNot(contains(h.datasetDir)));
        await h.lifecycle.background();
      },
    );

    test('restores every capture row and attachment byte, appends one '
        'provenance row, and the inbox keeps working', () async {
      final h = await source.clone();
      addTearDown(h.dispose);
      h.launch();
      expect((await h.lifecycle.start()).phase, StoragePhase.open);
      final ocr = FakeOcr();
      // A capture change after the backup, which the restore replaces.
      await _import(_capture(h, ocr), ocr, 3);
      expect(await h.dumpLive(), isNot(backedUp));

      final staged = await _stage(
        (key) => h.restoreService().stageFromOutbox(backup.name!, key),
      );
      expect(staged.header.attachmentsPresent, isTrue);
      expect(staged.manifest.toRows(), backup.manifest!.toRows());
      await _replace(h, staged);
      expect(h.lifecycle.status.phase, StoragePhase.open);

      final dump = await h.dumpLive();
      expect(_withoutRestoreRows(dump), _withoutRestoreRows(backedUp));
      for (final table in _captureTables) {
        expect(dump[table], backedUp[table], reason: table);
      }
      final key = await _liveKey(h);
      final path = h.files.databasePath;
      expect(_raw(path, key, 'attachments'), attachments);
      expect(dump['restore_provenance'], hasLength(1));
      expect(
        dump['restore_provenance']!.single,
        allOf(
          contains('restore_id: ${staged.restoreId}'),
          contains('source_schema_version: $captureSchemaVersion'),
          contains(
            'backup_created_at_utc: '
            '${backup.manifest!.createdAtUtc.microsecondsSinceEpoch}',
          ),
        ),
      );
      final triggers = _triggers(path, key);
      for (final MapEntry(:key, :value) in captureSchemaTriggers.entries) {
        expect(triggers[key], value, reason: key);
      }

      // The restored inbox: the posted slip is still posted and linked, the
      // dismissed item still blocks its exact reimport, and a new slip posts.
      final service = _capture(h, ocr);
      final inbox = await service.inbox();
      expect(inbox, hasLength(3));
      final item = inbox.singleWhere((r) => r.item.id == posted).item;
      expect(item.state, CaptureState.posted);
      expect(
        await service.pickAndImport(
          FakeImageSource([ImagePicked(_image(2), ImageMediaType.jpeg)]),
        ),
        isA<CaptureImportExisting>(),
      );
      final fresh = await _import(service, ocr, 4);
      final duplicate = await service.confirm(fresh, _spending);
      expect(duplicate, isA<CaptureDuplicateDecisionRequired>());

      // A later backup carries the provenance row; restoring it elsewhere
      // appends a second one.
      final again = await _backup(h);
      expect(again.manifest!.recordCounts['capture_items'], 4);
      final other = await source.clone();
      addTearDown(other.dispose);
      other.launch();
      expect((await other.lifecycle.start()).phase, StoragePhase.open);
      final container = '${h.outbox.path}/${again.name}';
      final restaged = await _stage(
        (key) => other.stager().stageFile(container, key),
      );
      await _replace(other, restaged);
      final provenance = (await other.dumpLive())['restore_provenance']!;
      expect(provenance, hasLength(2));
      expect(
        provenance.where((row) => row.contains(staged.restoreId)),
        hasLength(1),
      );
      expect(
        provenance.where((row) => row.contains(restaged.restoreId)),
        hasLength(1),
      );
      await other.lifecycle.background();
      await h.lifecycle.background();
    });
  });

  test('a schema v2 backup is migrated to v3 with every v2 row and trigger '
      'unchanged', () async {
    // A v2 installation holding the real v2 fixture (rows in every v2
    // table, 002 and 004), under the fixture's identity and key.
    final fixture = await TempDataset.create('izakat_005_v2_');
    addTearDown(fixture.delete);
    await createSchemaV2Database(fixture);
    await seedSchemaV2Database(fixture);
    final v2 = await RecoveryHarness.create();
    addTearDown(v2.dispose);
    v2.launch(plan: schemaV2Plan);
    expect((await v2.lifecycle.createDataset()).phase, StoragePhase.open);
    await v2.lifecycle.background();
    v2.keyStore.keys.remove((await v2.marker())!.keyAlias);
    final marker = DatasetMarker(
      datasetId: testIdentity.datasetId,
      generation: testIdentity.generation,
      lifecycle: DatasetLifecycle.ready,
    );
    await v2.files.writeMarker(marker.encode());
    v2.keyStore.keys[marker.keyAlias] = testKey();
    File(fixture.path).copySync(v2.files.databasePath);
    v2.launch(plan: schemaV2Plan);
    expect((await v2.lifecycle.start()).phase, StoragePhase.open);

    final key = newPassphraseKey();
    final backup = await v2.backupService().createBackup(key);
    key.dispose();
    expect(backup.outcome, BackupOutcome.verified, reason: '$backup');
    expect(backup.manifest!.schemaVersion, schemaV2Version);
    expect(backup.manifest!.policyIds, isNotEmpty);
    expect(
      backup.manifest!.recordCounts.keys,
      isNot(contains('capture_items')),
    );
    final v2Dump = await v2.dumpLive();
    final v2Triggers = _triggers(v2.files.databasePath, testKey());
    expect(v2Triggers, hasLength(78));
    final container = '${v2.outbox.path}/${backup.name}';
    await v2.lifecycle.background();

    // This build (schema v3) restores it over its own dataset.
    final h = await RecoveryHarness.create();
    addTearDown(h.dispose);
    await h.seed();
    final staged = await _stage((key) => h.stager().stageFile(container, key));
    expect(staged.manifest.schemaVersion, schemaV2Version);
    await _replace(h, staged);
    expect(h.lifecycle.status.phase, StoragePhase.open);

    final dump = await h.dumpLive();
    for (final table in schemaV2Tables) {
      if (table == 'dataset_meta') continue;
      expect(dump[table], v2Dump[table], reason: table);
      expect(dump[table], isNotEmpty, reason: table);
    }
    expect(
      dump['dataset_meta']!.single,
      contains('schema_version: $captureSchemaVersion'),
    );
    for (final table in ['attachments', 'capture_items', 'backup_history']) {
      expect(dump[table], isEmpty, reason: table);
    }
    expect(
      dump['restore_provenance']!.single,
      contains('source_schema_version: 2'),
    );
    final liveKey = await _liveKey(h);
    final triggers = _triggers(h.files.databasePath, liveKey);
    expect(
      triggers.keys.toSet(),
      schemaTriggersFor(captureSchemaVersion).keys.toSet(),
    );
    for (final MapEntry(:key, :value) in v2Triggers.entries) {
      expect(triggers[key], value, reason: key);
    }
    for (final table in planningTables) {
      expect(dump[table], v2Dump[table], reason: table);
    }

    // The migrated dataset takes a slip.
    final ocr = FakeOcr();
    final service = _capture(h, ocr);
    final id = await _import(service, ocr, 7);
    expect(await service.confirm(id, _spending), isA<CapturePosted>());
    await h.lifecycle.background();
  });
}
