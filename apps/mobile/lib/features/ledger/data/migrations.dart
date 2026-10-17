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
/// Schema version 1 is the first shipped schema, so production has no
/// upgrade steps yet. Migration tests inject a test-only version-2 step to
/// prove failure, rollback and reopen. Any future shipped upgrade must be
/// tested against a real database created by the previous release.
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

  /// The shipped plan: the first schema, no upgrades.
  static const LedgerMigrationPlan current = LedgerMigrationPlan(
    targetVersion: 1,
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
        await m.createAll();
        for (final statement in ledgerSchemaTriggers.values) {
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
        await plan.afterCreate?.call(db);
        await db.customStatement('PRAGMA user_version = $target');
      });
    }, LedgerOpenOutcome.migrationFailed),
    onUpgrade: (m, from, to) => _guard(db, () async {
      if (from > to) {
        throw const LedgerSchemaException(LedgerOpenOutcome.schemaTooNew);
      }
      await db.customStatement('PRAGMA foreign_keys = ON');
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
        await db.customStatement(
          'UPDATE dataset_meta SET schema_version = ? WHERE singleton = 1',
          [to],
        );
        await db.customStatement('PRAGMA user_version = $to');
      });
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
      if (!names.containsAll(ledgerSchemaTriggers.keys)) {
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
