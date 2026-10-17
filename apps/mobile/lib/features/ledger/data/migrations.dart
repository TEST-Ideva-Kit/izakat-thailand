/// Non-destructive schema creation and upgrades for the encrypted ledger.
///
/// * Creation and every upgrade run in one transaction that also writes
///   `PRAGMA user_version`, so an interrupted migration leaves the previous
///   schema and version (SQLite rolls the journal back on reopen).
/// * There is no destructive fallback: an unknown, newer or unmigratable
///   schema fails the open and the dataset stays unavailable with its files
///   intact. Nothing is ever dropped and recreated to "recover".
/// * Fresh creation always builds the latest schema (`createAll`); upgrade
///   steps run only on an existing database, one version at a time.
///
/// Schema version 1 is the first shipped schema. Version 2 adds the 004
/// Zakat planning tables ([planningSchemaStep]); it is additive and alters no
/// v1 table. Version 3 adds the 005 capture, attachment, history and
/// provenance tables ([captureSchemaStep]) and rebuilds two v1 tables whose
/// CHECK gains values (`operation_revisions`, `settings`), preserving their
/// rows, indexes and triggers. Each step is tested against a real database
/// of the previous version (`test/fixtures/schema_v1_fixture.dart`,
/// `test/fixtures/schema_v2_fixture.dart`). Migration tests inject
/// test-only later steps to prove failure, rollback and reopen. Any future
/// shipped upgrade must be tested against a real database created by the
/// previous release.
///
/// Upgrades run with foreign-key enforcement off, as SQLite requires for a
/// table rebuild, and `PRAGMA foreign_key_check` must be clean before the
/// upgrade transaction commits; enforcement is switched back on afterwards
/// and checked again by `beforeOpen`.
library;

import 'package:drift/drift.dart';

import 'ledger_database.dart';

/// Sanitized result of opening the ledger schema. No variant carries SQL.
enum LedgerOpenOutcome {
  ready,

  /// The file was written by a newer schema version than this build knows.
  schemaTooNew,

  /// An upgrade step failed or is missing; the old schema was kept.
  migrationFailed,

  /// Version 0 but the file already holds schema objects: not ours.
  unknownSchema,

  /// The database belongs to another dataset ID or generation.
  identityMismatch,

  /// Foreign-key enforcement, schema version or referential checks failed.
  integrityFailure,

  /// The storage could not be read or written.
  ioFailure,
}

/// Raised inside migration callbacks; carries only a sanitized outcome.
final class LedgerSchemaException implements Exception {
  const LedgerSchemaException(this.outcome);

  final LedgerOpenOutcome outcome;

  @override
  String toString() => 'LedgerSchemaException(${outcome.name})';
}

/// One upgrade from `version - 1` to `version`, run inside the migration
/// transaction.
typedef LedgerSchemaStep = Future<void> Function(
  LedgerDatabase db,
  Migrator migrator,
);

/// Target schema version plus the upgrade steps that reach it.
final class LedgerMigrationPlan {
  const LedgerMigrationPlan({
    required this.targetVersion,
    this.steps = const {},
    this.afterCreate,
  });

  /// The shipped plan: schema v3 (v1, the 004 planning step and the 005
  /// capture step).
  static const LedgerMigrationPlan current = LedgerMigrationPlan(
    targetVersion: captureSchemaVersion,
    steps: {
      planningSchemaVersion: planningSchemaStep,
      captureSchemaVersion: captureSchemaStep,
    },
  );

  final int targetVersion;

  /// Keyed by the version each step produces.
  final Map<int, LedgerSchemaStep> steps;

  /// Test-only hook run inside the creation transaction (to interrupt it).
  final Future<void> Function(LedgerDatabase db)? afterCreate;
}

/// Append-only ledger history: these tables accept inserts only.
const List<String> _appendOnlyTables = [
  'account_revisions',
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
  'command_receipts',
  'receipt_operations',
];

/// Child rows of one operation revision.
const List<String> _revisionChildTables = [
  'movements',
  'transfer_details',
  'observations',
  'observation_coverage',
  'ownership_evidence',
];

/// Schema-v1 triggers. They make history append-only (no update or delete,
/// and no new child rows once a revision's command has its receipt), forbid
/// deleting an account or operation, keep `current_revision` pointers on the
/// latest revision (and account rows equal to it), and tie every ledger
/// revision bump to exactly one receipt.
/// Messages are fixed, non-financial codes.
final Map<String, String> ledgerSchemaTriggers = {
  for (final table in _appendOnlyTables) ...{
    '${table}_no_update':
        'CREATE TRIGGER ${table}_no_update BEFORE UPDATE ON $table '
        "BEGIN SELECT RAISE(ABORT, 'ledger_append_only'); END",
    '${table}_no_delete':
        'CREATE TRIGGER ${table}_no_delete BEFORE DELETE ON $table '
        "BEGIN SELECT RAISE(ABORT, 'ledger_append_only'); END",
  },
  for (final table in ['accounts', 'operations', 'dataset_meta'])
    '${table}_no_delete':
        'CREATE TRIGGER ${table}_no_delete BEFORE DELETE ON $table '
        "BEGIN SELECT RAISE(ABORT, 'ledger_no_delete'); END",
  for (final event in ['INSERT', 'UPDATE'])
    'operations_pointer_${event.toLowerCase()}':
        'CREATE TRIGGER operations_pointer_${event.toLowerCase()} '
        'BEFORE $event ON operations WHEN NOT EXISTS (SELECT 1 FROM '
        'operation_revisions r WHERE r.operation_id = NEW.id AND '
        'r.revision = NEW.current_revision) OR EXISTS (SELECT 1 FROM '
        'operation_revisions r WHERE r.operation_id = NEW.id AND '
        'r.revision > NEW.current_revision) '
        "BEGIN SELECT RAISE(ABORT, 'ledger_pointer'); END",
  // The account row must equal its current revision row field by field,
  // so its state cannot change without a new account revision.
  for (final event in ['INSERT', 'UPDATE'])
    'accounts_pointer_${event.toLowerCase()}':
        'CREATE TRIGGER accounts_pointer_${event.toLowerCase()} '
        'BEFORE $event ON accounts WHEN NOT EXISTS (SELECT 1 FROM '
        'account_revisions r WHERE r.account_id = NEW.id AND '
        'r.revision = NEW.current_revision AND r.name = NEW.name AND '
        'r.type = NEW.type AND r.currency = NEW.currency AND '
        'r.archived = NEW.archived AND '
        'r.investment_subtype IS NEW.investment_subtype AND '
        'r.ticker_label IS NEW.ticker_label) OR EXISTS (SELECT 1 FROM '
        'account_revisions r WHERE r.account_id = NEW.id AND '
        'r.revision > NEW.current_revision) '
        "BEGIN SELECT RAISE(ABORT, 'ledger_pointer'); END",
  // A committed revision (its command has a receipt) accepts no new child
  // rows. Inside the writing transaction the receipt is inserted last.
  for (final table in _revisionChildTables)
    '${table}_sealed':
        'CREATE TRIGGER ${table}_sealed BEFORE INSERT ON $table '
        'WHEN EXISTS (SELECT 1 FROM operation_revisions r JOIN '
        'command_receipts c ON c.command_id = r.command_id WHERE '
        'r.operation_id = NEW.operation_id AND r.revision = NEW.revision) '
        "BEGIN SELECT RAISE(ABORT, 'ledger_append_only'); END",
  'aggregation_members_sealed':
      'CREATE TRIGGER aggregation_members_sealed BEFORE INSERT ON '
      'aggregation_members WHEN EXISTS (SELECT 1 FROM aggregation_groups g '
      'JOIN command_receipts c ON c.command_id = g.command_id WHERE '
      'g.id = NEW.group_id) '
      "BEGIN SELECT RAISE(ABORT, 'ledger_append_only'); END",
  'command_receipts_next_revision':
      'CREATE TRIGGER command_receipts_next_revision BEFORE INSERT ON '
      'command_receipts WHEN NEW.resulting_revision <> (SELECT '
      'ledger_revision FROM dataset_meta WHERE singleton = 1) + 1 '
      "BEGIN SELECT RAISE(ABORT, 'ledger_revision'); END",
  'dataset_meta_revision':
      'CREATE TRIGGER dataset_meta_revision BEFORE UPDATE OF ledger_revision '
      'ON dataset_meta WHEN NEW.ledger_revision <> OLD.ledger_revision + 1 '
      'OR NOT EXISTS (SELECT 1 FROM command_receipts WHERE '
      'resulting_revision = NEW.ledger_revision) '
      "BEGIN SELECT RAISE(ABORT, 'ledger_revision'); END",
  'dataset_meta_identity':
      'CREATE TRIGGER dataset_meta_identity BEFORE UPDATE OF dataset_id, '
      'generation ON dataset_meta '
      "BEGIN SELECT RAISE(ABORT, 'ledger_identity'); END",
};

/// The schema version that adds the 004 Zakat planning tables.
const int planningSchemaVersion = 2;

/// Planning history: these tables accept inserts only.
const List<String> _planningAppendOnlyTables = [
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

/// Child rows of one saved estimate.
const List<String> _snapshotChildTables = [
  'assessment_contributions',
  'assessment_benchmarks_used',
  'assessment_receipts',
];

/// Schema-v2 (planning) triggers. They make planning history append-only,
/// forbid deleting `planning_meta` or a payment, keep the payment pointer on
/// its latest revision, seal a committed snapshot's child rows and tie
/// every planning revision bump to exactly one planning receipt. Messages
/// are fixed, non-financial codes.
final Map<String, String> planningSchemaTriggers = {
  for (final table in _planningAppendOnlyTables) ...{
    '${table}_no_update':
        'CREATE TRIGGER ${table}_no_update BEFORE UPDATE ON $table '
        "BEGIN SELECT RAISE(ABORT, 'planning_append_only'); END",
    '${table}_no_delete':
        'CREATE TRIGGER ${table}_no_delete BEFORE DELETE ON $table '
        "BEGIN SELECT RAISE(ABORT, 'planning_append_only'); END",
  },
  for (final table in ['planning_meta', 'zakat_payments'])
    '${table}_no_delete':
        'CREATE TRIGGER ${table}_no_delete BEFORE DELETE ON $table '
        "BEGIN SELECT RAISE(ABORT, 'planning_no_delete'); END",
  for (final event in ['INSERT', 'UPDATE'])
    'zakat_payments_pointer_${event.toLowerCase()}':
        'CREATE TRIGGER zakat_payments_pointer_${event.toLowerCase()} '
        'BEFORE $event ON zakat_payments WHEN NOT EXISTS (SELECT 1 FROM '
        'zakat_payment_revisions r WHERE r.payment_id = NEW.id AND '
        'r.revision = NEW.current_revision) OR EXISTS (SELECT 1 FROM '
        'zakat_payment_revisions r WHERE r.payment_id = NEW.id AND '
        'r.revision > NEW.current_revision) '
        "BEGIN SELECT RAISE(ABORT, 'planning_pointer'); END",
  // A committed snapshot (its command has a receipt) accepts no new child
  // rows. Inside the writing transaction the receipt is inserted last.
  for (final table in _snapshotChildTables)
    '${table}_sealed':
        'CREATE TRIGGER ${table}_sealed BEFORE INSERT ON $table '
        'WHEN EXISTS (SELECT 1 FROM assessment_snapshots s JOIN '
        'planning_command_receipts c ON c.command_id = s.command_id WHERE '
        's.id = NEW.snapshot_id) '
        "BEGIN SELECT RAISE(ABORT, 'planning_append_only'); END",
  'planning_command_receipts_next_revision':
      'CREATE TRIGGER planning_command_receipts_next_revision BEFORE INSERT '
      'ON planning_command_receipts WHEN NEW.resulting_planning_revision <> '
      '(SELECT planning_revision FROM planning_meta WHERE singleton = 1) + 1 '
      "BEGIN SELECT RAISE(ABORT, 'planning_revision'); END",
  'planning_meta_revision':
      'CREATE TRIGGER planning_meta_revision BEFORE UPDATE OF '
      'planning_revision ON planning_meta WHEN NEW.planning_revision <> '
      'OLD.planning_revision + 1 OR NOT EXISTS (SELECT 1 FROM '
      'planning_command_receipts WHERE resulting_planning_revision = '
      'NEW.planning_revision) '
      "BEGIN SELECT RAISE(ABORT, 'planning_revision'); END",
  'planning_meta_identity':
      'CREATE TRIGGER planning_meta_identity BEFORE UPDATE OF singleton, '
      'created_at_utc ON planning_meta '
      "BEGIN SELECT RAISE(ABORT, 'planning_identity'); END",
};

/// The schema version that adds the 005 capture and recovery tables.
const int captureSchemaVersion = 3;

/// Schema-v3 tables that accept inserts only: audit links and outcome
/// history.
const List<String> _captureAppendOnlyTables = [
  'capture_links',
  'backup_history',
  'export_history',
  'restore_provenance',
];

/// Schema-v3 (capture) triggers. They make capture links and the backup,
/// export and restore history append-only, advance a capture item's
/// `row_version` by exactly one per update, keep a posted item final, refuse
/// deleting a `confirming` item (launch recovery settles it first) or a
/// posted item whose operation is still active, and let a probable-
/// duplicate decision be made only once. Messages are fixed, non-financial
/// codes.
final Map<String, String> captureSchemaTriggers = {
  for (final table in _captureAppendOnlyTables) ...{
    '${table}_no_update':
        'CREATE TRIGGER ${table}_no_update BEFORE UPDATE ON $table '
        "BEGIN SELECT RAISE(ABORT, 'capture_append_only'); END",
    '${table}_no_delete':
        'CREATE TRIGGER ${table}_no_delete BEFORE DELETE ON $table '
        "BEGIN SELECT RAISE(ABORT, 'capture_append_only'); END",
  },
  'capture_items_row_version':
      'CREATE TRIGGER capture_items_row_version BEFORE UPDATE ON '
      'capture_items WHEN NEW.row_version <> OLD.row_version + 1 OR '
      'NEW.id <> OLD.id OR NEW.created_at_utc <> OLD.created_at_utc '
      "BEGIN SELECT RAISE(ABORT, 'capture_row_version'); END",
  'capture_items_posted_final':
      'CREATE TRIGGER capture_items_posted_final BEFORE UPDATE ON '
      "capture_items WHEN OLD.state = 'posted' "
      "BEGIN SELECT RAISE(ABORT, 'capture_posted'); END",
  'capture_items_delete_guard':
      'CREATE TRIGGER capture_items_delete_guard BEFORE DELETE ON '
      "capture_items WHEN OLD.state = 'confirming' OR (OLD.state = 'posted' "
      'AND EXISTS (SELECT 1 FROM operations o JOIN operation_revisions r ON '
      'r.operation_id = o.id AND r.revision = o.current_revision WHERE '
      "o.id = OLD.posted_operation_id AND r.state <> 'voided')) "
      "BEGIN SELECT RAISE(ABORT, 'capture_posted'); END",
  'capture_duplicate_flags_resolved_once':
      'CREATE TRIGGER capture_duplicate_flags_resolved_once BEFORE UPDATE ON '
      "capture_duplicate_flags WHEN OLD.resolved <> 'open' "
      "BEGIN SELECT RAISE(ABORT, 'capture_flag_resolved'); END",
};

/// The triggers a database of schema [version] must have.
Map<String, String> schemaTriggersFor(int version) => {
  ...ledgerSchemaTriggers,
  if (version >= planningSchemaVersion) ...planningSchemaTriggers,
  if (version >= captureSchemaVersion) ...captureSchemaTriggers,
};

/// Schema v2 (004 Zakat planning): creates the planning tables and their
/// triggers and inserts `planning_meta` at revision 0. Additive: no v1
/// table, trigger or row is touched. Runs inside the upgrade transaction.
Future<void> planningSchemaStep(LedgerDatabase db, Migrator m) async {
  for (final table in db.planningTables) {
    await m.createTable(table);
  }
  for (final statement in planningSchemaTriggers.values) {
    await db.customStatement(statement);
  }
  await _insertPlanningMeta(db, db.nowUtcMicros());
}

/// Schema v3 (005 capture and recovery). First rebuilds the two v1 tables
/// whose CHECK gains values: `operation_revisions` (`entry_source` gains
/// `slip`) and `settings` (two keys), by SQLite's documented rebuild (new
/// table, copy every row, drop, rename) through Drift's `alterTable`, which
/// re-creates the rebuilt table's own indexes and triggers from their stored
/// SQL. Triggers of other tables that read `operation_revisions` (002 and
/// 004) are not touched. Then creates the capture tables and their
/// triggers. Runs inside the upgrade transaction with foreign-key
/// enforcement off; the referential check runs before commit.
Future<void> captureSchemaStep(LedgerDatabase db, Migrator m) async {
  await m.alterTable(TableMigration(db.operationRevisions));
  await m.alterTable(TableMigration(db.settings));
  for (final table in db.captureTables) {
    await m.createTable(table);
  }
  for (final statement in captureSchemaTriggers.values) {
    await db.customStatement(statement);
  }
}

Future<void> _insertPlanningMeta(LedgerDatabase db, int createdAtUtc) => db
    .into(db.planningMeta)
    .insert(
      PlanningMetaCompanion.insert(
        singleton: const Value(1),
        planningRevision: 0,
        createdAtUtc: createdAtUtc,
      ),
    );

/// The strategy used by [LedgerDatabase].
MigrationStrategy ledgerMigrationStrategy(
  LedgerDatabase db, {
  required LedgerMigrationPlan plan,
  required LedgerDatasetIdentity identity,
  required int Function() createdAtUtc,
}) {
  final target = plan.targetVersion;
  return MigrationStrategy(
    onCreate: (m) => _guard(db, () async {
      await db.customStatement('PRAGMA foreign_keys = ON');
      // Version 0 means no schema was ever committed. Content that exists
      // anyway is not a ledger this code created: refuse, never overwrite.
      final objects = await db
          .customSelect(
            'SELECT count(*) AS c FROM sqlite_master '
            "WHERE name NOT LIKE 'sqlite_%'",
          )
          .getSingle();
      if (objects.read<int>('c') != 0) {
        throw const LedgerSchemaException(LedgerOpenOutcome.unknownSchema);
      }
      await db.transaction(() async {
        // The latest schema. A test-only plan below v3 omits the newer
        // tables; the v3 rebuilt tables keep their v3 CHECKs (exact older
        // schemas come from the test fixtures).
        final planning = db.planningTables.toSet();
        final capture = db.captureTables.toSet();
        for (final entity in db.allSchemaEntities) {
          if (target < planningSchemaVersion && planning.contains(entity)) {
            continue;
          }
          if (target < captureSchemaVersion && capture.contains(entity)) {
            continue;
          }
          await m.create(entity);
        }
        for (final statement in schemaTriggersFor(target).values) {
          await db.customStatement(statement);
        }
        await db
            .into(db.datasetMeta)
            .insert(
              DatasetMetaCompanion.insert(
                singleton: const Value(1),
                datasetId: identity.datasetId,
                generation: identity.generation,
                schemaVersion: target,
                ledgerRevision: 0,
                createdAtUtc: createdAtUtc(),
              ),
            );
        if (target >= planningSchemaVersion) {
          await _insertPlanningMeta(db, createdAtUtc());
        }
        await plan.afterCreate?.call(db);
        await db.customStatement('PRAGMA user_version = $target');
      });
    }, LedgerOpenOutcome.migrationFailed),
    onUpgrade: (m, from, to) => _guard(db, () async {
      if (from > to) {
        throw const LedgerSchemaException(LedgerOpenOutcome.schemaTooNew);
      }
      // A table rebuild needs enforcement off for the whole transaction
      // (the pragma is a no-op inside one); the referential check replaces
      // it before commit.
      await db.customStatement('PRAGMA foreign_keys = OFF');
      try {
        if (await _pragmaInt(db, 'foreign_keys') != 0) {
          throw const LedgerSchemaException(LedgerOpenOutcome.migrationFailed);
        }
        await db.transaction(() async {
          for (var version = from + 1; version <= to; version++) {
            final step = plan.steps[version];
            if (step == null) {
              throw const LedgerSchemaException(
                LedgerOpenOutcome.migrationFailed,
              );
            }
            await step(db, m);
          }
          final orphans = await db
              .customSelect('PRAGMA foreign_key_check')
              .get();
          if (orphans.isNotEmpty) {
            throw const LedgerSchemaException(
              LedgerOpenOutcome.integrityFailure,
            );
          }
          await db.customStatement(
            'UPDATE dataset_meta SET schema_version = ? WHERE singleton = 1',
            [to],
          );
          await db.customStatement('PRAGMA user_version = $to');
        });
      } finally {
        await db.customStatement('PRAGMA foreign_keys = ON');
      }
    }, LedgerOpenOutcome.migrationFailed),
    beforeOpen: (details) => _guard(db, () async {
      await db.customStatement('PRAGMA foreign_keys = ON');
      if (await _pragmaInt(db, 'foreign_keys') != 1) {
        throw const LedgerSchemaException(LedgerOpenOutcome.integrityFailure);
      }
      if (await _pragmaInt(db, 'user_version') != target) {
        throw const LedgerSchemaException(LedgerOpenOutcome.integrityFailure);
      }
      final meta = await db.select(db.datasetMeta).get();
      if (meta.length != 1 || meta.single.schemaVersion != target) {
        throw const LedgerSchemaException(LedgerOpenOutcome.integrityFailure);
      }
      if (meta.single.datasetId != identity.datasetId ||
          meta.single.generation != identity.generation) {
        throw const LedgerSchemaException(LedgerOpenOutcome.identityMismatch);
      }
      final triggers = await db
          .customSelect("SELECT name FROM sqlite_master WHERE type = 'trigger'")
          .get();
      final names = {for (final t in triggers) t.read<String>('name')};
      if (!names.containsAll(schemaTriggersFor(target).keys)) {
        throw const LedgerSchemaException(LedgerOpenOutcome.integrityFailure);
      }
      if (target >= planningSchemaVersion &&
          (await db.select(db.planningMeta).get()).length != 1) {
        throw const LedgerSchemaException(LedgerOpenOutcome.integrityFailure);
      }
      final orphans = await db.customSelect('PRAGMA foreign_key_check').get();
      if (orphans.isNotEmpty) {
        throw const LedgerSchemaException(LedgerOpenOutcome.integrityFailure);
      }
    }, LedgerOpenOutcome.integrityFailure),
  );
}

/// Records the sanitized outcome on [db] before rethrowing, because errors
/// crossing the background-isolate protocol may lose their type.
Future<void> _guard(
  LedgerDatabase db,
  Future<void> Function() body,
  LedgerOpenOutcome fallback,
) async {
  try {
    await body();
  } on LedgerSchemaException catch (e) {
    db.schemaFailure ??= e.outcome;
    rethrow;
  } on Object {
    db.schemaFailure ??= fallback;
    throw LedgerSchemaException(fallback);
  }
}

Future<int?> _pragmaInt(LedgerDatabase db, String name) async {
  final row = await db.customSelect('PRAGMA $name').getSingleOrNull();
  final value = row?.data.values.firstOrNull;
  return value is int ? value : null;
}
