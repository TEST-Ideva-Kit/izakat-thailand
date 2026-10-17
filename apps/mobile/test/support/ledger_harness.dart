// Real encrypted-database harness for the Phase 3 repository suites. Each
// test gets its own temporary directory and SQLite3MultipleCiphers file,
// opened through the production opener (cipher guard, key, integrity).
// Synthetic data only.
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/money/money.dart';
import 'package:mobile/core/time/effective_date.dart';
import 'package:mobile/features/ledger/data/encrypted_connection.dart';
import 'package:mobile/features/ledger/data/ledger_database.dart';
import 'package:mobile/features/ledger/data/ledger_repository.dart';
import 'package:mobile/features/ledger/data/migrations.dart';
import 'package:mobile/features/ledger/domain/accounts.dart';
import 'package:mobile/features/ledger/domain/entries.dart';
import 'package:mobile/features/ledger/domain/ledger_command.dart';
import 'package:mobile/features/ledger/domain/ledger_models.dart';
import 'package:mobile/features/ledger/domain/observations.dart';
import 'package:mobile/features/ledger/domain/replay.dart';
import 'package:mobile/features/ledger/domain/revisions.dart';
import 'package:mobile/features/ledger/domain/sales.dart';
import 'package:mobile/features/ledger/domain/transfers.dart';
import 'package:path/path.dart' as p;

const LedgerDatasetIdentity testIdentity = LedgerDatasetIdentity(
  'a1b2c3d4e5f60718293a4b5c6d7e8f90',
  1,
);

Uint8List testKey([int seed = 3]) =>
    Uint8List.fromList(List<int>.generate(32, (i) => (i * 11 + seed) & 0xff));

/// Fixed audit clock: 2026-04-01T09:00Z.
DateTime fixedClock() => DateTime.utc(2026, 4, 1, 9);

/// One open encrypted ledger database.
final class OpenLedger {
  OpenLedger(this.handle, this.db);

  final EncryptedLedgerConnection handle;
  final LedgerDatabase db;

  Future<void> close() async {
    await db.close();
    await handle.close();
  }
}

/// A temporary dataset directory with one database path.
final class TempDataset {
  TempDataset._(this.dir);

  static Future<TempDataset> create([String prefix = 'izakat_p3_']) async =>
      TempDataset._(await Directory.systemTemp.createTemp(prefix));

  final Directory dir;

  String get path => p.join(dir.path, 'ledger.db');

  /// Opens through the production opener and runs migrations. Fails the
  /// test when the open does not reach [expect].
  Future<OpenLedger?> open({
    Uint8List? key,
    LedgerDatasetIdentity identity = testIdentity,
    LedgerMigrationPlan plan = LedgerMigrationPlan.current,
    LedgerOpenOutcome expectOutcome = LedgerOpenOutcome.ready,
    bool create = false,
  }) async {
    final result = await const NativeEncryptedDatabaseOpener().open(
      path,
      Uint8List.fromList(key ?? testKey()),
      create || !File(path).existsSync()
          ? EncryptedOpenMode.createNew
          : EncryptedOpenMode.openExisting,
    );
    expect(result, isA<EncryptedOpenSuccess>(), reason: '$result');
    final handle = (result as EncryptedOpenSuccess).connection;
    final db = LedgerDatabase(
      handle.connection,
      identity: identity,
      clock: fixedClock,
      plan: plan,
    );
    final outcome = await db.verifyOpen();
    expect(outcome, expectOutcome);
    if (outcome != LedgerOpenOutcome.ready) {
      await db.close();
      await handle.close();
      return null;
    }
    return OpenLedger(handle, db);
  }

  Future<OpenLedger> openReady({
    Uint8List? key,
    LedgerDatasetIdentity identity = testIdentity,
  }) async => (await open(key: key, identity: identity))!;

  Future<void> delete() async {
    if (await dir.exists()) await dir.delete(recursive: true);
  }
}

// ---------------------------------------------------------------------------
// Repository fixtures (T017/T018). Planners here call the domain directly;
// the service suite uses `planLedgerCommand` from the application layer.

/// Registers accounts in one command (test-only payload).
final class TestAccountsPayload extends CommandPayload {
  TestAccountsPayload(this.accounts);

  final List<Account> accounts;

  @override
  OperationKind get kind => OperationKind.createAccount;

  @override
  List<Object?> get canonicalFields => [
    for (final a in accounts) [a.id.value, a.name, a.type, a.currency],
  ];
}

/// Plans [command] with the pure domain planners plus `admit`.
LedgerPlanner domainPlanner(LedgerCommand command) => (snapshot) {
  final payload = command.payload;
  if (payload is TestAccountsPayload) {
    return WriteChanges(
      LedgerChanges(
        accounts: [for (final a in payload.accounts) AccountChange(a)],
      ),
    );
  }
  final ctx = snapshot.context;
  final CommandPlan raw = switch (payload) {
    EntryPayload() => planEntry(command, ctx),
    TransferPayload() => planTransfer(command, ctx),
    TransferReversalPayload() => planTransferReversal(command, ctx),
    ResolveTransferPayload() => planResolveTransfer(command, ctx),
    ObservationPayload() => planObservation(command, ctx),
    OpeningPayload() => planOpening(command, ctx),
    SalePayload() => planSale(command, ctx),
    ReviseOperationPayload() ||
    VoidOperationPayload() => planRevision(command, ctx),
    _ => throw ArgumentError('unsupported test payload'),
  };
  return switch (admit(raw, ctx)) {
    PlannedRevisions(:final revisions) => WriteChanges(
      LedgerChanges(revisions: revisions),
    ),
    PlanRejected(:final result) => WriteRejected(result),
  };
};

final CalendarDate testToday = CalendarDate(2026, 4, 1);

extension RepositoryTestSubmit on LedgerRepository {
  Future<CommandResult> run(LedgerCommand command, {String? clearDraftId}) =>
      submit(
        command,
        planner: domainPlanner(command),
        today: testToday,
        recordedAtUtc: fixedClock(),
        clearDraftId: clearDraftId,
      );

  Future<LedgerSnapshot> snapshotNow() =>
      readSnapshot(today: testToday, recordedAtUtc: fixedClock());

  /// Submits at the current revision and expects a commit.
  Future<CommandReceipt> commit(String id, CommandPayload payload) async {
    final result = await run(
      LedgerCommand(
        id: CommandId(id),
        expectedRevision: await currentRevision(),
        payload: payload,
      ),
    );
    expect(result, isA<Committed>(), reason: _describe(result));
    return (result as Committed).receipt;
  }
}

String _describe(CommandResult result) => switch (result) {
  NeedsReview(:final issues) => 'NeedsReview($issues)',
  ValidationFailed(:final errors) => 'ValidationFailed($errors)',
  Conflict(:final reason) => 'Conflict(${reason.name})',
  _ => '$result',
};

String describeResult(CommandResult result) => _describe(result);

/// Ledger tables compared by crash/rollback tests (projections excluded:
/// they are derived and rebuildable).
const List<String> ledgerTables = [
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
  'command_receipts',
  'receipt_operations',
  'drafts',
  'categories',
  'templates',
  'template_occurrences',
];

/// Every row of every ledger table, as sorted text.
Future<Map<String, List<String>>> dumpTables(LedgerDatabase db) async {
  final result = <String, List<String>>{};
  for (final table in ledgerTables) {
    final rows = await db.customSelect('SELECT * FROM $table').get();
    result[table] = [for (final r in rows) r.data.toString()]..sort();
  }
  return result;
}

/// Owned balance of [id] on [date] from a replay of the snapshot.
AccountBalance balanceOf(LedgerSnapshot s, String id, CalendarDate date) =>
    LedgerReplay.of(s.context).balanceAt(AccountId(id), date);

Money knownBalance(LedgerSnapshot s, String id, CalendarDate date) {
  final b = balanceOf(s, id, date);
  expect(b, isA<KnownBalance>(), reason: '$id on $date');
  return (b as KnownBalance).amount;
}
