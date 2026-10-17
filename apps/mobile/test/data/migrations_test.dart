// T016: encrypted schema creation, integrity constraints and non-destructive
// migrations, on real SQLite3MultipleCiphers files on the host.
//
// The shipped schema is v2 (004 planning step; its upgrade from a real v1
// fixture is tested in migrations_planning_test.dart). The upgrade tests
// here use an explicit TEST-ONLY step (`_probeStep`) one version above the
// shipped schema: a database created at the current version is upgraded
// to it. Future shipped upgrades need fixtures created by the real previous
// release. Synthetic data only.
import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/ledger/data/ledger_database.dart';
import 'package:mobile/features/ledger/data/migrations.dart';

import '../support/ledger_harness.dart';

const _expectedTables = {
  'dataset_meta',
  'accounts',
  'account_revisions',
  'operations',
  'operation_revisions',
  'movements',
  'transfer_details',
  'observations',
  'observation_coverage',
  'ownership_evidence',
  'selection_revisions',
  'aggregation_groups',
  'aggregation_members',
  'aggregation_revisions',
  'fx_evidence',
  'fx_evidence_retirements',
  'categories',
  'templates',
  'drafts',
  'template_occurrences',
  'command_receipts',
  'receipt_operations',
  'balance_projection',
  'review_items',
  'settings',
};

Future<void> _probeStep(LedgerDatabase db, Migrator m) async {
  await db.customStatement(
    'CREATE TABLE upgrade_probe (id TEXT PRIMARY KEY, label TEXT NOT NULL) '
    'STRICT',
  );
  await db.customStatement(
    'INSERT INTO upgrade_probe (id, label) SELECT id, name FROM accounts',
  );
}

Future<void> _failingStep(LedgerDatabase db, Migrator m) async {
  await _probeStep(db, m);
  throw StateError('simulated failure mid-upgrade');
}

/// The shipped version and the test-only version above it.
final int _current = LedgerMigrationPlan.current.targetVersion;
final int _next = _current + 1;

final _vNext = LedgerMigrationPlan(
  targetVersion: _next,
  steps: {...LedgerMigrationPlan.current.steps, _next: _probeStep},
);
final _nextFailing = LedgerMigrationPlan(
  targetVersion: _next,
  steps: {...LedgerMigrationPlan.current.steps, _next: _failingStep},
);

/// Commits one synthetic account the way the repository will: receipt,
/// account revision, account row and revision bump in one transaction.
Future<void> _seedAccount(LedgerDatabase db, String id, {int revision = 1}) =>
    db.transaction(() async {
      await db.customStatement(
        'INSERT INTO command_receipts (command_id, kind, payload_digest, '
        'resulting_revision, committed_at_utc) VALUES (?, ?, ?, ?, ?)',
        ['cmd_$id', 'createAccount', 'digest', revision, 1],
      );
      await db.customStatement(
        'INSERT INTO account_revisions (account_id, revision, '
        'previous_revision, command_id, name, type, currency, archived, '
        'recorded_at_utc) VALUES (?, 1, NULL, ?, ?, ?, ?, 0, 1)',
        [id, 'cmd_$id', 'Synthetic $id', 'cash', 'THB:2:1'],
      );
      await db.customStatement(
        'INSERT INTO accounts (id, name, type, currency, archived, '
        'current_revision) VALUES (?, ?, ?, ?, 0, 1)',
        [id, 'Synthetic $id', 'cash', 'THB:2:1'],
      );
      await db.customStatement(
        'UPDATE dataset_meta SET ledger_revision = ? WHERE singleton = 1',
        [revision],
      );
    });

Future<Set<String>> _names(LedgerDatabase db, String type) async {
  final rows = await db
      .customSelect(
        'SELECT name FROM sqlite_master WHERE type = ?',
        variables: [Variable.withString(type)],
      )
      .get();
  return {for (final r in rows) r.read<String>('name')};
}

Future<int> _userVersion(LedgerDatabase db) async =>
    (await db.customSelect('PRAGMA user_version').getSingle()).data.values.first
        as int;

Future<int> _count(LedgerDatabase db, String table) async =>
    (await db.customSelect('SELECT count(*) AS c FROM $table').getSingle())
        .read<int>('c');

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late TempDataset ds;

  setUp(() async => ds = await TempDataset.create());
  tearDown(() async => ds.delete());

  group('fresh creation', () {
    test(
      'creates every data-model table, triggers and the identity row',
      () async {
        final ledger = await ds.openReady();
        final db = ledger.db;
        expect(await _names(db, 'table'), containsAll(_expectedTables));
        expect(
          await _names(db, 'trigger'),
          containsAll(ledgerSchemaTriggers.keys),
        );
        expect(await _userVersion(db), _current);
        final meta = await db.select(db.datasetMeta).getSingle();
        expect(meta.datasetId, testIdentity.datasetId);
        expect(meta.generation, 1);
        expect(meta.schemaVersion, _current);
        expect(meta.ledgerRevision, 0);
        final fk = await db.customSelect('PRAGMA foreign_keys').getSingle();
        expect(fk.data.values.first, 1);
        final check = await db.customSelect('PRAGMA integrity_check').get();
        expect(check.single.data.values.first, 'ok');
        await ledger.close();
      },
    );

    test('accounts have no opening-balance column; every table is STRICT', () async {
      final ledger = await ds.openReady();
      final columns = await ledger.db
          .customSelect("SELECT name FROM pragma_table_info('accounts')")
          .get();
      final names = [for (final c in columns) c.read<String>('name')];
      expect(names.where((n) => n.contains('opening')), isEmpty);
      expect(names.where((n) => n.contains('balance')), isEmpty);
      final strict = await ledger.db
          .customSelect(
            "SELECT name, strict FROM pragma_table_list WHERE schema = 'main' "
            "AND type = 'table' AND name NOT LIKE 'sqlite_%'",
          )
          .get();
      for (final row in strict) {
        expect(row.read<int>('strict'), 1, reason: row.read<String>('name'));
      }
      await ledger.close();
    });

    test('reopen does not recreate; committed rows survive', () async {
      var ledger = await ds.openReady();
      await _seedAccount(ledger.db, 'acc_cash');
      await ledger.close();
      ledger = await ds.openReady();
      expect(await _count(ledger.db, 'accounts'), 1);
      expect(
        (await ledger.db.select(ledger.db.datasetMeta).getSingle())
            .ledgerRevision,
        1,
      );
      await ledger.close();
    });

    test('an interrupted creation rolls back and is retry-safe', () async {
      final interrupted = LedgerMigrationPlan(
        targetVersion: 1,
        afterCreate: (db) async => throw StateError('simulated stop'),
      );
      await ds.open(
        plan: interrupted,
        expectOutcome: LedgerOpenOutcome.migrationFailed,
      );
      // Nothing committed: no tables, version still 0.
      final ledger = await ds.openReady();
      expect(await _names(ledger.db, 'table'), containsAll(_expectedTables));
      expect(await _count(ledger.db, 'dataset_meta'), 1);
      await ledger.close();
    });

    test(
      'foreign schema content at version 0 is refused, not overwritten',
      () async {
        final first = await ds.openReady();
        await first.db.customStatement('PRAGMA user_version = 0');
        await first.close();
        await ds.open(expectOutcome: LedgerOpenOutcome.unknownSchema);
        // Content kept: nothing was dropped.
        final raw = await ds.open(
          plan: const LedgerMigrationPlan(targetVersion: 1),
          expectOutcome: LedgerOpenOutcome.unknownSchema,
        );
        expect(raw, isNull);
        expect(File(ds.path).lengthSync(), greaterThan(4096));
      },
    );

    test('a database of another dataset or generation does not open', () async {
      await (await ds.openReady()).close();
      await ds.open(
        identity: const LedgerDatasetIdentity(
          'ffffffffffffffffffffffffffffffff',
          1,
        ),
        expectOutcome: LedgerOpenOutcome.identityMismatch,
      );
      await ds.open(
        identity: LedgerDatasetIdentity(testIdentity.datasetId, 2),
        expectOutcome: LedgerOpenOutcome.identityMismatch,
      );
      final ledger = await ds.openReady();
      await ledger.close();
    });
  });

  group('integrity constraints', () {
    late OpenLedger ledger;
    late LedgerDatabase db;

    setUp(() async {
      ledger = await ds.openReady();
      db = ledger.db;
      await _seedAccount(db, 'acc_cash');
    });
    tearDown(() async => ledger.close());

    Future<void> expectRejected(Future<void> Function() write) async {
      final before = await db.select(db.datasetMeta).getSingle();
      await expectLater(db.transaction(write), throwsA(anything));
      final after = await db.select(db.datasetMeta).getSingle();
      expect(after.ledgerRevision, before.ledgerRevision);
    }

    test('a receipt command ID and a revision number are unique', () async {
      await expectRejected(
        () => db.customStatement(
          'INSERT INTO command_receipts VALUES (?, ?, ?, ?, ?)',
          ['cmd_acc_cash', 'createAccount', 'x', 2, 1],
        ),
      );
      await expectRejected(() async {
        await db.customStatement(
          'INSERT INTO command_receipts VALUES (?, ?, ?, ?, ?)',
          ['cmd_dup', 'createAccount', 'x', 2, 1],
        );
        await db.customStatement(
          'INSERT INTO command_receipts VALUES (?, ?, ?, ?, ?)',
          ['cmd_dup2', 'createAccount', 'x', 2, 1],
        );
      });
    });

    test(
      'a revision cannot commit without its receipt (deferred FK)',
      () async {
        await expectRejected(() async {
          await db.customStatement(
            'INSERT INTO account_revisions (account_id, revision, '
            'previous_revision, command_id, name, type, currency, archived, '
            'recorded_at_utc) VALUES (?, 2, 1, ?, ?, ?, ?, 0, 1)',
            ['acc_cash', 'cmd_missing', 'Renamed', 'cash', 'THB:2:1'],
          );
        });
      },
    );

    test('orphan movements and unknown accounts are rejected', () async {
      await expectRejected(
        () => db.customStatement(
          'INSERT INTO movements VALUES (?, ?, ?, ?, ?, ?, ?)',
          ['op_missing', 1, 0, 'acc_cash', 100, 'THB:2:1', 'income'],
        ),
      );
    });

    test('history is append-only and accounts cannot be deleted', () async {
      await expectRejected(
        () => db.customStatement(
          "UPDATE account_revisions SET name = 'x' WHERE account_id = ?",
          ['acc_cash'],
        ),
      );
      await expectRejected(
        () => db.customStatement('DELETE FROM command_receipts'),
      );
      await expectRejected(() => db.customStatement('DELETE FROM accounts'));
    });

    test('the ledger revision only advances by one, with a receipt', () async {
      await expectRejected(
        () => db.customStatement('UPDATE dataset_meta SET ledger_revision = 5'),
      );
      await expectRejected(
        () => db.customStatement('UPDATE dataset_meta SET ledger_revision = 2'),
      );
      await expectRejected(
        () => db.customStatement(
          "UPDATE dataset_meta SET dataset_id = 'ffffffffffffffffffffffffffffffff'",
        ),
      );
    });

    test('CHECK constraints mirror domain enums and invariants', () async {
      await expectRejected(
        () => db.customStatement(
          "UPDATE accounts SET type = 'other' WHERE id = 'acc_cash'",
        ),
      );
      await expectRejected(
        () => db.customStatement(
          "UPDATE accounts SET currency = 'THB' WHERE id = 'acc_cash'",
        ),
      );
      await expectRejected(
        () =>
            db.customStatement("INSERT INTO settings VALUES ('apiToken', 'x')"),
      );
      await expectRejected(
        () => db.customStatement(
          'INSERT INTO drafts VALUES (?, ?, ?, ?, ?, ?, ?, NULL, NULL, 1, 1)',
          ['d1', 'c1', 'entry', 1, 'not json', '', ''],
        ),
      );
    });

    test('the referential check is clean after valid writes', () async {
      expect(await db.customSelect('PRAGMA foreign_key_check').get(), isEmpty);
    });
  });

  group('upgrade from the current schema to a test-only next version', () {
    setUp(() async {
      final ledger = await ds.openReady();
      await _seedAccount(ledger.db, 'acc_cash');
      await _seedAccount(ledger.db, 'acc_bank', revision: 2);
      await ledger.close();
    });

    test(
      'a failing step rolls back; the current schema and rows stay intact',
      () async {
        await ds.open(
          plan: _nextFailing,
          expectOutcome: LedgerOpenOutcome.migrationFailed,
        );
        final ledger = await ds.openReady();
        expect(await _userVersion(ledger.db), _current);
        expect(
          await _names(ledger.db, 'table'),
          isNot(contains('upgrade_probe')),
        );
        expect(await _count(ledger.db, 'accounts'), 2);
        final meta = await ledger.db.select(ledger.db.datasetMeta).getSingle();
        expect(meta.schemaVersion, _current);
        expect(meta.ledgerRevision, 2);
        await ledger.close();
      },
    );

    test(
      'a later successful upgrade keeps every row and is not repeated',
      () async {
        await ds.open(
          plan: _nextFailing,
          expectOutcome: LedgerOpenOutcome.migrationFailed,
        );
        var ledger = (await ds.open(plan: _vNext))!;
        expect(await _userVersion(ledger.db), _next);
        expect(await _count(ledger.db, 'upgrade_probe'), 2);
        expect(await _count(ledger.db, 'accounts'), 2);
        expect(
          (await ledger.db.select(ledger.db.datasetMeta).getSingle())
              .schemaVersion,
          _next,
        );
        await ledger.close();
        ledger = (await ds.open(plan: _vNext))!;
        expect(await _count(ledger.db, 'upgrade_probe'), 2);
        await ledger.close();
      },
    );

    test('a missing upgrade step fails closed', () async {
      await ds.open(
        plan: LedgerMigrationPlan(
          targetVersion: _next + 1,
          steps: {...LedgerMigrationPlan.current.steps, _next: _probeStep},
        ),
        expectOutcome: LedgerOpenOutcome.migrationFailed,
      );
      final ledger = await ds.openReady();
      expect(
        await _names(ledger.db, 'table'),
        isNot(contains('upgrade_probe')),
      );
      await ledger.close();
    });

    test(
      'a newer schema is refused by an older build, never downgraded',
      () async {
        await (await ds.open(plan: _vNext))!.close();
        final before = File(ds.path).readAsBytesSync();
        await ds.open(expectOutcome: LedgerOpenOutcome.schemaTooNew);
        final ledger = (await ds.open(plan: _vNext))!;
        expect(await _count(ledger.db, 'accounts'), 2);
        expect(await _count(ledger.db, 'upgrade_probe'), 2);
        await ledger.close();
        expect(before, isNotEmpty);
      },
    );
  });

  test('a committed aggregation group accepts no new member (review)', () async {
    final ledger = await ds.openReady();
    final db = ledger.db;
    await _seedAccount(db, 'acc_a');
    await _seedAccount(db, 'acc_b', revision: 2);
    await _seedAccount(db, 'acc_c', revision: 3);
    await db.transaction(() async {
      // Same order as the repository: rows first, the receipt last.
      await db.customStatement(
        "INSERT INTO aggregation_groups VALUES ('grp', 'cmd_group', 1)",
      );
      await db.customStatement(
        "INSERT INTO aggregation_members VALUES ('grp', 'acc_a', 'total', 0)",
      );
      await db.customStatement(
        "INSERT INTO aggregation_members VALUES ('grp', 'acc_b', 'holding', 0)",
      );
      await db.customStatement(
        'INSERT INTO command_receipts VALUES (?, ?, ?, ?, ?)',
        ['cmd_group', 'configureAggregation', 'digest', 4, 1],
      );
      await db.customStatement(
        'UPDATE dataset_meta SET ledger_revision = 4 WHERE singleton = 1',
      );
    });
    await expectLater(
      db.customStatement(
        "INSERT INTO aggregation_members VALUES ('grp', 'acc_c', 'holding', 1)",
      ),
      throwsA(anything),
    );
    await ledger.close();
  });

  test('revisions reference categories and drafts reference templates by '
      'foreign key', () async {
    final ledger = await ds.openReady();
    Future<Set<String>> targets(String table) async => {
      for (final r
          in await ledger.db
              .customSelect(
                "SELECT \"table\" AS t FROM pragma_foreign_key_list('$table')",
              )
              .get())
        r.read<String>('t'),
    };
    expect(await targets('operation_revisions'), contains('categories'));
    expect(await targets('drafts'), contains('templates'));
    expect(await targets('template_occurrences'), contains('templates'));
    expect(await targets('aggregation_revisions'), contains('operations'));
    expect(await targets('fx_evidence'), contains('fx_evidence'));
    await ledger.close();
  });

  test('a replaced FX record can be replaced only once, and fx history '
      'stays append-only', () async {
    final ledger = await ds.openReady();
    final unique = await ledger.db
        .customSelect(
          "SELECT il.name AS n FROM pragma_index_list('fx_evidence') il "
          "WHERE il.\"unique\" = 1",
        )
        .get();
    final columns = <String>{};
    for (final index in unique) {
      final name = index.read<String>('n');
      for (final c
          in await ledger.db
              .customSelect("SELECT name FROM pragma_index_info('$name')")
              .get()) {
        columns.add(c.read<String>('name'));
      }
    }
    expect(columns, contains('replaces_id'));
    final triggers = await ledger.db
        .customSelect(
          "SELECT name FROM sqlite_master WHERE type = 'trigger' AND "
          "tbl_name = 'fx_evidence'",
        )
        .get();
    expect(
      triggers.map((t) => t.read<String>('name')),
      containsAll(['fx_evidence_no_update', 'fx_evidence_no_delete']),
    );
    await ledger.close();
  });
}
