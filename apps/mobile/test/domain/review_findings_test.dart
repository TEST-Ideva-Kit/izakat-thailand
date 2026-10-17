// Regression tests for the independent T006–T015 review findings F1–F12.
// Each scenario is ported from the reviewer's probes. Synthetic data only.
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/money/money.dart';
import 'package:mobile/core/money/rate_evidence.dart';
import 'package:mobile/core/time/effective_date.dart';
import 'package:mobile/features/ledger/domain/accounts.dart';
import 'package:mobile/features/ledger/domain/aggregation.dart';
import 'package:mobile/features/ledger/domain/entries.dart';
import 'package:mobile/features/ledger/domain/ledger_command.dart';
import 'package:mobile/features/ledger/domain/ledger_models.dart';
import 'package:mobile/features/ledger/domain/observations.dart';
import 'package:mobile/features/ledger/domain/replay.dart';
import 'package:mobile/features/ledger/domain/revisions.dart';
import 'package:mobile/features/ledger/domain/selections.dart';
import 'package:mobile/features/ledger/domain/transfers.dart';

import '../fixtures/ledger_cases.dart';

/// Plans [payload] for a new command and admits it.
CommandPlan submit(
  List<Account> accounts,
  List<OperationRevision> history,
  String id,
  CommandPayload payload,
) {
  final ctx = context(accounts, history);
  final cmd = command(id, payload);
  final plan = switch (payload) {
    EntryPayload() => planEntry(cmd, ctx),
    TransferPayload() => planTransfer(cmd, ctx),
    TransferReversalPayload() => planTransferReversal(cmd, ctx),
    ResolveTransferPayload() => planResolveTransfer(cmd, ctx),
    OpeningPayload() => planOpening(cmd, ctx),
    ObservationPayload() => planObservation(cmd, ctx),
    ReviseOperationPayload() ||
    VoidOperationPayload() => planRevision(cmd, ctx),
    _ => fail('unexpected payload'),
  };
  return admit(plan, ctx);
}

List<OperationRevision> accept(
  List<Account> accounts,
  List<OperationRevision> history,
  String id,
  CommandPayload payload,
) => [...history, ...planned(submit(accounts, history, id, payload))];

Money balanceOn(
  List<Account> accounts,
  List<OperationRevision> history,
  Account a,
  CalendarDate d,
) => knownAmount(
  LedgerReplay.run(accounts: accounts, revisions: history).balanceAt(a.id, d),
);

EffectiveDate instantAt(int m, int d, int hour, {int offsetHours = 7}) =>
    EffectiveDate.instant(
      date: day(m, d),
      time: LocalTime.tryCreate(hour, 0)!,
      utcOffsetMinutes: offsetHours * 60,
      timeZoneId: offsetHours == 7 ? bangkok : 'Europe/London',
      source: DateEvidenceSource.userEntered,
    )!;

EntryPayload entryOf(
  RoutineEntryType type,
  Account a,
  Money amount,
  EffectiveDate date, {
  OperationId? linked,
}) => EntryPayload(
  type: type,
  accountId: a.id,
  amount: amount,
  effectiveDate: date,
  linkedOperationId: linked,
);

void main() {
  final cash = account('cash', type: 'cash');

  test('F1 movements dated before the active opening go to review and are '
      'absorbed by the opening', () {
    final accounts = [cash];
    final history = [opening(cash, baht(1000), date: on(3, 1))];
    final early = submit(
      accounts,
      history,
      'e1',
      entryOf(RoutineEntryType.expense, cash, baht(200), on(2, 1)),
    );
    expect(reviewIssues(early), [
      const ReviewIssue(ReviewIssueCode.beforeOpening, ['cash', 'open-cash']),
    ]);

    // Already-stored history dated before the opening is part of it.
    final legacy = [
      ...history,
      op('legacy', on(2, 1), [move(cash, -200, MovementRole.expense)]),
    ];
    expect(balanceOn(accounts, legacy, cash, day(3, 1)), baht(1000));
    expect(knownAmount(ownedBalanceAt(cash, legacy, day(3, 1))), baht(1000));

    // Same-day date-only entries need explicit coverage (see N1).
    expect(
      issueCodes(
        submit(
          accounts,
          history,
          'e2',
          entryOf(RoutineEntryType.expense, cash, baht(200), on(3, 1)),
        ),
      ),
      [ReviewIssueCode.unresolvedCoverage],
    );

    // A known earlier instant on the opening day is also before it.
    final timed = [opening(cash, baht(1000), date: instantAt(3, 1, 10))];
    expect(
      issueCodes(
        submit(
          accounts,
          timed,
          'e3',
          entryOf(RoutineEntryType.expense, cash, baht(1), instantAt(3, 1, 9)),
        ),
      ),
      [ReviewIssueCode.beforeOpening],
    );
    expect(
      submit(
        accounts,
        timed,
        'e4',
        entryOf(RoutineEntryType.expense, cash, baht(1), instantAt(3, 1, 11)),
      ),
      isA<PlannedRevisions>(),
    );
  });

  test('F2 a correction must keep linked reversals’ direction and '
      'currency', () {
    final wallet = account('wallet', type: 'eWallet', currency: 'USD');
    final accounts = [cash, wallet];
    var history = <OperationRevision>[
      opening(cash, baht(10000)),
      opening(wallet, dollars(500)),
    ];
    history = accept(
      accounts,
      history,
      'e1',
      entryOf(RoutineEntryType.expense, cash, baht(1000), on(2, 1)),
    );
    final withReversal = accept(
      accounts,
      history,
      'rv',
      entryOf(
        RoutineEntryType.reversal,
        cash,
        baht(300),
        on(2, 5),
        linked: const OperationId('e1'),
      ),
    );
    expect(
      reviewIssues(
        submit(
          accounts,
          withReversal,
          'fix',
          ReviseOperationPayload(
            operationId: const OperationId('e1'),
            baseRevision: 1,
            reason: 'was salary',
            replacement: entryOf(
              RoutineEntryType.income,
              cash,
              baht(1000),
              on(2, 1),
            ),
          ),
        ),
      ),
      [
        const ReviewIssue(ReviewIssueCode.dependentRecords, ['rv']),
      ],
    );

    final withRefund = accept(
      accounts,
      history,
      'rf',
      entryOf(
        RoutineEntryType.refund,
        cash,
        baht(300),
        on(2, 5),
        linked: const OperationId('e1'),
      ),
    );
    expect(
      reviewIssues(
        submit(
          accounts,
          withRefund,
          'move',
          ReviseOperationPayload(
            operationId: const OperationId('e1'),
            baseRevision: 1,
            reason: 'paid from the USD wallet',
            replacement: entryOf(
              RoutineEntryType.expense,
              wallet,
              dollars(30),
              on(2, 1),
            ),
          ),
        ),
      ),
      [
        const ReviewIssue(ReviewIssueCode.dependentRecords, ['rf']),
      ],
    );
  });

  test('F3 transfer reversals must still mirror the corrected transfer', () {
    final fund = account('fund', type: 'investment');
    final stocks = account('stocks', type: 'investment');
    final accounts = [cash, fund, stocks];
    var history = <OperationRevision>[
      opening(cash, baht(10000)),
      opening(fund, baht(50000)),
      opening(stocks, baht(5000)),
    ];
    history = accept(
      accounts,
      history,
      't1',
      TransferPayload(
        source: TrackedEndpoint(cash.id),
        destination: TrackedEndpoint(fund.id),
        sourceAmount: baht(10000),
        effectiveDate: on(2, 1),
      ),
    );
    history = accept(
      accounts,
      history,
      'rv',
      TransferReversalPayload(
        originalOperationId: const OperationId('t1'),
        amount: baht(4000),
        effectiveDate: on(2, 10),
      ),
    );
    expect(
      reviewIssues(
        submit(
          accounts,
          history,
          'fix',
          ReviseOperationPayload(
            operationId: const OperationId('t1'),
            baseRevision: 1,
            reason: 'wrong fund',
            replacement: TransferPayload(
              source: TrackedEndpoint(cash.id),
              destination: TrackedEndpoint(stocks.id),
              sourceAmount: baht(10000),
              effectiveDate: on(2, 1),
            ),
          ),
        ),
      ),
      [
        const ReviewIssue(ReviewIssueCode.dependentRecords, ['rv']),
      ],
    );
  });

  test('F4 resolving an untracked transfer with linked reversals stays '
      'pending', () {
    final b = account('b');
    final accounts = [cash, b];
    var history = <OperationRevision>[
      opening(cash, baht(10000)),
      opening(b, baht(0)),
    ];
    history = accept(
      accounts,
      history,
      't1',
      TransferPayload(
        source: TrackedEndpoint(cash.id),
        destination: const UntrackedEndpoint('old bank'),
        sourceAmount: baht(5000),
        effectiveDate: on(2, 1),
      ),
    );
    history = accept(
      accounts,
      history,
      'rv',
      TransferReversalPayload(
        originalOperationId: const OperationId('t1'),
        amount: baht(2000),
        effectiveDate: on(2, 5),
      ),
    );
    expect(
      reviewIssues(
        submit(
          accounts,
          history,
          'res',
          ResolveTransferPayload(
            operationId: const OperationId('t1'),
            baseRevision: 1,
            accountId: b.id,
            reason: 'it was b',
          ),
        ),
      ),
      [
        const ReviewIssue(ReviewIssueCode.dependentRecords, ['rv']),
      ],
    );
  });

  test('F5 a superseded selection never governs once its correction '
      'applies, whatever its date', () {
    final history = [opening(cash, baht(100000))];
    final balance = ownedBalanceAt(cash, history, day(1, 5));
    final a = valid(
      confirmSelection(
        id: 'a',
        account: cash,
        effectiveDate: on(1, 5),
        mode: SelectionMode.specified,
        specifiedAmount: baht(30000),
        balance: balance,
        recordedAtUtc: auditTime,
      ),
    );
    final b = valid(
      confirmSelection(
        id: 'b',
        account: cash,
        effectiveDate: on(1, 1),
        mode: SelectionMode.excluded,
        balance: balance,
        recordedAtUtc: auditTime,
        priorRevisionId: 'a',
        rationale: 'correction: excluded since Jan 1',
      ),
    );
    for (final asOf in [day(1, 3), day(1, 10)]) {
      expect(
        evaluateSelection(
          history: [a, b],
          balance: ownedBalanceAt(cash, history, asOf),
          asOf: asOf,
        ),
        isA<ExcludedByUser>(),
        reason: '$asOf',
      );
    }
  });

  test('F6 instants that contradict local-date order are a coverage '
      'contradiction', () {
    final accounts = [cash];
    final observedAt = instantAt(4, 4, 1);
    final spentAt = instantAt(4, 3, 20, offsetHours: 0);
    expect(compareChronology(spentAt, observedAt), ChronologyRelation.after);
    final history = accept(
      accounts,
      [opening(cash, baht(1000))],
      'o1',
      ObservationPayload(
        accountId: cash.id,
        target: baht(1000),
        kind: ObservationKind.reconciliation,
        effectiveDate: observedAt,
        reason: 'bank app',
      ),
    );
    expect(
      reviewIssues(
        submit(
          accounts,
          history,
          'e1',
          entryOf(RoutineEntryType.expense, cash, baht(200), spentAt),
        ),
      ),
      [
        const ReviewIssue(ReviewIssueCode.coverageContradiction, ['o1', 'e1']),
      ],
    );
    final stored = [
      ...history,
      op('e1', spentAt, [move(cash, -200, MovementRole.expense)]),
    ];
    final replay = LedgerReplay.run(accounts: accounts, revisions: stored);
    expect(replay.adjustmentFor(const OperationId('o1'))!.resolved, isFalse);
    expect(replay.balanceAt(cash.id, day(4, 4)), isA<UnknownBalance>());
  });

  test('F7 correcting a resolved transfer keeps the including opening as '
      'the anchor', () {
    final b = account('b');
    final accounts = [cash, b];
    var history = <OperationRevision>[
      opening(cash, baht(20000)),
      opening(b, baht(50000), date: on(2, 10)),
    ];
    history = accept(
      accounts,
      history,
      't1',
      TransferPayload(
        source: TrackedEndpoint(cash.id),
        destination: const UntrackedEndpoint('b before tracking'),
        sourceAmount: baht(10000),
        effectiveDate: on(2, 1),
      ),
    );
    final resolved = planned(
      submit(
        accounts,
        history,
        'res',
        ResolveTransferPayload(
          operationId: const OperationId('t1'),
          baseRevision: 1,
          accountId: b.id,
          reason: 'b',
          confirmRebase: true,
        ),
      ),
    );
    expect(resolved.map((r) => r.revisionToken), [
      't1@2',
    ], reason: 'the opening already includes it; no rebase revision');
    history = [...history, ...resolved];
    expect(balanceOn(accounts, history, b, day(2, 10)), baht(50000));
    history = accept(
      accounts,
      history,
      'fix',
      ReviseOperationPayload(
        operationId: const OperationId('t1'),
        baseRevision: 2,
        reason: 'amount was 8000',
        replacement: TransferPayload(
          source: TrackedEndpoint(cash.id),
          destination: TrackedEndpoint(b.id),
          sourceAmount: baht(8000),
          effectiveDate: on(2, 1),
        ),
      ),
    );
    expect(balanceOn(accounts, history, b, day(2, 10)), baht(50000));
    expect(balanceOn(accounts, history, cash, day(2, 10)), baht(12000));
  });

  test('F8 posts on the switch date do not unreconcile the switch', () {
    final portfolio = account('portfolio', type: 'investment');
    final h1 = account('h1', type: 'investment');
    final h2 = account('h2', type: 'investment');
    final accounts = [portfolio, h1, h2, cash];
    final group = valid(
      defineAggregationGroup(
        id: 'grp',
        totalAccountId: portfolio.id,
        holdingAccountIds: [h1.id, h2.id],
        existingGroups: const [],
      ),
    );
    var history = <OperationRevision>[
      opening(portfolio, baht(100000)),
      opening(h1, baht(60000)),
      opening(h2, baht(40000)),
      opening(cash, baht(5000)),
    ];
    final reconciliation = (evaluateSwitch(
      group: group,
      balances: {
        for (final a in accounts) a.id: ownedBalanceAt(a, history, day(2, 28)),
      },
    ) as SwitchReconciled).reconciliation;
    final reps = [
      AggregationRevision(
        id: 'r1',
        groupId: 'grp',
        effectiveDate: day(1, 1),
        representation: Representation.total,
      ),
      AggregationRevision(
        id: 'r2',
        groupId: 'grp',
        effectiveDate: day(3, 1),
        representation: Representation.holdings,
        reconciliation: reconciliation,
      ),
    ];
    AggregateView view() => aggregate(
      accounts: accounts,
      revisions: currentRevisions(history),
      selections: const {},
      groups: [group],
      aggregationRevisions: reps,
      asOf: day(3, 15),
    );
    expect(view().wealthComplete, isTrue);
    final ctx = context(
      accounts,
      history,
      groups: [group],
      aggregationRevisions: reps,
    );
    history = [
      ...history,
      ...planned(
        admit(
          planTransfer(
            command(
              'dca',
              TransferPayload(
                source: TrackedEndpoint(cash.id),
                destination: TrackedEndpoint(h1.id),
                sourceAmount: baht(1000),
                effectiveDate: on(3, 1),
              ),
            ),
            ctx,
          ),
          ctx,
        ),
      ),
    ];
    final after = view();
    expect(after.wealthComplete, isTrue, reason: '${after.wealthIssues}');
    expect(after.recordedWealth, {'THB': baht(105000)});
  });

  test('F9 a same-day post into an observed day asks for coverage first', () {
    final accounts = [cash];
    final observation = ObservationPayload(
      accountId: cash.id,
      target: baht(9000),
      kind: ObservationKind.reconciliation,
      effectiveDate: on(6, 30),
      reason: 'bank app',
    );
    var history = accept(
      accounts,
      [opening(cash, baht(10000))],
      'o1',
      observation,
    );
    final expense = entryOf(
      RoutineEntryType.expense,
      cash,
      baht(50),
      on(6, 30),
    );
    expect(reviewIssues(submit(accounts, history, 'e1', expense)), [
      const ReviewIssue(ReviewIssueCode.unresolvedCoverage, ['o1', 'e1']),
    ]);
    // Resolve: state that the pending entry happened after the observation,
    // then post it under the same command ID.
    history = accept(
      accounts,
      history,
      'o1-fix',
      ReviseOperationPayload(
        operationId: const OperationId('o1'),
        baseRevision: 1,
        reason: 'The 50 was spent after checking the app',
        replacement: ObservationPayload(
          accountId: cash.id,
          target: baht(9000),
          kind: ObservationKind.reconciliation,
          effectiveDate: on(6, 30),
          reason: 'bank app',
          coverage: ObservationCoverage(excluded: [const OperationId('e1')]),
        ),
      ),
    );
    history = accept(accounts, history, 'e1', expense);
    expect(balanceOn(accounts, history, cash, day(6, 30)), baht(8950));
  });

  test('F10 unlabelled Buddhist-era-range years always need confirmation', () {
    final leap = parseDateText('29/02/2567');
    expect(leap, isA<DateRequiresConfirmation>());
    final candidates = (leap as DateRequiresConfirmation).candidates;
    expect(candidates.map((c) => c.date), [CalendarDate(2024, 2, 29)]);
    expect(candidates.single.interpretation.calendar, DateCalendar.buddhistEra);
    expect(parseDateText('2567-02-29'), isA<DateRequiresConfirmation>());
    expect(
      parseDateText('29/02/2567', calendar: DateCalendar.buddhistEra),
      isA<DateResolved>(),
    );
  });

  test('F11 a known earlier same-day opening predates the transfer', () {
    final savings = account('savings');
    final accounts = [cash, savings];
    List<OperationRevision> withTransfer(
      EffectiveDate openedAt,
      EffectiveDate movedAt,
    ) => accept(
      accounts,
      [
        opening(cash, baht(10000)),
        opening(savings, baht(1000), date: openedAt),
      ],
      't1',
      TransferPayload(
        source: TrackedEndpoint(cash.id),
        destination: const UntrackedEndpoint('savings'),
        sourceAmount: baht(500),
        effectiveDate: movedAt,
      ),
    );
    final link = ResolveTransferPayload(
      operationId: const OperationId('t1'),
      baseRevision: 1,
      accountId: savings.id,
      reason: 'savings',
    );
    final earlier = withTransfer(instantAt(3, 10, 9), instantAt(3, 10, 12));
    final linked = accept(accounts, earlier, 'res', link);
    expect(balanceOn(accounts, linked, savings, day(3, 10)), baht(1500));
    final later = withTransfer(instantAt(3, 10, 12), instantAt(3, 10, 9));
    expect(issueCodes(submit(accounts, later, 'res', link)), [
      ReviewIssueCode.rebaseConfirmationRequired,
    ]);
  });

  test('F12 a supplied rate is rejected for same-currency transfers', () {
    final savings = account('savings');
    final rate =
        (FxRate.of(thb, usd, Ratio.ints(1, 35)) as MoneyOk<FxRate>).value;
    expect(
      fieldErrors(
        submit(
          [cash, savings],
          [opening(cash, baht(10000)), opening(savings, baht(0))],
          't1',
          TransferPayload(
            source: TrackedEndpoint(cash.id),
            destination: TrackedEndpoint(savings.id),
            sourceAmount: baht(100),
            effectiveDate: on(3, 1),
            suppliedRate: RateEvidence(
              id: 'r',
              rate: rate,
              asOf: day(3, 1),
              origin: RateOrigin.userSupplied,
              source: 'Synthetic',
              recordedAtUtc: auditTime,
            ),
          ),
        ),
      ),
      [const FieldError('suppliedRate', FieldErrorCode.notAllowedForMode)],
    );
  });

  group('second review', () {
    OpeningPayload openingOf(
      Account a,
      Money amount,
      EffectiveDate date, {
      List<String> included = const [],
      List<String> excluded = const [],
    }) => OpeningPayload(
      accountId: a.id,
      amount: amount,
      effectiveDate: date,
      coverage: ObservationCoverage(
        included: [for (final id in included) OperationId(id)],
        excluded: [for (final id in excluded) OperationId(id)],
      ),
    );

    test('N1 same-day movements of unknown order need explicit opening '
        'coverage', () {
      final accounts = [cash];
      final opened = accept(
        accounts,
        const [],
        'open',
        openingOf(cash, baht(5000), on(6, 30)),
      );
      final expense = entryOf(
        RoutineEntryType.expense,
        cash,
        baht(100),
        on(6, 30),
      );
      expect(reviewIssues(submit(accounts, opened, 'e', expense)), [
        const ReviewIssue(ReviewIssueCode.unresolvedCoverage, ['open', 'e']),
      ]);

      // The opening already reflected today's spending: the 100 is in it.
      final included = accept(
        accounts,
        const [],
        'open',
        openingOf(cash, baht(5000), on(6, 30), included: ['e']),
      );
      final inHistory = accept(accounts, included, 'e', expense);
      expect(balanceOn(accounts, inHistory, cash, day(6, 30)), baht(5000));
      // The opening was entered before spending: the 100 follows it.
      final excluded = accept(
        accounts,
        const [],
        'open',
        openingOf(cash, baht(5000), on(6, 30), excluded: ['e']),
      );
      final exHistory = accept(accounts, excluded, 'e', expense);
      expect(balanceOn(accounts, exHistory, cash, day(6, 30)), baht(4900));

      // Known instants still order same-day items without listing.
      final timed = accept(
        accounts,
        const [],
        'open',
        openingOf(cash, baht(5000), instantAt(6, 30, 9)),
      );
      final later = accept(
        accounts,
        timed,
        't',
        entryOf(
          RoutineEntryType.expense,
          cash,
          baht(100),
          instantAt(6, 30, 10),
        ),
      );
      expect(balanceOn(accounts, later, cash, day(6, 30)), baht(4900));

      // Stored history in the unresolved state is unknown in both views.
      final stored = [
        ...opened,
        op('e', on(6, 30), [move(cash, -100, MovementRole.expense)]),
      ];
      final replay = LedgerReplay.run(accounts: accounts, revisions: stored);
      expect(
        (replay.balanceAt(cash.id, day(6, 30)) as UnknownBalance).reason,
        UnknownBalanceReason.unresolvedCoverage,
      );
      expect(
        (ownedBalanceAt(
          cash,
          currentRevisions(stored),
          day(6, 30),
        ) as UnknownBalance).reason,
        UnknownBalanceReason.unresolvedCoverage,
      );
    });

    test('N2 a second active opening is a visible conflict and is rejected '
        'by the planner', () {
      final accounts = [cash];
      var history = accept(
        accounts,
        const [],
        'open-1',
        openingOf(cash, baht(1000), on(1, 1)),
      );
      expect(history.single.type, EntryType.opening);
      expect(history.single.movements, [
        move(cash, 1000, MovementRole.opening),
      ]);
      history = accept(
        accounts,
        history,
        'e',
        entryOf(RoutineEntryType.expense, cash, baht(200), on(2, 1)),
      );
      expect(
        fieldErrors(
          submit(
            accounts,
            history,
            'open-2',
            openingOf(cash, baht(5000), on(3, 1)),
          ),
        ),
        [const FieldError('accountId', FieldErrorCode.openingExists)],
      );

      final stored = [
        ...history,
        OperationRevision(
          operationId: const OperationId('open-2'),
          revision: 1,
          commandId: const CommandId('c-open-2'),
          type: EntryType.opening,
          state: RecordState.confirmed,
          effectiveDate: on(3, 1),
          movements: [move(cash, 5000, MovementRole.opening)],
          source: EntrySource.manual,
          recordedAtUtc: auditTime,
        ),
      ];
      final replay = LedgerReplay.run(accounts: accounts, revisions: stored);
      expect(replay.issues, [
        const ReviewIssue(ReviewIssueCode.conflictingOpening, [
          'cash',
          'open-1',
          'open-2',
        ]),
      ]);
      for (final d in [day(2, 15), day(3, 15)]) {
        expect(
          (replay.balanceAt(cash.id, d) as UnknownBalance).reason,
          UnknownBalanceReason.conflictingOpening,
        );
        expect(
          (ownedBalanceAt(
            cash,
            currentRevisions(stored),
            d,
          ) as UnknownBalance).reason,
          UnknownBalanceReason.conflictingOpening,
        );
      }
      final view = aggregate(
        accounts: accounts,
        revisions: currentRevisions(stored),
        selections: const {},
        groups: const [],
        aggregationRevisions: const [],
        asOf: day(3, 15),
        balanceOf: replay.balanceOf,
      );
      expect(view.wealthComplete, isFalse);
      expect(view.wealthIssues, [
        const ReviewIssue(ReviewIssueCode.conflictingOpening, ['cash']),
      ]);
    });

    test('N3 coverage checks never block other days or accounts', () {
      final bank = account('bank');
      final accounts = [cash, bank];
      final history = accept(
        accounts,
        [opening(cash, baht(10000)), opening(bank, baht(10000))],
        'o1',
        ObservationPayload(
          accountId: cash.id,
          target: baht(9000),
          kind: ObservationKind.reconciliation,
          effectiveDate: on(6, 29),
          reason: 'r',
        ),
      );
      for (final (id, a, date) in [
        ('next-day', cash, on(6, 30)),
        ('other-account', bank, on(6, 29)),
        ('earlier-day', cash, on(6, 28)),
      ]) {
        expect(
          submit(
            accounts,
            history,
            id,
            entryOf(RoutineEntryType.expense, a, baht(5), date),
          ),
          isA<PlannedRevisions>(),
          reason: id,
        );
      }
    });

    test('N4 a backfilled transfer into a later opening can confirm the '
        'opening includes it', () {
      final fund = account('fund', type: 'investment');
      final accounts = [cash, fund];
      final history = [
        opening(cash, baht(10000)),
        opening(fund, baht(125000), date: on(6, 10)),
      ];
      TransferPayload dca({required bool confirm}) => TransferPayload(
        source: TrackedEndpoint(cash.id),
        destination: TrackedEndpoint(fund.id),
        sourceAmount: baht(5000),
        effectiveDate: on(6, 5),
        confirmRebaseAccounts: confirm ? {fund.id} : const {},
      );
      expect(
        reviewIssues(submit(accounts, history, 't', dca(confirm: false))),
        [
          const ReviewIssue(ReviewIssueCode.beforeOpening, [
            'fund',
            'open-fund',
          ]),
        ],
      );
      final posted = accept(accounts, history, 't', dca(confirm: true));
      expect(balanceOn(accounts, posted, fund, day(6, 10)), baht(125000));
      expect(balanceOn(accounts, posted, cash, day(6, 10)), baht(5000));
      final replay = LedgerReplay.run(accounts: accounts, revisions: posted);
      expect(replay.absorbed.map((a) => (a.operationId.value, a.amount)), [
        ('t', baht(5000)),
      ]);
    });

    test('N5 pre-opening history stays visible before the opening date', () {
      final accounts = [cash];
      final history = [
        op('e', on(2, 10), [move(cash, -100, MovementRole.expense)]),
        opening(cash, baht(1000), date: on(3, 1)),
      ];
      final observed = accept(
        accounts,
        history,
        'o',
        ObservationPayload(
          accountId: cash.id,
          target: baht(500),
          kind: ObservationKind.valuation,
          effectiveDate: on(2, 1),
        ),
      );
      expect(balanceOn(accounts, observed, cash, day(2, 15)), baht(400));
      expect(balanceOn(accounts, observed, cash, day(3, 1)), baht(1000));
      final replay = LedgerReplay.run(accounts: accounts, revisions: observed);
      expect(replay.absorbed.map((a) => a.operationId.value), ['e']);
    });
  });

  group('third review', () {
    test('R2 the preview lists movements newly absorbed or released by '
        'moving an opening', () {
      final accounts = [cash];
      var history = accept(
        accounts,
        const [],
        'open',
        OpeningPayload(
          accountId: cash.id,
          amount: baht(1000),
          effectiveDate: on(1, 1),
        ),
      );
      history = accept(
        accounts,
        history,
        'e',
        entryOf(RoutineEntryType.expense, cash, baht(200), on(2, 1)),
      );
      CorrectionPreview moveOpening(
        List<OperationRevision> h,
        int base,
        EffectiveDate date,
      ) => previewCorrection(
        command: command(
          'move-$base',
          ReviseOperationPayload(
            operationId: const OperationId('open'),
            baseRevision: base,
            reason: 'Opening date was wrong',
            replacement: OpeningPayload(
              accountId: cash.id,
              amount: baht(1000),
              effectiveDate: date,
            ),
          ),
        ),
        context: context(accounts, h),
      );
      final later = moveOpening(history, 1, on(3, 1));
      expect(later.canSubmit, isTrue);
      expect(later.newlyAbsorbed.map((a) => (a.operationId.value, a.amount)), [
        ('e', baht(-200)),
      ]);
      expect(later.released, isEmpty);

      final moved = [...history, ...planned(later.plan)];
      final back = moveOpening(moved, 2, on(1, 1));
      expect(back.newlyAbsorbed, isEmpty);
      expect(back.released.map((a) => a.operationId.value), ['e']);
    });

    test('R3 opening coverage may list only movements of that account or '
        'pending IDs', () {
      final bank = account('bank');
      final accounts = [cash, bank];
      var history = <OperationRevision>[opening(bank, baht(100))];
      history = accept(
        accounts,
        history,
        'obs',
        ObservationPayload(
          accountId: bank.id,
          target: baht(100),
          kind: ObservationKind.valuation,
          effectiveDate: on(3, 1),
        ),
      );
      history = accept(
        accounts,
        history,
        'bank-fee',
        entryOf(RoutineEntryType.expense, bank, baht(1), on(3, 2)),
      );
      for (final id in ['obs', 'bank-fee', 'open-bank']) {
        expect(
          fieldErrors(
            submit(
              accounts,
              history,
              'open',
              OpeningPayload(
                accountId: cash.id,
                amount: baht(1000),
                effectiveDate: on(3, 1),
                coverage: ObservationCoverage(included: [OperationId(id)]),
              ),
            ),
          ),
          [const FieldError('coverage', FieldErrorCode.invalidLink)],
          reason: id,
        );
      }
      expect(
        submit(
          accounts,
          history,
          'open',
          OpeningPayload(
            accountId: cash.id,
            amount: baht(1000),
            effectiveDate: on(3, 1),
            coverage: ObservationCoverage(
              excluded: [const OperationId('pending-command')],
            ),
          ),
        ),
        isA<PlannedRevisions>(),
      );
    });

    test('R4 confirmRebase applies only to the named accounts', () {
      final fund = account('fund', type: 'investment');
      final accounts = [cash, fund];
      final history = [
        opening(cash, baht(10000), date: on(6, 10)),
        opening(fund, baht(125000), date: on(6, 10)),
      ];
      final plan = submit(
        accounts,
        history,
        't',
        TransferPayload(
          source: TrackedEndpoint(cash.id),
          destination: TrackedEndpoint(fund.id),
          sourceAmount: baht(5000),
          fee: baht(10),
          effectiveDate: on(6, 5),
          confirmRebaseAccounts: {fund.id},
        ),
      );
      expect(reviewIssues(plan), [
        const ReviewIssue(ReviewIssueCode.beforeOpening, ['cash', 'open-cash']),
      ]);
      final a = command(
        'x',
        TransferPayload(
          source: TrackedEndpoint(cash.id),
          destination: TrackedEndpoint(fund.id),
          sourceAmount: baht(1),
          effectiveDate: on(6, 5),
          confirmRebaseAccounts: {fund.id},
        ),
      );
      final b = command(
        'x',
        TransferPayload(
          source: TrackedEndpoint(cash.id),
          destination: TrackedEndpoint(fund.id),
          sourceAmount: baht(1),
          effectiveDate: on(6, 5),
          confirmRebaseAccounts: {fund.id, cash.id},
        ),
      );
      expect(a.payloadDigest, isNot(b.payloadDigest));
    });
  });
}
