// 004 T011: the planning schema step (schema v2) on real
// SQLite3MultipleCiphers files. The prior-schema database is a real v1
// fixture (`test/fixtures/schema_v1_fixture.dart`): the captured v1 DDL,
// seeded with synthetic rows in every v1 table through the 002 code path.
// 005's capture step has since landed as v3 (ordering rule 1), so the v1 ->
// v2 step is run here under the v2 plan (`schemaV2Plan`) and checked
// against the captured real v2 schema; v1 -> v3 through every step is in
// `migrations_capture_test.dart`. Synthetic data only; no financial value
// is logged.
import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/ledger/application/ledger_service.dart';
import 'package:mobile/features/ledger/data/ledger_database.dart';
import 'package:mobile/features/ledger/data/migrations.dart';
import 'package:mobile/features/ledger/domain/entries.dart';
import 'package:mobile/features/ledger/domain/ledger_command.dart';
import 'package:mobile/features/ledger/domain/ledger_models.dart';

import '../fixtures/ledger_cases.dart';
import '../fixtures/schema_v1_fixture.dart';
import '../fixtures/schema_v2_fixture.dart';
import '../support/ledger_harness.dart';
import '../support/service_harness.dart';

const _planningTables = [
  'planning_meta',
  'planning_command_receipts',
  'benchmark_prices',
  'benchmark_price_retirements',
  'start_assertions',
  'assessment_snapshots',
  'assessment_contributions',
  'assessment_benchmarks_used',
  'assessment_receipts',
  'snapshot_annotations',
  'zakat_payments',
  'zakat_payment_revisions',
  'payment_allocations',
];

/// (type, name, sql) of every schema object, as a sorted set of lines.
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

/// Every row of every v1 table (projections and settings included).
Future<Map<String, List<String>>> _v1Rows(LedgerDatabase db) async => {
  for (final table in schemaV1Tables)
    table: [
      for (final r in await db.customSelect('SELECT * FROM $table').get())
        r.data.toString(),
    ]..sort(),
};

Future<void> _integrity(LedgerDatabase db) async {
  final check = await db.customSelect('PRAGMA integrity_check').get();
  expect(check.single.data.values.first, 'ok');
  expect(await db.customSelect('PRAGMA foreign_key_check').get(), isEmpty);
}

/// Inserts one planning command's receipt and bumps the planning revision,
/// in the caller's transaction, after [rows].
Future<void> _planningCommit(
  LedgerDatabase db,
  String commandId,
  String kind,
  Future<void> Function() rows, {
  String? ledgerCommandId,
}) => db.transaction(() async {
  final revision =
      (await db
              .customSelect(
                'SELECT planning_revision AS r FROM '
                'planning_meta',
              )
              .getSingle())
          .read<int>('r');
  await rows();
  await db.customStatement(
    'INSERT INTO planning_command_receipts (command_id, kind, '
    'payload_digest, resulting_planning_revision, ledger_command_id, '
    'recorded_at_utc) VALUES (?, ?, ?, ?, ?, 1)',
    [commandId, kind, 'digest', revision + 1, ledgerCommandId],
  );
  await db.customStatement(
    'UPDATE planning_meta SET planning_revision = ? WHERE singleton = 1',
    [revision + 1],
  );
});

Future<void> _insertPrice(LedgerDatabase db, String id, String command) =>
    db.customStatement(
      'INSERT INTO benchmark_prices (id, price_date, currency, price_minor, '
      'unit_code, unit_mass_mg, purity_numerator, purity_denominator, source, '
      'user_supplied, replaces_id, replacement_reason, command_id, '
      'recorded_at_utc) VALUES '
      "(?, '2026-03-01', 'THB:2:1', 400000, 'fineGram', 1000, '1', '1', "
      "'synthetic', 1, NULL, NULL, ?, 1)",
      [id, command],
    );

Future<void> _insertPayment(
  LedgerDatabase db,
  String id,
  String command,
) async {
  await db.customStatement(
    'INSERT INTO zakat_payment_revisions (payment_id, revision, '
    'prior_revision, state, amount_minor, currency, effective_date, '
    'time_zone_id, date_source, time_precision, ledger_link, command_id, '
    "recorded_at_utc) VALUES (?, 1, NULL, 'confirmed', 100000, 'THB:2:1', "
    "'2026-03-02', 'Asia/Bangkok', 'userEntered', 'dateOnly', 'none', ?, 1)",
    [id, command],
  );
  await db.customStatement(
    'INSERT INTO zakat_payments (id, current_revision) VALUES (?, 1)',
    [id],
  );
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late TempDataset template;
  late TempDataset ds;

  setUpAll(() async {
    template = await TempDataset.create('izakat_t011_v1_');
    await createSchemaV1Database(template);
    await seedSchemaV1Database(template);
  });
  tearDownAll(() async => template.delete());

  setUp(() async {
    ds = await TempDataset.create('izakat_t011_');
    await File(template.path).copy(ds.path);
  });
  tearDown(() async => ds.delete());

  group('the v1 fixture is a real prior-schema database', () {
    test(
      'it is at v1 with rows in every v1 table and no planning table',
      () async {
        final v1 = (await ds.open(plan: schemaV1Plan))!;
        expect(await _userVersion(v1.db), 1);
        expect(
          (await v1.db.select(v1.db.datasetMeta).getSingle()).schemaVersion,
          1,
        );
        for (final table in schemaV1Tables) {
          expect(await _count(v1.db, table), greaterThan(0), reason: table);
        }
        final schema = await _schema(v1.db);
        expect(schema.length, schemaV1Statements.length);
        expect(
          schema.keys.where((k) => _planningTables.any(k.endsWith)),
          isEmpty,
        );
        await _integrity(v1.db);
        await v1.close();
      },
    );

    test('its DDL is byte-identical to the same objects created by the '
        'current code (v2 is additive; v3 only widens two CHECKs)', () async {
      final fresh = await TempDataset.create('izakat_t011_fresh_');
      final ledger = await fresh.openReady();
      final current = await _schema(ledger.db);
      await ledger.close();
      await fresh.delete();
      for (final statement in schemaV1Statements) {
        expect(current.values, contains(widenedForV3(statement)));
      }
    });
  });

  group('fresh creation at the new version', () {
    test('creates every planning table, trigger and planning_meta at '
        'revision 0', () async {
      final fresh = await TempDataset.create('izakat_t011_fresh_');
      final ledger = await fresh.openReady();
      final db = ledger.db;
      final current = LedgerMigrationPlan.current.targetVersion;
      expect(planningSchemaVersion, 2);
      expect(current, greaterThan(planningSchemaVersion));
      expect(await _userVersion(db), current);
      expect(
        (await db.select(db.datasetMeta).getSingle()).schemaVersion,
        current,
      );
      final schema = await _schema(db);
      for (final table in _planningTables) {
        expect(schema.keys, contains('table $table'));
      }
      for (final name in planningSchemaTriggers.keys) {
        expect(schema.keys, contains('trigger $name'));
      }
      for (final name in ledgerSchemaTriggers.keys) {
        expect(schema.keys, contains('trigger $name'));
      }
      final meta = await db.select(db.planningMeta).get();
      expect(meta.single.planningRevision, 0);
      expect(await _count(db, 'planning_command_receipts'), 0);
      final strict = await db
          .customSelect(
            "SELECT name, strict FROM pragma_table_list WHERE schema = 'main' "
            "AND type = 'table' AND name NOT LIKE 'sqlite_%'",
          )
          .get();
      for (final row in strict) {
        expect(row.read<int>('strict'), 1, reason: row.read<String>('name'));
      }
      await _integrity(db);
      await ledger.close();
      await fresh.delete();
    });

    test('a test-only v1 plan still creates exactly the v1 objects (the two '
        'tables v3 rebuilds keep their widened CHECK)', () async {
      final fresh = await TempDataset.create('izakat_t011_v1plan_');
      final ledger = (await fresh.open(plan: schemaV1Plan))!;
      final schema = await _schema(ledger.db);
      expect(schema.values.toSet(), {
        for (final s in schemaV1Statements) widenedForV3(s),
      });
      await ledger.close();
      await fresh.delete();
    });
  });

  group('upgrade v1 -> v2', () {
    test('preserves every v1 row, trigger and constraint and adds the '
        'planning schema', () async {
      final v1 = (await ds.open(plan: schemaV1Plan))!;
      final rowsBefore = await _v1Rows(v1.db);
      final schemaBefore = await _schema(v1.db);
      final revisionBefore =
          (await v1.db.select(v1.db.datasetMeta).getSingle()).ledgerRevision;
      await v1.close();

      final ledger = (await ds.open(plan: schemaV2Plan))!;
      final db = ledger.db;
      expect(await _userVersion(db), 2);
      final meta = await db.select(db.datasetMeta).getSingle();
      expect(meta.schemaVersion, 2);
      expect(meta.ledgerRevision, revisionBefore);
      final rowsAfter = await _v1Rows(db);
      // Only dataset_meta.schema_version changes.
      expect(
        {...rowsAfter}..remove('dataset_meta'),
        {...rowsBefore}..remove('dataset_meta'),
      );
      final schemaAfter = await _schema(db);
      for (final entry in schemaBefore.entries) {
        expect(schemaAfter[entry.key], entry.value, reason: entry.key);
      }
      expect(
        (await db.select(db.planningMeta).get()).single.planningRevision,
        0,
      );
      await _integrity(db);
      await ledger.close();
    });

    test('the upgraded schema equals the real v2 schema', () async {
      final upgraded = (await ds.open(plan: schemaV2Plan))!;
      final a = await _schema(upgraded.db);
      await upgraded.close();
      expect(a.values.toSet(), schemaV2Statements.toSet());
      expect(a, hasLength(schemaV2Statements.length));
    });

    test('the 002 ledger keeps working after the upgrade', () async {
      final store = TestStore(ds);
      await store.open();
      final service = LedgerService(
        store: store,
        clock: FixedClock(),
        ids: CounterIds(),
      );
      final before = await service.currentRevision();
      final view = await service.readLedgerView(asOf: day(3, 31));
      expect(view.accounts, isNotEmpty);
      final result = await service.submit(
        LedgerCommand(
          id: const CommandId('after_upgrade'),
          expectedRevision: before,
          payload: EntryPayload(
            type: RoutineEntryType.expense,
            accountId: const AccountId('cash'),
            amount: baht(10),
            effectiveDate: on(3, 30),
          ),
        ),
      );
      expect(result, isA<Committed>(), reason: describeResult(result));
      expect((await service.currentRevision()).value, before.value + 1);
      await store.close();
    });

    test('reopening does not repeat the step', () async {
      await (await ds.open(plan: schemaV2Plan))!.close();
      final ledger = (await ds.open(plan: schemaV2Plan))!;
      expect(await _count(ledger.db, 'planning_meta'), 1);
      expect(await _userVersion(ledger.db), 2);
      await ledger.close();
    });

    test('an injected failure mid-step rolls back to an openable v1', () async {
      final failing = LedgerMigrationPlan(
        targetVersion: 2,
        steps: {
          2: (db, m) async {
            await planningSchemaStep(db, m);
            throw StateError('simulated failure mid-step');
          },
        },
      );
      await ds.open(
        plan: failing,
        expectOutcome: LedgerOpenOutcome.migrationFailed,
      );
      final v1 = (await ds.open(plan: schemaV1Plan))!;
      expect(await _userVersion(v1.db), 1);
      final schema = await _schema(v1.db);
      expect(schema.values.toSet(), schemaV1Statements.toSet());
      for (final table in schemaV1Tables) {
        expect(await _count(v1.db, table), greaterThan(0), reason: table);
      }
      await _integrity(v1.db);
      await v1.close();
      // A later open upgrades it.
      final ledger = (await ds.open(plan: schemaV2Plan))!;
      expect(await _userVersion(ledger.db), 2);
      await ledger.close();
    });

    test('a v2 database is refused by a v1 build, never downgraded', () async {
      await (await ds.open(plan: schemaV2Plan))!.close();
      await ds.open(
        plan: schemaV1Plan,
        expectOutcome: LedgerOpenOutcome.schemaTooNew,
      );
      final ledger = await ds.openReady();
      expect(await _count(ledger.db, 'planning_meta'), 1);
      await ledger.close();
    });
  });

  group('planning triggers', () {
    late OpenLedger ledger;
    late LedgerDatabase db;

    setUp(() async {
      ledger = await ds.openReady();
      db = ledger.db;
      await _planningCommit(db, 'p_price', 'recordBenchmarkPrice', () async {
        await _insertPrice(db, 'price1', 'p_price');
      });
      await _planningCommit(db, 'p_pay', 'recordPayment', () async {
        await _insertPayment(db, 'pay1', 'p_pay');
      });
    });
    tearDown(() async => ledger.close());

    Future<void> expectRejected(String statement) async {
      final before = await _schemaRows(db);
      await expectLater(
        db.transaction(() => db.customStatement(statement)),
        throwsA(anything),
        reason: statement,
      );
      expect(await _schemaRows(db), before);
    }

    test('append-only history rejects updates and deletes', () async {
      for (final table in [
        'planning_command_receipts',
        'benchmark_prices',
        'zakat_payment_revisions',
      ]) {
        await expectRejected('UPDATE $table SET recorded_at_utc = 2 WHERE 1');
        await expectRejected('DELETE FROM $table');
      }
      for (final table in _appendOnlyPlanningTables) {
        expect(
          planningSchemaTriggers.keys,
          containsAll(['${table}_no_update', '${table}_no_delete']),
        );
      }
    });

    test('planning_meta and payments cannot be deleted; the revision moves '
        'only by one with a receipt', () async {
      await expectRejected('DELETE FROM planning_meta');
      await expectRejected('DELETE FROM zakat_payments');
      await expectRejected('UPDATE planning_meta SET planning_revision = 5');
      await expectRejected('UPDATE planning_meta SET planning_revision = 3');
      await expectRejected('UPDATE planning_meta SET planning_revision = 1');
      await expectRejected(
        'INSERT INTO planning_command_receipts VALUES '
        "('p_skip', 'recordPayment', 'd', 7, NULL, 1)",
      );
    });

    test('the payment pointer must name the latest revision', () async {
      await expectRejected(
        "UPDATE zakat_payments SET current_revision = 2 WHERE id = 'pay1'",
      );
      await expectRejected(
        "INSERT INTO zakat_payments (id, current_revision) VALUES ('px', 1)",
      );
    });

    test('rows without their receipt cannot commit (deferred FK)', () async {
      await expectLater(
        db.transaction(() => _insertPrice(db, 'price2', 'p_missing')),
        throwsA(anything),
      );
      expect(await _count(db, 'benchmark_prices'), 1);
    });

    test(
      'a committed snapshot accepts no new child rows and no edit',
      () async {
        expect(
          planningSchemaTriggers.keys,
          containsAll([
            'assessment_contributions_sealed',
            'assessment_benchmarks_used_sealed',
            'assessment_receipts_sealed',
          ]),
        );
        await _planningCommit(db, 'p_snap', 'saveSnapshot', () async {
          await _insertSnapshot(db, 'snap1', 'p_snap');
          await _insertContribution(db, 'snap1', 'cash', 0);
        });
        await expectRejected(_contributionSql('snap1', 'bank', 1));
        await expectRejected(
          "UPDATE assessment_snapshots SET amount_kind = 'none' "
          "WHERE id = 'snap1'",
        );
        await expectRejected("DELETE FROM assessment_snapshots");
        await expectRejected(
          "UPDATE assessment_contributions SET position = 5",
        );
      },
    );

    test(
      'snapshot CHECKs reject a provisional amount that needs review',
      () async {
        await expectLater(
          _planningCommit(db, 'p_bad', 'saveSnapshot', () async {
            await _insertSnapshot(
              db,
              'snap_bad',
              'p_bad',
              amountKind: 'provisional',
              zakatMinor: 100,
            );
          }),
          throwsA(anything),
        );
        expect(await _count(db, 'assessment_snapshots'), 0);
      },
    );

    test('the referential check stays clean', () async {
      await _integrity(db);
    });
  });

  group('beforeOpen', () {
    test('fails closed on any missing planning trigger', () async {
      await (await ds.openReady()).close();
      final base = await TempDataset.create('izakat_t011_base_');
      await File(ds.path).copy(base.path);
      for (final name in planningSchemaTriggers.keys) {
        await File(base.path).copy(ds.path);
        final ledger = await ds.openReady();
        await ledger.db.customStatement('DROP TRIGGER $name');
        await ledger.close();
        await ds.open(expectOutcome: LedgerOpenOutcome.integrityFailure);
      }
      await base.delete();
    });

    test('fails closed without the planning_meta row', () async {
      await (await ds.openReady()).close();
      final ledger = await ds.openReady();
      await ledger.db.customStatement('DROP TRIGGER planning_meta_no_delete');
      await ledger.db.customStatement('DELETE FROM planning_meta');
      await ledger.db.customStatement(
        planningSchemaTriggers['planning_meta_no_delete']!,
      );
      await ledger.close();
      await ds.open(expectOutcome: LedgerOpenOutcome.integrityFailure);
    });
  });
}

Future<void> _insertSnapshot(
  LedgerDatabase db,
  String id,
  String command, {
  String amountKind = 'none',
  int? zakatMinor,
}) => db.customStatement(
  'INSERT INTO assessment_snapshots (id, supersedes_id, as_of_date, '
  'anniversary_date, anniversary_hijri, hawl_start_date, hawl_start_hijri, '
  'hawl_start_evidence, convention_id, policy_id, policy_status, '
  'policy_status_code, display_status, evidence, reasons, input_issues, '
  'base_kind, base_minor, known_subtotal_minor, threshold_minor, '
  'threshold_exact_numerator, threshold_exact_denominator, amount_kind, '
  'zakat_minor, zakat_exact_numerator, zakat_exact_denominator, '
  'was_rounded, formula_key, currency, ledger_revision, planning_revision, '
  'inputs_encoding, inputs_digest, explanation, command_id, '
  "recorded_at_utc) VALUES (?, NULL, '2026-01-21', '2026-01-21', "
  "'1447-08-02', NULL, NULL, NULL, 'tabular-civil-2026.1', "
  "'provisional-2026.1', 'unapproved', 'needsReview', 'needsReview', NULL, "
  "'l0[]', 'l0[]', 'unknown', NULL, NULL, NULL, NULL, NULL, ?, ?, ?, ?, 0, "
  "'formula', 'THB:2:1', 0, 0, X'6c305b5d', ?, 'l0[]', ?, 1)",
  [
    id,
    amountKind,
    zakatMinor,
    zakatMinor == null ? null : '$zakatMinor',
    zakatMinor == null ? null : '1',
    'a' * 64,
    command,
  ],
);

String _contributionSql(String snapshot, String account, int position) =>
    'INSERT INTO assessment_contributions (snapshot_id, account_id, '
    'position, account_name_at_save, account_type, currency, owned_minor, '
    'owned_status, selection_mode, specified_minor, selection_freshness, '
    'contribution_minor, contribution_status, fx_evidence_id, '
    'fx_rate_numerator, fx_rate_denominator, was_rounded, '
    "last_valuation_date, anniversary_confirmation) VALUES ('$snapshot', "
    "'$account', $position, 'Synthetic', 'cash', 'THB:2:1', 100, 'known', "
    "'full', NULL, 'none', 100, 'included', NULL, NULL, NULL, 0, NULL, "
    "'notRequired')";

Future<void> _insertContribution(
  LedgerDatabase db,
  String snapshot,
  String account,
  int position,
) => db.customStatement(_contributionSql(snapshot, account, position));

const _appendOnlyPlanningTables = [
  'planning_command_receipts',
  'benchmark_prices',
  'benchmark_price_retirements',
  'start_assertions',
  'assessment_snapshots',
  'assessment_contributions',
  'assessment_benchmarks_used',
  'assessment_receipts',
  'snapshot_annotations',
  'zakat_payment_revisions',
  'payment_allocations',
];

Future<Map<String, int>> _schemaRows(LedgerDatabase db) async => {
  for (final table in _planningTables) table: await _count(db, table),
  'planning_revision':
      (await db
              .customSelect('SELECT planning_revision AS r FROM planning_meta')
              .getSingle())
          .read<int>('r'),
};
