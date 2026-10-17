/// The Zakat planning service: the single boundary planning view models
/// (and acceptance tests) use (004 T013; contracts, "Application
/// boundary").
///
/// It mirrors `LedgerService`. Every mutation is a [PlanningCommand] with a
/// stable ID and the planning revision the user saw; [submit] validates it
/// with the pure planner inside one planning repository transaction on the
/// 002 DB owner and returns an explicit result, never a partial success.
/// Reads are bound to one ledger revision and one planning revision.
/// Evaluations run off the calling isolate. While the dataset is locked,
/// closed or failed, every call returns `storageUnavailable`; when the
/// availability guard disables planning, every call returns the guard code
/// and nothing is read or written. Every result carries the policy ID, its
/// status and the three label keys and is never certified. No Flutter
/// import; no clock or randomness other than the injected ports.
library;

import 'dart:async';

import '../../../core/time/effective_date.dart';
import '../../ledger/application/ledger_history.dart';
import '../../ledger/application/ledger_service.dart' show planLedgerCommand;
import '../../ledger/application/ports.dart';
import '../../ledger/domain/entries.dart';
import '../../ledger/domain/ledger_command.dart';
import '../../ledger/domain/ledger_models.dart';
import '../../ledger/domain/selections.dart';
import '../data/planning_repository.dart';
import '../domain/policy_version.dart';
import 'anniversary_review.dart';
import 'benchmark_records.dart';
import 'evaluation_runner.dart';
import 'payments.dart';
import 'planning_availability.dart';
import 'planning_commands.dart';
import 'planning_models.dart';
import 'policy_input_assembler.dart';
import 'snapshots.dart';
import 'start_assertions.dart';

export 'evaluation_runner.dart'
    show
        PlanningEvaluationReady,
        PlanningEvaluationState,
        PlanningEvaluationUnavailable,
        PlanningEvaluationUpdating,
        PlanningUnavailableCode;

/// A planning read: the value, or an allowlisted non-financial code.
sealed class PlanningReadResult<T> {
  const PlanningReadResult();
}

final class PlanningAvailable<T> extends PlanningReadResult<T> {
  const PlanningAvailable(this.value);

  final T value;
}

final class PlanningUnavailable<T> extends PlanningReadResult<T> {
  const PlanningUnavailable(this.code);

  final PlanningUnavailableCode code;

  @override
  String toString() => 'PlanningUnavailable(${code.name})';
}

/// The evaluation of one as-of date with the snapshots saved on or before
/// it.
final class PlanningTimeline {
  PlanningTimeline(this.evaluation, List<StoredSnapshot> saved)
    : saved = List.unmodifiable(saved);

  final PlanningEvaluation evaluation;
  final List<StoredSnapshot> saved;
}

/// Dated selection revisions of one account (read-only; edits use 002).
final class ScopeHistoryView {
  ScopeHistoryView({
    required this.accountId,
    required this.ledgerRevision,
    required this.asOf,
    required List<SelectionRevision> revisions,
    required this.governing,
    required this.freshness,
  }) : revisions = List.unmodifiable(revisions);

  final AccountId accountId;
  final LedgerRevision ledgerRevision;
  final CalendarDate asOf;

  /// Effective date, then ID.
  final List<SelectionRevision> revisions;
  final SelectionRevision? governing;

  /// Of a specified amount at [asOf]; `none` for other modes.
  final SelectionFreshness freshness;
}

final class BenchmarkPriceView {
  const BenchmarkPriceView({
    required this.stored,
    required this.status,
    this.replacedById,
    this.retirementReason,
  });

  final StoredBenchmarkPrice stored;
  final BenchmarkRecordStatus status;
  final String? replacedById;
  final String? retirementReason;
}

/// Start assertions and, separately, the system-inferred start.
final class StartAssertionsView {
  StartAssertionsView({
    required this.active,
    required List<StartAssertionRecord> activeChain,
    required List<StartAssertionRecord> withdrawn,
    required List<StartAssertionRecord> history,
    required this.window,
    required this.inferredStart,
  }) : activeChain = List.unmodifiable(activeChain),
       withdrawn = List.unmodifiable(withdrawn),
       history = List.unmodifiable(history);

  final StartAssertionRecord? active;
  final List<StartAssertionRecord> activeChain;
  final List<StartAssertionRecord> withdrawn;
  final List<StartAssertionRecord> history;

  /// The provisional anniversary window of an active range (D-05).
  final AnniversaryWindow? window;

  /// The start the evaluator infers from records alone, today; never
  /// merged with an assertion.
  final PlanningDate? inferredStart;
}

/// A saved estimate with its links, allocation totals and current notice.
final class SnapshotListItem {
  const SnapshotListItem({
    required this.stored,
    required this.supersededById,
    required this.allocations,
    required this.notice,
  });

  final StoredSnapshot stored;
  final String? supersededById;
  final AllocationSummary allocations;
  final RevisionNotice notice;

  bool get isCertified => false;

  List<String> get labelKeys => planningLabelKeys;
}

final class PaymentQuery {
  const PaymentQuery({this.from, this.to, this.includeVoided = false});

  final CalendarDate? from;
  final CalendarDate? to;
  final bool includeVoided;
}

final class PaymentView {
  PaymentView({
    required this.current,
    required List<PaymentRecord> history,
    required this.ledger,
    required List<PaymentAllocation> allocations,
  }) : history = List.unmodifiable(history),
       allocations = List.unmodifiable(allocations);

  final PaymentRecord current;
  final List<PaymentRecord> history;
  final PaymentLedgerState ledger;
  final List<PaymentAllocation> allocations;
}

final class PlanningQuery {
  const PlanningQuery({this.asOf});

  /// Defaults to today in the device time zone (CAL-02).
  final CalendarDate? asOf;
}

/// Anniversaries with a saved, not withdrawn snapshot (no review task).
Set<CalendarDate> savedAnniversariesOf(PlanningState state) => {
  for (final s in state.snapshots)
    if (!s.isWithdrawn) s.snapshot.asOfDate,
};

/// Investments the user confirmed in [snapshot] (reused for re-reviews).
Set<AccountId> userConfirmedOf(AssessmentSnapshot snapshot) => {
  for (final c in snapshot.contributions)
    if (c.anniversaryConfirmation == AnniversaryConfirmation.userConfirmed)
      c.accountId,
};

/// Pure isolate tasks: top-level so their closures capture only arguments.
AnniversaryReview Function() _reviewTask(
  LedgerHistorySnapshot history,
  CalendarDate anniversary,
  PlanningInputs inputs,
  Set<AccountId> userConfirmed,
  int planningRevision,
  PolicyVersion policy,
) =>
    () => openAnniversaryReview(
      history: history,
      anniversary: anniversary,
      planning: inputs,
      userConfirmed: userConfirmed,
      planningRevision: planningRevision,
      policy: policy,
    );

List<RevisionNotice> Function() _noticesTask(
  LedgerHistorySnapshot history,
  PlanningInputs inputs,
  int planningRevision,
  PolicyVersion policy,
  List<(AssessmentSnapshot, String)> saved,
) =>
    () => [
      for (final (snapshot, previewId) in saved)
        readRevisionNotice(
          snapshot,
          openAnniversaryReview(
            history: history,
            anniversary: snapshot.asOfDate,
            planning: inputs,
            userConfirmed: userConfirmedOf(snapshot),
            planningRevision: planningRevision,
            policy: policy,
          ),
          previewId: previewId,
        ),
    ];

final class _NotFound implements Exception {
  const _NotFound();
}

class ZakatPlanningService {
  ZakatPlanningService({
    required this._store,
    required this._clock,
    required this._ids,
    this._build = PlanningBuild.syntheticPrototype,
    PolicyVersion? policy,
    this._currencies = CurrencyRegistry.bundled,
    this._executor = isolateExecutor,
    PlanningFaultInjector? faultInjector,
  }) : policy = policy ?? provisional2026_1,
       _faults = faultInjector;

  final LedgerStoreAccess _store;
  final Clock _clock;
  final IdGenerator _ids;
  final PlanningBuild _build;
  final CurrencyRegistry _currencies;
  final EvaluationExecutor _executor;
  final PlanningFaultInjector? _faults;
  final Expando<PlanningRepository> _repositories = Expando();

  /// The policy version evaluations run under.
  final PolicyVersion policy;

  PlanningAvailabilityStatus get availability =>
      PlanningAvailability.resolve(policy, _build);

  bool get _enabled => availability == PlanningAvailabilityStatus.enabled;

  /// A fresh random ID for a new record or command.
  String newId() => _ids.newId();

  /// The planning repository of the open session, or null while the
  /// dataset is locked, closed or failed.
  PlanningRepository? get _repository {
    final session = _store.session;
    if (session == null || !session.isOpen) return null;
    return _repositories[session] ??= PlanningRepository(
      session.repository,
      faultInjector: _faults,
    );
  }

  Future<PlanningReadResult<int>> currentPlanningRevision() async {
    if (!_enabled) {
      return const PlanningUnavailable(
        PlanningUnavailableCode.disabledUnapprovedPolicy,
      );
    }
    final repository = _repository;
    if (repository == null) return _storageUnavailable();
    try {
      return PlanningAvailable(await repository.currentRevision());
    } on Object {
      return _storageUnavailable();
    }
  }

  /// Submits a planning-only [command].
  Future<PlanningCommandResult> submit(PlanningCommand command) async {
    if (!_enabled) return const PlanningDisabled();
    final repository = _repository;
    if (repository == null) return const PlanningStorageUnavailable();
    return repository.submit(
      command,
      planner: (state, ledger) =>
          planPlanningCommand(command, state, ledger, currencies: _currencies),
      today: _clock.today(),
      recordedAtUtc: _clock.nowUtc(),
    );
  }

  /// Submits a `recordPaymentWithExpense` [planning] command with the 002
  /// [ledger] command posting its expense, in one transaction.
  Future<PlanningCommandResult> submitPaymentWithExpense(
    PlanningCommand planning,
    LedgerCommand ledger,
  ) async {
    if (!_enabled) return const PlanningDisabled();
    final payload = planning.payload;
    final expense = ledger.payload;
    if (payload is! RecordPaymentWithExpensePayload ||
        expense is! EntryPayload ||
        expense.type != RoutineEntryType.expense ||
        payload.expenseCommandId != ledger.id) {
      return PlanningValidationFailed(const [
        FieldError('expenseCommandId', FieldErrorCode.invalidLink),
      ]);
    }
    if (_currencies.lookup(payload.currencyCode) != expense.amount.currency) {
      return PlanningValidationFailed(const [
        FieldError('currency', FieldErrorCode.currencyMismatch),
      ]);
    }
    final repository = _repository;
    if (repository == null) return const PlanningStorageUnavailable();
    return repository.submitWithExpense(
      planning,
      ledger,
      planner: (state, snapshot) => planPlanningCommand(
        planning,
        state,
        snapshot,
        currencies: _currencies,
      ),
      ledgerPlanner: (snapshot) => planLedgerCommand(
        ledger,
        snapshot,
        currencies: _currencies,
        timeZoneId: _clock.timeZoneId,
      ),
      today: _clock.today(),
      recordedAtUtc: _clock.nowUtc(),
    );
  }

  /// Revision-bound evaluation states for [query]. The first state is
  /// `updating`; a stale result is never published.
  Stream<PlanningEvaluationState> watchEvaluation([
    PlanningQuery query = const PlanningQuery(),
  ]) {
    late final StreamController<PlanningEvaluationState> controller;
    EvaluationRunner? runner;
    controller = StreamController<PlanningEvaluationState>(
      onListen: () {
        if (!_enabled) {
          controller
            ..add(
              const PlanningEvaluationUnavailable(
                PlanningUnavailableCode.disabledUnapprovedPolicy,
              ),
            )
            ..close();
          return;
        }
        final repository = _repository;
        if (repository == null) {
          controller
            ..add(
              const PlanningEvaluationUnavailable(
                PlanningUnavailableCode.storageUnavailable,
              ),
            )
            ..close();
          return;
        }
        final asOf = query.asOf ?? _clock.today();
        runner = EvaluationRunner(
          read: () async {
            final read = await _read(repository);
            return EvaluationRun(
              EvaluationKey(
                ledgerRevision: read.ledgerRevision,
                planningRevision: read.planningRevision,
                policyId: policy.id,
                asOf: asOf,
              ),
              evaluationTask(
                history: read.historyAt(asOf),
                inputs: read.planning.inputs,
                policy: policy,
                planningRevision: read.planningRevision,
                savedAnniversaries: savedAnniversariesOf(read.planning),
              ),
            );
          },
          currentKey: () async {
            final (ledger, planning) = await repository.currentRevisions();
            return EvaluationKey(
              ledgerRevision: ledger,
              planningRevision: planning,
              policyId: policy.id,
              asOf: asOf,
            );
          },
          changes: [repository.commits, repository.ledgerCommits],
          executor: _executor,
          emit: (state) {
            if (!controller.isClosed) controller.add(state);
          },
        )..start();
      },
      onCancel: () async {
        await runner?.close();
        runner = null;
      },
    );
    return controller.stream;
  }

  /// Timeline, comparison points, events and review tasks for [asOf]
  /// (default today), with the snapshots saved on or before it.
  Future<PlanningReadResult<PlanningTimeline>> readTimeline({
    CalendarDate? asOf,
  }) => _withRead((read) async {
    final date = asOf ?? _clock.today();
    final evaluation = await _executor(
      evaluationTask(
        history: read.historyAt(date),
        inputs: read.planning.inputs,
        policy: policy,
        planningRevision: read.planningRevision,
        savedAnniversaries: savedAnniversariesOf(read.planning),
      ),
    );
    return PlanningTimeline(evaluation, [
      for (final s in read.planning.snapshots)
        if (!s.snapshot.asOfDate.isAfter(date)) s,
    ]);
  });

  Future<PlanningReadResult<ScopeHistoryView>> readScopeHistory(
    AccountId accountId,
  ) => _withRead((read) async {
    final today = _clock.today();
    final history = read.historyAt(today);
    final revisions = [...?history.selections[accountId]]
      ..sort((a, b) {
        final byDate = a.effectiveDate.date.compareTo(b.effectiveDate.date);
        return byDate != 0 ? byDate : a.id.compareTo(b.id);
      });
    return ScopeHistoryView(
      accountId: accountId,
      ledgerRevision: read.ledgerRevision,
      asOf: today,
      revisions: revisions,
      governing: governingSelection(history: revisions, asOf: today),
      freshness: switch (evaluateSelection(
        history: revisions,
        balance: history.balanceAt(accountId, today),
        asOf: today,
      )) {
        StaleSpecified() => SelectionFreshness.stale,
        SelectedAmount(mode: SelectionMode.specified) =>
          SelectionFreshness.fresh,
        _ => SelectionFreshness.none,
      },
    );
  });

  Future<PlanningReadResult<List<BenchmarkPriceView>>> listBenchmarkPrices() =>
      _withRead((read) async {
        final state = read.planning;
        final records = state.priceRecords;
        return [
          for (final stored in state.prices)
            BenchmarkPriceView(
              stored: stored,
              status: benchmarkStatus(
                stored.record,
                records,
                state.retirements,
              ),
              replacedById: records
                  .where((r) => r.replacesId == stored.record.id)
                  .firstOrNull
                  ?.id,
              retirementReason: state.retirements
                  .where((r) => r.priceId == stored.record.id)
                  .firstOrNull
                  ?.reason,
            ),
        ];
      });

  Future<PlanningReadResult<StartAssertionsView>> readStartAssertions() =>
      _withRead((read) async {
        final today = _clock.today();
        final state = read.planning;
        final active = activeStartAssertion(state.assertions);
        final inputs = state.inputs;
        final inferred = await _executor(
          evaluationTask(
            history: read.historyAt(today),
            inputs: PlanningInputs(
              benchmarks: inputs.benchmarks,
              paymentLinkedExpenses: inputs.paymentLinkedExpenses,
            ),
            policy: policy,
            planningRevision: read.planningRevision,
            savedAnniversaries: const {},
          ),
        );
        final start = inferred.result?.hawlStart;
        return StartAssertionsView(
          active: active,
          activeChain: active == null
              ? const []
              : startAssertionChain(state.assertions, active.id),
          withdrawn: [
            for (final a in state.assertions)
              if (a.state == AssertionState.withdrawn) a,
          ],
          history: state.assertions,
          window: active?.kind == AssertionKind.dateRange
              ? anniversaryWindow(active!)
              : null,
          inferredStart: start == null ? null : PlanningDate.of(start),
        );
      });

  /// The review of a reached [anniversary] as of that date. [userConfirmed]
  /// lists investments whose recorded value the user confirmed.
  Future<PlanningReadResult<AnniversaryReview>> openAnniversaryReview(
    CalendarDate anniversary, {
    Set<AccountId> userConfirmed = const {},
  }) {
    if (anniversary.isAfter(_clock.today())) {
      throw ArgumentError.value(anniversary, 'anniversary', 'not reached');
    }
    return _withRead(
      (read) => _executor(
        _reviewTask(
          read.historyAt(_clock.today()),
          anniversary,
          read.planning.inputs,
          userConfirmed,
          read.planningRevision,
          policy,
        ),
      ),
    );
  }

  /// The snapshot [review] would save, exactly, with a new ID. Not a
  /// write; the save revalidates it against both revisions.
  AssessmentSnapshot previewSnapshot(
    AnniversaryReview review, {
    String? supersedesId,
  }) => buildSnapshot(review, id: newId(), supersedesId: supersedesId);

  /// Saved estimates with annotations, links, allocation totals and
  /// current revision notices.
  Future<PlanningReadResult<List<SnapshotListItem>>> listSnapshots() =>
      _withRead((read) async {
        final state = read.planning;
        final ordered = [...state.snapshots]
          ..sort((a, b) {
            final byDate = a.snapshot.asOfDate.compareTo(b.snapshot.asOfDate);
            return byDate != 0 ? byDate : a.id.compareTo(b.id);
          });
        final notices = await _notices(read, [
          for (final s in ordered)
            if (_needsNotice(state, s)) s.snapshot,
        ]);
        return [
          for (final s in ordered)
            SnapshotListItem(
              stored: s,
              supersededById: state.supersederOf(s.id)?.id,
              allocations: summarizeAllocations(
                s.snapshot,
                state.allocations,
                state.payments,
              ),
              notice: !s.knownToBuild
                  ? const NotReevaluable(
                      PlanningInputIssueCode.policyUnknownToBuild,
                    )
                  : notices[s.id] ?? const NoRevision(),
            ),
        ];
      });

  /// `none`, `revised(causes, preview)` or
  /// `notReevaluable(policyUnknownToBuild)` for [snapshotId].
  Future<PlanningReadResult<RevisionNotice>> readRevisionNotice(
    String snapshotId,
  ) => _withRead((read) async {
    final stored = read.planning.snapshotById(snapshotId);
    if (stored == null) throw const _NotFound();
    if (!stored.knownToBuild) {
      return const NotReevaluable(PlanningInputIssueCode.policyUnknownToBuild);
    }
    return (await _notices(read, [stored.snapshot]))[snapshotId]!;
  });

  /// Payments with revisions, ledger link state and allocations, ordered
  /// by effective date then ID.
  Future<PlanningReadResult<List<PaymentView>>> listPayments(
    PaymentQuery query,
  ) => _withRead((read) async {
    final state = read.planning;
    return [
      for (final head in currentPayments(state.payments))
        if ((query.includeVoided || head.isConfirmed) &&
            !(query.from != null &&
                head.effectiveDate.date.isBefore(query.from!)) &&
            !(query.to != null && head.effectiveDate.date.isAfter(query.to!)))
          PaymentView(
            current: head,
            history: [
              for (final p in state.payments)
                if (p.paymentId == head.paymentId) p,
            ],
            ledger: paymentLedgerState(
              head,
              head.linkedOperationId == null
                  ? null
                  : read.ledger.context.tipOf(head.linkedOperationId!),
            ),
            allocations: [
              for (final a in state.allocations)
                if (a.paymentId == head.paymentId) a,
            ],
          ),
    ];
  });

  bool _needsNotice(PlanningState state, StoredSnapshot s) =>
      s.knownToBuild && !s.isWithdrawn && state.supersederOf(s.id) == null;

  Future<Map<String, RevisionNotice>> _notices(
    PlanningRead read,
    List<AssessmentSnapshot> saved,
  ) async {
    if (saved.isEmpty) return const {};
    final pairs = [for (final s in saved) (s, newId())];
    final notices = await _executor(
      _noticesTask(
        read.historyAt(_clock.today()),
        read.planning.inputs,
        read.planningRevision,
        policy,
        pairs,
      ),
    );
    return {for (final (i, s) in saved.indexed) s.id: notices[i]};
  }

  Future<PlanningRead> _read(PlanningRepository repository) =>
      repository.read(today: _clock.today(), recordedAtUtc: _clock.nowUtc());

  /// Runs [body] on one consistent read. A failed read is
  /// `storageUnavailable`; a failed evaluation is `evaluationFailed`.
  Future<PlanningReadResult<T>> _withRead<T>(
    Future<T> Function(PlanningRead read) body,
  ) async {
    if (!_enabled) {
      return PlanningUnavailable<T>(
        PlanningUnavailableCode.disabledUnapprovedPolicy,
      );
    }
    final repository = _repository;
    if (repository == null) return _storageUnavailable();
    final PlanningRead read;
    try {
      read = await _read(repository);
    } on Object {
      return _storageUnavailable();
    }
    try {
      return PlanningAvailable(await body(read));
    } on _NotFound {
      return PlanningUnavailable<T>(PlanningUnavailableCode.notFound);
    } on Object {
      return PlanningUnavailable<T>(PlanningUnavailableCode.evaluationFailed);
    }
  }

  static PlanningReadResult<T> _storageUnavailable<T>() =>
      PlanningUnavailable<T>(PlanningUnavailableCode.storageUnavailable);
}
