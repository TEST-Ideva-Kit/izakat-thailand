// 005 T003: the capture schema step (schema v3) on real SQLite3MultipleCiphers
// files. Schema v2 (004 planning) landed first, so this step is v3 and
// upgrades a real v2 database (`test/fixtures/schema_v2_fixture.dart`: the
// captured v2 DDL, seeded with synthetic rows in every v2 table through the
// 002 and 004 code paths), and a real v1 database through every step
// (004 data-model "Schema version ordering", rules 2 and 3). The step
// rebuilds `operation_revisions` and `settings` to widen their CHECKs; every
// row, index and trigger (002 and 004) must survive byte for byte.
// Synthetic data only; no financial value is logged.
import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/ledger/application/ledger_service.dart';
import 'package:mobile/features/ledger/data/ledger_database.dart';
import 'package:mobile/features/ledger/data/migrations.dart';
import 'package:mobile/features/ledger/domain/entries.dart';
import 'package:mobile/features/ledger/domain/ledger_command.dart';
import 'package:mobile/features/ledger/domain/ledger_models.dart';
import 'package:mobile/features/zakat/application/benchmark_records.dart';
import 'package:mobile/features/zakat/application/planning_commands.dart';

import '../fixtures/ledger_cases.dart';
import '../fixtures/schema_v1_fixture.dart';
import '../fixtures/schema_v2_fixture.dart';
import '../support/ledger_harness.dart';
import '../support/service_harness.dart';
import '../zakat/support/planning_store.dart';

const _captureTables = [
  'attachments',
  'capture_items',
  'capture_fields',
  'capture_duplicate_flags',
  'capture_links',
  'operation_attachments',
  'payment_attachments',
  'backup_history',
  'export_history',
  'restore_provenance',
];

/// `type name` to stored SQL of every schema object.
Future<Map<String, String>> _schema(LedgerDatabase db) async {
  final rows = await db
      .customSelect(
        'SELECT type, name, sql FROM sqlite_master '
        "WHERE sql IS NOT NULL AND name NOT LIKE 'sqlite_%'",
      )
      .get();
  return {
    for (final r in rows)
      '${r.read<String>('type')} ${r.read<String>('name')}': r.read<String>(
        'sql',
      ),
  };
}

Future<int> _userVersion(LedgerDatabase db) async =>
    (await db.customSelect('PRAGMA user_version').getSingle()).data.values.first
        as int;

Future<int> _count(LedgerDatabase db, String table) async =>
    (await db.customSelect('SELECT count(*) AS c FROM $table').getSingle())
        .read<int>('c');

/// Every row of [tables], in rowid order (rebuilt tables keep it).
Future<Map<String, List<String>>> _rows(
  LedgerDatabase db,
  List<String> tables,
) async => {
  for (final table in tables)
    table: [
      for (final r
          in await db.customSelect('SELECT * FROM $table ORDER BY rowid').get())
        r.data.toString(),
    ],
};

Future<void> _integrity(LedgerDatabase db) async {
  final check = await db.customSelect('PRAGMA integrity_check').get();
  expect(check.single.data.values.first, 'ok');
  expect(await db.customSelect('PRAGMA foreign_key_check').get(), isEmpty);
}

/// The v2 schema objects as v3 must hold them.
Set<String> get _v2InV3 => {
  for (final s in schemaV2Statements) widenedForV3(s),
};

Future<void> _expectV2(TempDataset ds, Map<String, List<String>> rows) async {
  final v2 = (await ds.open(plan: schemaV2Plan))!;
  expect(await _userVersion(v2.db), 2);
  expect((await _schema(v2.db)).values.toSet(), schemaV2Statements.toSet());
  expect(await _rows(v2.db, schemaV2Tables), rows);
  await _integrity(v2.db);
  await v2.close();
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late TempDataset v2Template;
  late TempDataset v1Template;
  late TempDataset ds;

  setUpAll(() async {
    v2Template = await TempDataset.create('izakat_t003_v2_');
    await createSchemaV2Database(v2Template);
    await seedSchemaV2Database(v2Template);
    v1Template = await TempDataset.create('izakat_t003_v1_');
    await createSchemaV1Database(v1Template);
    await seedSchemaV1Database(v1Template);
  });
  tearDownAll(() async {
    await v2Template.delete();
    await v1Template.delete();
  });

  setUp(() async {
    ds = await TempDataset.create('izakat_t003_');
    await File(v2Template.path).copy(ds.path);
  });
  tearDown(() async => ds.delete());

  group('the v2 fixture is a real prior-schema database', () {
    test('it is at v2 with rows in every v2 table and no v3 table', () async {
      final v2 = (await ds.open(plan: schemaV2Plan))!;
      expect(await _userVersion(v2.db), 2);
      for (final table in schemaV2Tables) {
        expect(await _count(v2.db, table), greaterThan(0), reason: table);
      }
      final schema = await _schema(v2.db);
      expect(schema.length, schemaV2Statements.length);
      for (final table in _captureTables) {
        expect(schema.keys, isNot(contains('table $table')));
      }
      await _integrity(v2.db);
      await v2.close();
    });

    test('its DDL is what the real planning step makes of the v1 '
        'fixture', () async {
      final v1 = await TempDataset.create('izakat_t003_v1copy_');
      await File(v1Template.path).copy(v1.path);
      final upgraded = (await v1.open(plan: schemaV2Plan))!;
      expect((await _schema(upgraded.db)).values.toSet(), {
        ...schemaV2Statements,
      });
      await upgraded.close();
      await v1.delete();
    });

    test('the current code creates every v2 object byte for byte, except '
        'the two rebuilt tables, which differ only by the widened '
        'CHECK', () async {
      final fresh = await TempDataset.create('izakat_t003_fresh_');
      final ledger = await fresh.openReady();
      final current = (await _schema(ledger.db)).values.toSet();
      await ledger.close();
      await fresh.delete();
      var rebuilt = 0;
      for (final statement in schemaV2Statements) {
        final widened = widenedForV3(statement);
        expect(current, contains(widened));
        if (widened != statement) rebuilt++;
      }
      expect(rebuilt, schemaV3Rebuilds.length);
    });
  });

  group('fresh creation at v3', () {
    test('creates every capture table and trigger; every table is STRICT', () async {
      final fresh = await TempDataset.create('izakat_t003_fresh_');
      final ledger = await fresh.openReady();
      final db = ledger.db;
      expect(captureSchemaVersion, 3);
      expect(LedgerMigrationPlan.current.targetVersion, captureSchemaVersion);
      expect(await _userVersion(db), 3);
      expect((await db.select(db.datasetMeta).getSingle()).schemaVersion, 3);
      final schema = await _schema(db);
      for (final table in _captureTables) {
        expect(schema.keys, contains('table $table'));
        expect(await _count(db, table), 0, reason: table);
      }
      for (final name in schemaTriggersFor(3).keys) {
        expect(schema.keys, contains('trigger $name'));
      }
      expect(captureSchemaTriggers, hasLength(12));
      // Exactly the v2 objects (widened) plus the capture tables and
      // triggers.
      final extra = schema.entries
          .where((e) => !_v2InV3.contains(e.value))
          .map((e) => e.key)
          .toSet();
      expect(extra, {
        for (final t in _captureTables) 'table $t',
        for (final t in captureSchemaTriggers.keys) 'trigger $t',
      });
      final strict = await db
          .customSelect(
            "SELECT name, strict FROM pragma_table_list WHERE schema = 'main' "
            "AND type = 'table' AND name NOT LIKE 'sqlite_%'",
          )
          .get();
      expect(strict, hasLength(48));
      for (final row in strict) {
        expect(row.read<int>('strict'), 1, reason: row.read<String>('name'));
      }
      await _integrity(db);
      await ledger.close();
      await fresh.delete();
    });
  });

  group('upgrade v2 -> v3', () {
    test('preserves every v2 row, index and trigger (002 and 004) and '
        'adds the capture schema', () async {
      final v2 = (await ds.open(plan: schemaV2Plan))!;
      final rowsBefore = await _rows(v2.db, schemaV2Tables);
      final schemaBefore = await _schema(v2.db);
      final meta = await v2.db.select(v2.db.datasetMeta).getSingle();
      final planningBefore = await _count(v2.db, 'planning_command_receipts');
      await v2.close();

      final ledger = await ds.openReady();
      final db = ledger.db;
      expect(await _userVersion(db), 3);
      final after = await db.select(db.datasetMeta).getSingle();
      expect(after.schemaVersion, 3);
      expect(after.ledgerRevision, meta.ledgerRevision);
      expect(after.datasetId, meta.datasetId);
      // Every row of every v2 table, in rowid order, is unchanged; only
      // dataset_meta.schema_version moves.
      final rowsAfter = await _rows(db, schemaV2Tables);
      expect(
        {...rowsAfter}..remove('dataset_meta'),
        {...rowsBefore}..remove('dataset_meta'),
      );
      expect(await _count(db, 'planning_command_receipts'), planningBefore);
      // Every v2 object keeps its exact SQL except the two rebuilt tables,
      // whose only change is the widened CHECK. All 78 v2 triggers (46 from
      // 002, 32 from 004, including those that read operation_revisions)
      // and the 4 indexes are byte-identical.
      final schemaAfter = await _schema(db);
      var triggers = 0;
      for (final MapEntry(:key, :value) in schemaBefore.entries) {
        expect(schemaAfter[key], widenedForV3(value), reason: key);
        if (key.startsWith('trigger ')) {
          expect(schemaAfter[key], value, reason: key);
          triggers++;
        }
      }
      expect(triggers, 78);
      expect(
        schemaBefore.entries
            .where((e) => e.value.contains('operation_revisions'))
            .where((e) => e.key.startsWith('trigger '))
            .length,
        greaterThan(5),
      );
      for (final table in _captureTables) {
        expect(await _count(db, table), 0, reason: table);
      }
      await _integrity(db);
      await ledger.close();
    });

    test('the upgraded schema equals a fresh v3 schema', () async {
      final upgraded = await ds.openReady();
      final a = await _schema(upgraded.db);
      await upgraded.close();
      final fresh = await TempDataset.create('izakat_t003_fresh_');
      final ledger = await fresh.openReady();
      final b = await _schema(ledger.db);
      await ledger.close();
      await fresh.delete();
      expect(a, b);
    });

    test('the rebuilt tables accept the new values and still reject unknown '
        'ones', () async {
      final ledger = await ds.openReady();
      final db = ledger.db;
      final source = await db
          .customSelect(
            "SELECT sql FROM sqlite_master WHERE name = 'operation_revisions'",
          )
          .getSingle();
      expect(source.read<String>('sql'), contains("'pasted', 'slip')"));
      await db.customStatement(
        "INSERT INTO settings VALUES ('captureDiscoveryEnabled', 'false')",
      );
      await db.customStatement(
        'INSERT INTO settings VALUES '
        "('backupReminderLastVerifiedAt', '2026-10-18T00:00:00Z')",
      );
      await expectLater(
        db.customStatement("INSERT INTO settings VALUES ('balance', '1')"),
        throwsA(anything),
      );
      await ledger.close();
    });

    test('the 002 ledger posts a slip entry and the 004 planning repository '
        'commits after the upgrade', () async {
      final store = TestStore(ds);
      await store.open();
      final service = LedgerService(
        store: store,
        clock: FixedClock(),
        ids: CounterIds(),
      );
      final before = await service.currentRevision();
      final result = await service.submit(
        LedgerCommand(
          id: const CommandId('slip_after_upgrade'),
          expectedRevision: before,
          payload: EntryPayload(
            type: RoutineEntryType.expense,
            accountId: const AccountId('cash'),
            amount: baht(10),
            effectiveDate: on(3, 30),
            source: EntrySource.slip,
          ),
        ),
      );
      expect(result, isA<Committed>(), reason: describeResult(result));
      final stored = await store.ledger.db
          .customSelect(
            'SELECT entry_source FROM operation_revisions WHERE command_id = '
            "'slip_after_upgrade'",
          )
          .getSingle();
      expect(stored.read<String>('entry_source'), 'slip');
      final snapshot = await store.session!.repository.readSnapshot(
        today: testToday,
        recordedAtUtc: fixedClock(),
      );
      expect(
        snapshot.context.current.where((r) => r.source == EntrySource.slip),
        hasLength(1),
      );

      final planning = PlanningHarness.attached(
        service,
        store.session!.repository,
      );
      final revision = await planning.planningRevision();
      await planning.ok(
        'c_after_upgrade',
        RecordBenchmarkPricePayload(
          priceId: 'p_after',
          priceDate: d('2026-03-30'),
          priceText: '4100.00',
          unit: BenchmarkUnitCode.fineGram,
          source: 'Synthetic board',
        ),
      );
      expect(await planning.planningRevision(), revision + 1);
      await store.close();
    });

    test('reopening does not repeat the step', () async {
      await (await ds.openReady()).close();
      final ledger = await ds.openReady();
      expect(await _userVersion(ledger.db), 3);
      expect(await _count(ledger.db, 'planning_meta'), 1);
      await ledger.close();
    });

    test('an injected failure after the operation_revisions rebuild rolls '
        'back to an openable v2', () async {
      final v2 = (await ds.open(plan: schemaV2Plan))!;
      final rows = await _rows(v2.db, schemaV2Tables);
      await v2.close();
      final failing = LedgerMigrationPlan(
        targetVersion: 3,
        steps: {
          ...schemaV2Plan.steps,
          3: (db, m) async {
            await m.alterTable(TableMigration(db.operationRevisions));
            throw StateError('simulated failure inside the rebuild');
          },
        },
      );
      await ds.open(
        plan: failing,
        expectOutcome: LedgerOpenOutcome.migrationFailed,
      );
      await _expectV2(ds, rows);
      final ledger = await ds.openReady();
      expect(await _userVersion(ledger.db), 3);
      await ledger.close();
    });

    test('an injected failure after the whole step rolls back to an '
        'openable v2', () async {
      final v2 = (await ds.open(plan: schemaV2Plan))!;
      final rows = await _rows(v2.db, schemaV2Tables);
      await v2.close();
      final failing = LedgerMigrationPlan(
        targetVersion: 3,
        steps: {
          ...schemaV2Plan.steps,
          3: (db, m) async {
            await captureSchemaStep(db, m);
            throw StateError('simulated failure mid-step');
          },
        },
      );
      await ds.open(
        plan: failing,
        expectOutcome: LedgerOpenOutcome.migrationFailed,
      );
      await _expectV2(ds, rows);
      final ledger = await ds.openReady();
      expect(await _userVersion(ledger.db), 3);
      await ledger.close();
    });

    test('a step that would leave a dangling reference is refused before '
        'commit (enforcement is off during the upgrade)', () async {
      final v2 = (await ds.open(plan: schemaV2Plan))!;
      final rows = await _rows(v2.db, schemaV2Tables);
      await v2.close();
      final orphaning = LedgerMigrationPlan(
        targetVersion: 3,
        steps: {
          ...schemaV2Plan.steps,
          3: (db, m) async {
            await captureSchemaStep(db, m);
            await db.customStatement(
              'INSERT INTO operation_attachments VALUES '
              "('no_such_operation', 'no_such_attachment')",
            );
          },
        },
      );
      await ds.open(
        plan: orphaning,
        expectOutcome: LedgerOpenOutcome.integrityFailure,
      );
      await _expectV2(ds, rows);
    });

    test('a v3 database is refused by a v2 build, never downgraded', () async {
      await (await ds.openReady()).close();
      await ds.open(
        plan: schemaV2Plan,
        expectOutcome: LedgerOpenOutcome.schemaTooNew,
      );
      final ledger = await ds.openReady();
      expect(await _userVersion(ledger.db), 3);
      await ledger.close();
    });
  });

  test('upgrade v1 -> v3 runs every step and equals a fresh v3 '
      'schema', () async {
    final v1 = await TempDataset.create('izakat_t003_v1up_');
    await File(v1Template.path).copy(v1.path);
    final before = (await v1.open(plan: schemaV1Plan))!;
    final rowsBefore = await _rows(before.db, schemaV1Tables);
    await before.close();
    final ledger = await v1.openReady();
    expect(await _userVersion(ledger.db), 3);
    final rowsAfter = await _rows(ledger.db, schemaV1Tables);
    expect(
      {...rowsAfter}..remove('dataset_meta'),
      {...rowsBefore}..remove('dataset_meta'),
    );
    expect(await _count(ledger.db, 'planning_meta'), 1);
    final upgraded = await _schema(ledger.db);
    await _integrity(ledger.db);
    await ledger.close();
    await v1.delete();
    final fresh = await TempDataset.create('izakat_t003_fresh_');
    final created = await fresh.openReady();
    expect(upgraded, await _schema(created.db));
    await created.close();
    await fresh.delete();
  });

  group('capture constraints and triggers', () {
    late OpenLedger ledger;
    late LedgerDatabase db;
    const hex = 'ab';
    final fingerprint = hex * 32;

    String item(
      String id, {
      String state = 'awaitingReview',
      String? attachment = 'att1',
      String? fp,
      String? pendingId,
      String? pending,
      String? posted,
      String ocrStatus = 'notRun',
      String? ocrText,
    }) =>
        'INSERT INTO capture_items (id, source, state, attachment_id, '
        'fingerprint, ocr_status, ocr_engine_id, ocr_engine_version, '
        'ocr_text, template_id, template_version, pending_command_id, '
        'pending_command, posted_operation_id, created_at_utc, '
        'updated_at_utc, row_version) VALUES '
        "('$id', 'imagePick', '$state', ${_q(attachment)}, "
        '${_q(attachment == null ? null : (fp ?? fingerprint))}, '
        "'$ocrStatus', NULL, NULL, ${_q(ocrText)}, NULL, NULL, "
        '${_q(pendingId)}, ${_q(pending)}, ${_q(posted)}, 1, 1, 1)';

    setUp(() async {
      ledger = await ds.openReady();
      db = ledger.db;
      await db.customStatement(
        'INSERT INTO attachments VALUES '
        "('att1', 'image/jpeg', 3, '$fingerprint', X'010203', 1)",
      );
    });
    tearDown(() async => ledger.close());

    Future<void> rejected(String statement) async {
      await expectLater(
        db.transaction(() => db.customStatement(statement)),
        throwsA(anything),
        reason: statement,
      );
    }

    test('attachments: allowlisted media type, size, digest shape', () async {
      await rejected(
        'INSERT INTO attachments VALUES '
        "('a2', 'image/gif', 1, '${'cd' * 32}', X'01', 1)",
      );
      await rejected(
        'INSERT INTO attachments VALUES '
        "('a2', 'image/png', 2, '${'cd' * 32}', X'01', 1)",
      );
      await rejected(
        'INSERT INTO attachments VALUES '
        "('a2', 'image/png', 1, '${'CD' * 32}', X'01', 1)",
      );
      await rejected(
        'INSERT INTO attachments VALUES '
        "('a2', 'image/png', 1, '$fingerprint', X'01', 1)",
      );
      await rejected(
        'INSERT INTO attachments VALUES '
        "('a2', 'image/png', 15728641, '${'cd' * 32}', X'01', 1)",
      );
    });

    test('items: confirming holds exactly a command, posted exactly an '
        'operation, a fingerprint needs its attachment', () async {
      await rejected(item('i1', state: 'confirming'));
      await rejected(item('i1', state: 'confirming', pendingId: 'cmd1'));
      await rejected(item('i1', pendingId: 'cmd1', pending: '{}'));
      await rejected(item('i1', state: 'posted'));
      await rejected(item('i1', posted: 'lunch'));
      await rejected(item('i1', state: 'posted', posted: 'no_such_op'));
      await rejected(
        item('i1', attachment: null, fp: null).replaceFirst(
          'NULL, NULL, \'notRun\'',
          "NULL, '$fingerprint', 'notRun'",
        ),
      );
      await rejected(item('i1', ocrText: 'text without recognition'));
      await db.customStatement(
        item('i1', state: 'confirming', pendingId: 'cmd1', pending: '{}'),
      );
      await db.customStatement(
        item('i2', attachment: null, state: 'posted', posted: 'lunch'),
      );
      await rejected(item('i3'));
    });

    test('fields: notRead holds no value, read needs one, ambiguous needs '
        'candidates, userCorrected keeps the original', () async {
      await db.customStatement(item('i1'));
      String field(
        String f,
        String state, {
        String? value,
        String? candidates,
        String? original,
        String? source,
      }) =>
          'INSERT INTO capture_fields VALUES '
          "('i1', '$f', '$state', ${_q(source)}, ${_q(value)}, "
          '${_q(candidates)}, ${_q(original)})';
      await rejected(field('amount', 'notRead', value: '1250.00'));
      await rejected(field('amount', 'notRead', source: 'text'));
      await rejected(field('amount', 'read'));
      await rejected(field('amount', 'read', value: ''));
      await rejected(field('date', 'ambiguous'));
      await rejected(field('date', 'ambiguous', candidates: '[]'));
      await rejected(field('amount', 'userCorrected', value: '1250.00'));
      await rejected(field('balance', 'read', value: '1'));
      await db.customStatement(field('amount', 'notRead'));
      await db.customStatement(
        field('date', 'ambiguous', candidates: '["2026-10-17","2069-10-17"]'),
      );
      await db.customStatement(
        field('currency', 'userCorrected', value: 'THB', original: 'USD'),
      );
    });

    test('posted items are final; deletion waits for recovery and for the '
        'operation to be voided; row_version moves by one', () async {
      await db.customStatement(item('i1'));
      await rejected(
        "UPDATE capture_items SET state = 'dismissed' WHERE id = 'i1'",
      );
      await rejected(
        "UPDATE capture_items SET state = 'dismissed', row_version = 3 "
        "WHERE id = 'i1'",
      );
      await db.customStatement(
        "UPDATE capture_items SET state = 'dismissed', row_version = 2 "
        "WHERE id = 'i1'",
      );
      await db.customStatement(
        item(
          'c1',
          attachment: null,
          state: 'confirming',
          pendingId: 'k1',
          pending: '{}',
        ),
      );
      await rejected("DELETE FROM capture_items WHERE id = 'c1'");
      await db.customStatement(
        item('p1', attachment: null, state: 'posted', posted: 'lunch'),
      );
      await db.customStatement(
        item('p2', attachment: null, state: 'posted', posted: 'coffee'),
      );
      await rejected(
        "UPDATE capture_items SET row_version = 2 WHERE id = 'p1'",
      );
      // `lunch` is active; `coffee` was voided by the v1 fixture.
      await rejected("DELETE FROM capture_items WHERE id = 'p1'");
      await db.customStatement("DELETE FROM capture_items WHERE id = 'p2'");
      await db.customStatement("DELETE FROM capture_items WHERE id = 'i1'");
    });

    test('a duplicate decision is made once; links, history and provenance '
        'are append-only', () async {
      await db.customStatement(item('i1'));
      await db.customStatement(
        "INSERT INTO capture_duplicate_flags VALUES ('i1', 0, "
        "'probableOperation', 'amountDate', NULL, 'lunch', 'open')",
      );
      await rejected(
        "INSERT INTO capture_duplicate_flags VALUES ('i1', 1, "
        "'probableOperation', 'amountDate', 'i1', NULL, 'open')",
      );
      await db.customStatement(
        "UPDATE capture_duplicate_flags SET resolved = 'confirmedDistinct'",
      );
      await rejected("UPDATE capture_duplicate_flags SET resolved = 'open'");
      await db.customStatement(
        "INSERT INTO capture_links VALUES ('gone_item', 'lunch', 'att1', 1)",
      );
      await db.customStatement(
        'INSERT INTO backup_history VALUES '
        "('h1', 'backup', 'verified', 1, 3, 10, 1, 2, "
        "'izakat-backup-20261018-0900.izkbak')",
      );
      await rejected(
        'INSERT INTO backup_history VALUES '
        "('h2', 'backup', 'verified', 1, 3, 10, 1, 2, '/tmp/x.izkbak')",
      );
      await rejected(
        'INSERT INTO backup_history VALUES '
        "('h2', 'backup', '125000 THB', 1, 3, 10, 1, 2, NULL)",
      );
      await db.customStatement(
        "INSERT INTO export_history VALUES ('e1', 'csvSummary', 1, "
        "'notAvailableInThisBuild', 1)",
      );
      await db.customStatement(
        'INSERT INTO restore_provenance VALUES '
        "('${'1' * 32}', 2, '${'2' * 32}', 1, 1, 2)",
      );
      for (final table in [
        'capture_links',
        'backup_history',
        'export_history',
        'restore_provenance',
      ]) {
        await rejected('DELETE FROM $table');
        await rejected('UPDATE $table SET rowid = rowid');
      }
      // A linked attachment cannot be removed.
      await rejected("DELETE FROM attachments WHERE id = 'att1'");
    });

    test('payment_attachments links a 004 payment and an attachment', () async {
      await db.customStatement(
        "INSERT INTO payment_attachments VALUES ('pay1', 'att1')",
      );
      await rejected(
        "INSERT INTO payment_attachments VALUES ('no_payment', 'att1')",
      );
      await rejected(
        "INSERT INTO payment_attachments VALUES ('pay1', 'no_attachment')",
      );
      await _integrity(db);
    });
  });

  group('beforeOpen', () {
    test('fails closed on any missing capture trigger', () async {
      await (await ds.openReady()).close();
      final base = await TempDataset.create('izakat_t003_base_');
      await File(ds.path).copy(base.path);
      for (final name in captureSchemaTriggers.keys) {
        await File(base.path).copy(ds.path);
        final ledger = await ds.openReady();
        await ledger.db.customStatement('DROP TRIGGER $name');
        await ledger.close();
        await ds.open(expectOutcome: LedgerOpenOutcome.integrityFailure);
      }
      await base.delete();
    });
  });
}

String _q(String? value) => value == null ? 'NULL' : "'$value'";
