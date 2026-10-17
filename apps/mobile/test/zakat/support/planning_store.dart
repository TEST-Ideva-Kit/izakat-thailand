// Real encrypted-database harness for the 004 Phase 3 suites: a ledger
// session over a temporary SQLite3MultipleCiphers file, the 002
// `LedgerService` for ledger seeding, and the planning repository on the
// same DB owner. The FX-03 history (opening 200,000.00 on 2025-01-05,
// income 200,000.00 on 2025-02-01, full selection) is seeded only through
// 002 commands; benchmark prices only through planning commands. Synthetic
// data only; the policy is UNAPPROVED and every amount is provisional.
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/time/effective_date.dart';
import 'package:mobile/features/ledger/application/ledger_service.dart';
import 'package:mobile/features/ledger/data/ledger_database.dart';
import 'package:mobile/features/ledger/data/ledger_repository.dart';
import 'package:mobile/features/ledger/domain/entries.dart';
import 'package:mobile/features/ledger/domain/observations.dart';
import 'package:mobile/features/ledger/domain/ledger_command.dart';
import 'package:mobile/features/ledger/domain/ledger_models.dart';
import 'package:mobile/features/ledger/domain/selections.dart';
import 'package:mobile/features/zakat/application/anniversary_review.dart';
import 'package:mobile/features/zakat/application/benchmark_records.dart';
import 'package:mobile/features/zakat/application/planning_commands.dart';
import 'package:mobile/features/zakat/application/snapshots.dart';
import 'package:mobile/features/zakat/data/planning_repository.dart';

import '../../support/ledger_harness.dart';
import '../../support/service_harness.dart';
import 'planning_ledger.dart';

export 'planning_ledger.dart' show d, dateOnlyOn, satang, thb;

/// The FX-03 anniversary.
final CalendarDate fx03Anniversary = d('2026-01-21');

/// Planning tables compared by the rollback and immutability suites.
const List<String> planningTables = [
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

/// Snapshot tables (FX-09 byte-identity).
const List<String> snapshotTables = [
  'assessment_snapshots',
  'assessment_contributions',
  'assessment_benchmarks_used',
  'assessment_receipts',
];

/// Every row of [tables], as sorted text (blobs as their bytes).
Future<Map<String, List<String>>> dumpRows(
  LedgerDatabase db,
  List<String> tables,
) async {
  final result = <String, List<String>>{};
  for (final table in tables) {
    final rows = await db.customSelect('SELECT * FROM $table').get();
    result[table] = [for (final r in rows) r.data.toString()]..sort();
  }
  return result;
}

/// Ledger plus planning tables.
Future<Map<String, List<String>>> dumpAll(LedgerDatabase db) async => {
  ...await dumpTables(db),
  ...await dumpRows(db, planningTables),
};

String describePlanning(PlanningCommandResult r) => switch (r) {
  PlanningValidationFailed(:final errors) => 'ValidationFailed($errors)',
  PlanningConflict(:final reason) => 'Conflict(${reason.name})',
  PlanningNeedsReview(:final issues) => 'NeedsReview($issues)',
  PlanningLedgerRejected(:final ledgerResult) =>
    'LedgerRejected(${describeResult(ledgerResult)})',
  _ => '$r',
};

/// One open dataset with a ledger service and a planning repository.
final class PlanningHarness {
  PlanningHarness._(this.ds, this.store);

  /// Planning commands over a dataset another harness owns and keeps open
  /// (the 005 recovery suites): [ledger] seeds the ledger and [repository]
  /// is the open session's DB owner. [db], [ledgerRepository], [reopen],
  /// [close] and [dispose] belong to the owning harness and are not used.
  PlanningHarness.attached(this.ledger, LedgerRepository repository)
    : ds = null,
      store = null {
    planning = PlanningRepository(
      repository,
      faultInjector: (p, id) => planningFaults?.call(p, id),
    );
  }

  static Future<PlanningHarness> open([String prefix = 'izakat_p004_']) async {
    final h = PlanningHarness._(await TempDataset.create(prefix), null);
    await h.reopen();
    return h;
  }

  final TempDataset? ds;
  TestStore? store;
  late LedgerService ledger;
  late PlanningRepository planning;
  FaultInjector? ledgerFaults;
  PlanningFaultInjector? planningFaults;

  LedgerDatabase get db => store!.ledger.db;

  LedgerRepository get ledgerRepository => store!.session!.repository;

  Future<void> reopen() async {
    final s = TestStore(ds!)..faults = (p, id) => ledgerFaults?.call(p, id);
    await s.open();
    store = s;
    ledger = LedgerService(store: s, clock: FixedClock(), ids: CounterIds());
    planning = PlanningRepository(
      s.session!.repository,
      faultInjector: (p, id) => planningFaults?.call(p, id),
    );
  }

  Future<void> close() async {
    await store?.close();
    store = null;
  }

  Future<void> dispose() async {
    await close();
    await ds!.delete();
  }

  Future<LedgerRevision> ledgerRevision() => ledger.currentRevision();

  Future<int> planningRevision() => planning.currentRevision();

  Future<CommandReceipt> ledgerOk(String id, CommandPayload payload) async {
    final result = await ledger.submit(
      LedgerCommand(
        id: CommandId(id),
        expectedRevision: await ledgerRevision(),
        payload: payload,
      ),
    );
    expect(result, isA<Committed>(), reason: describeResult(result));
    return (result as Committed).receipt;
  }

  PlanningCommand command(
    String id,
    PlanningPayload payload,
    int expected, {
    LedgerRevision? ledgerRevision,
  }) => PlanningCommand(
    id: CommandId(id),
    expectedPlanningRevision: expected,
    expectedLedgerRevision: ledgerRevision,
    payload: payload,
  );

  Future<PlanningCommandResult> run(PlanningCommand command) => planning.submit(
    command,
    planner: (state, ledger) => planPlanningCommand(command, state, ledger),
    today: testToday,
    recordedAtUtc: fixedClock(),
  );

  Future<PlanningCommandResult> runCombined(
    PlanningCommand command,
    LedgerCommand expense,
  ) => planning.submitWithExpense(
    command,
    expense,
    planner: (state, ledger) => planPlanningCommand(command, state, ledger),
    ledgerPlanner: (s) => planLedgerCommand(expense, s),
    today: testToday,
    recordedAtUtc: fixedClock(),
  );

  /// Submits at the current planning revision and expects a commit.
  Future<PlanningReceipt> ok(
    String id,
    PlanningPayload payload, {
    LedgerRevision? ledgerRevision,
  }) async {
    final result = await run(
      command(
        id,
        payload,
        await planningRevision(),
        ledgerRevision: ledgerRevision,
      ),
    );
    expect(result, isA<PlanningCommitted>(), reason: describePlanning(result));
    return (result as PlanningCommitted).receipt;
  }

  /// The FX-03 ledger through 002 commands (ledger revision 4).
  Future<void> seedFx03Ledger() async {
    await ledgerOk(
      'acc_bank',
      const CreateAccountPayload(
        accountId: AccountId('bank'),
        name: 'Synthetic bank',
        typeCode: 'bank',
        currencyCode: 'THB',
      ),
    );
    await ledgerOk(
      'open_bank',
      OpeningPayload(
        accountId: const AccountId('bank'),
        amount: satang(20000000),
        effectiveDate: dateOnlyOn('2025-01-05'),
      ),
    );
    await ledgerOk(
      'sel_bank',
      ConfirmSelectionPayload(
        selectionId: 'sel_bank',
        accountId: const AccountId('bank'),
        effectiveDate: dateOnlyOn('2025-01-05'),
        mode: SelectionMode.full,
      ),
    );
    await ledgerOk(
      'income_bank',
      EntryPayload(
        type: RoutineEntryType.income,
        accountId: const AccountId('bank'),
        amount: satang(20000000),
        effectiveDate: dateOnlyOn('2025-02-01'),
      ),
    );
  }

  /// The FX-03 benchmark prices (4,000.00 per fine gram) as planning
  /// commands (planning revisions 1 to 3).
  Future<void> seedFx03Prices() async {
    for (final date in ['2025-01-05', '2025-02-01', '2026-01-21']) {
      await ok(
        'price_$date',
        RecordBenchmarkPricePayload(
          priceId: 'p_${date.replaceAll('-', '')}',
          priceDate: d(date),
          priceText: '4000.00',
          unit: BenchmarkUnitCode.fineGram,
          source: 'Synthetic board',
        ),
      );
    }
  }

  /// The anniversary review and the snapshot it would save, built from one
  /// consistent read, exactly as the service previews it.
  Future<AssessmentSnapshot> preview(
    String id, {
    CalendarDate? anniversary,
    String? supersedesId,
  }) async {
    final read = await planning.read(
      today: testToday,
      recordedAtUtc: fixedClock(),
    );
    final date = anniversary ?? fx03Anniversary;
    final review = openAnniversaryReview(
      history: read.historyAt(testToday),
      anniversary: date,
      planning: read.planning.inputs,
      planningRevision: read.planning.revision,
    );
    return buildSnapshot(review, id: id, supersedesId: supersedesId);
  }

  /// Saves [snapshot] at the revisions it was built from.
  Future<PlanningCommandResult> save(String id, AssessmentSnapshot snapshot) =>
      run(
        command(
          id,
          SaveSnapshotPayload(snapshot),
          snapshot.planningRevision,
          ledgerRevision: snapshot.ledgerRevision,
        ),
      );

  Future<int> count(String table) async =>
      (await db.customSelect('SELECT count(*) AS c FROM $table').getSingle())
          .read<int>('c');

  Future<List<Map<String, Object?>>> rows(String sql) async => [
    for (final r in await db.customSelect(sql).get()) r.data,
  ];

  Future<T> one<T>(String sql, String column) async =>
      (await db.customSelect(sql).getSingle()).read<T>(column);
}
