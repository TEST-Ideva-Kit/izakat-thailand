// T012: absolute observations, coverage and deterministic replay.
// Synthetic fixtures only; observations are bookkeeping, not market data.
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/money/money.dart';
import 'package:mobile/core/time/effective_date.dart';
import 'package:mobile/features/ledger/domain/accounts.dart';
import 'package:mobile/features/ledger/domain/aggregation.dart';
import 'package:mobile/features/ledger/domain/entries.dart';
import 'package:mobile/features/ledger/domain/ledger_command.dart';
import 'package:mobile/features/ledger/domain/ledger_models.dart';
import 'package:mobile/features/ledger/domain/observations.dart';
import 'package:mobile/features/ledger/domain/replay.dart';
import 'package:mobile/features/ledger/domain/transfers.dart';

import '../fixtures/ledger_cases.dart';

void main() {
  final cash = account('cash', type: 'cash');
  final fund = account('fund', type: 'investment');
  final savings = account('savings');
  final accounts = [cash, fund, savings];
  final openings = [opening(cash, baht(340000)), opening(fund, baht(100000))];

  OperationRevision transferOp(
    String id,
    EffectiveDate date,
    Account from,
    Account to,
    int whole, {
    int revision = 1,
    int? fee,
  }) {
    final payload = TransferPayload(
      source: TrackedEndpoint(from.id),
      destination: TrackedEndpoint(to.id),
      sourceAmount: baht(whole),
      fee: fee == null ? null : baht(fee),
      effectiveDate: date,
    );
    return plannedOne(
      buildTransferRevision(
        payload,
        context(accounts, openings),
        RevisionTarget(
          operationId: OperationId(id),
          commandId: CommandId('cmd-$id-$revision'),
          revision: revision,
          reason: revision > 1 ? 'Corrected amount' : null,
        ),
      ),
    );
  }

  ObservationPayload observe(
    Account a,
    int whole, {
    EffectiveDate? date,
    List<String> included = const [],
    List<String> excluded = const [],
    String? prior,
    ObservationKind kind = ObservationKind.valuation,
    String? reason,
  }) => ObservationPayload(
    accountId: a.id,
    target: baht(whole),
    kind: kind,
    effectiveDate: date ?? on(2, 10),
    coverage: ObservationCoverage(
      included: [for (final id in included) OperationId(id)],
      excluded: [for (final id in excluded) OperationId(id)],
      priorObservation: prior == null ? null : OperationId(prior),
    ),
    reason: reason,
  );

  CommandPlan planObs(
    String id,
    ObservationPayload payload,
    List<OperationRevision> history,
  ) => planObservation(command(id, payload), context(accounts, history));

  LedgerReplay replayOf(List<OperationRevision> history) =>
      LedgerReplay.run(accounts: accounts, revisions: history);

  Money at_(List<OperationRevision> history, Account a, CalendarDate d) =>
      knownAmount(replayOf(history).balanceAt(a.id, d));

  group('ACC-06 absolute targets', () {
    final dca = transferOp('dca', on(2, 1), cash, fund, 10000);
    final history = [...openings, dca];

    test('100,000 + covered 10,000 with target 115,000 derives +5,000', () {
      final obs = plannedOne(planObs('obs', observe(fund, 115000), history));
      expect(obs.type, EntryType.valuation);
      expect(obs.movements, isEmpty, reason: 'the target is not a deposit');
      expect(obs.observation!.target, baht(115000));
      final all = [...history, obs];
      final replay = replayOf(all);
      final adjustment = replay.adjustmentFor(const OperationId('obs'))!;
      expect(adjustment.coveredBalance, baht(110000));
      expect(adjustment.delta, baht(5000));
      expect(adjustment.resolved, isTrue);
      expect(knownAmount(replay.balanceAt(fund.id, day(2, 10))), baht(115000));
      expect(knownAmount(replay.balanceAt(fund.id, day(2, 5))), baht(110000));
      final summary = cashFlow(
        revisions: all,
        groups: const [],
        aggregationRevisions: const [],
        from: day(1, 1),
        to: day(12, 31),
      );
      expect(summary.income, isEmpty, reason: 'no cash-income label');
    });

    test(
      'correcting the transfer to 8,000 yields +7,000; target unchanged',
      () {
        final obs = plannedOne(planObs('obs', observe(fund, 115000), history));
        final corrected = transferOp(
          'dca',
          on(2, 1),
          cash,
          fund,
          8000,
          revision: 2,
        );
        final all = [...history, obs, corrected];
        final replay = replayOf(all);
        final adjustment = replay.adjustmentFor(const OperationId('obs'))!;
        expect(adjustment.target, baht(115000));
        expect(adjustment.coveredBalance, baht(108000));
        expect(adjustment.delta, baht(7000));
        expect(
          knownAmount(replay.balanceAt(fund.id, day(2, 10))),
          baht(115000),
        );
        expect(knownAmount(replay.balanceAt(fund.id, day(2, 5))), baht(108000));
        expect(
          knownAmount(replay.balanceAt(cash.id, day(2, 10))),
          baht(332000),
        );
      },
    );

    test('Story 4.1: 125,000 then target 128,000 incl. DCA is +3,000', () {
      final base = [opening(cash, baht(340000)), opening(fund, baht(120000))];
      final sameDay = transferOp('dca', on(3, 1), cash, fund, 5000);
      final obs = plannedOne(
        planObs(
          'obs',
          observe(fund, 128000, date: on(3, 1), included: ['dca']),
          [...base, sameDay],
        ),
      );
      final replay = replayOf([...base, sameDay, obs]);
      expect(replay.adjustmentFor(obs.operationId)!.delta, baht(3000));
      expect(knownAmount(replay.balanceAt(fund.id, day(3, 1))), baht(128000));
    });

    test('a deliberate zero target differs from an unknown value', () {
      final zero = plannedOne(planObs('zero', observe(savings, 0), history));
      final replay = replayOf([...history, zero]);
      expect(knownAmount(replay.balanceAt(savings.id, day(2, 10))), baht(0));
      expect(replay.balanceAt(savings.id, day(2, 9)), isA<UnknownBalance>());
      expect(
        replay.adjustmentFor(zero.operationId)!.delta,
        isNull,
        reason: 'no earlier balance: the observation is an anchor',
      );
    });

    test('observation inputs are validated; reconciliation needs a reason', () {
      expect(fieldErrors(planObs('neg', observe(fund, -1), history)), [
        const FieldError('target', FieldErrorCode.mustBeNonNegative),
      ]);
      expect(
        fieldErrors(
          planObs(
            'rec',
            observe(fund, 1, kind: ObservationKind.reconciliation),
            history,
          ),
        ),
        [const FieldError('reason', FieldErrorCode.required)],
      );
      final reconciled = plannedOne(
        planObs(
          'rec',
          observe(
            fund,
            111000,
            kind: ObservationKind.reconciliation,
            reason: 'Statement balance',
          ),
          history,
        ),
      );
      expect(reconciled.type, EntryType.reconciliation);
      expect(reconciled.reason, 'Statement balance');
      expect(
        issueCodes(
          planObservation(
            command('future', observe(fund, 1, date: on(7, 1))),
            context(accounts, history, today: day(6, 30)),
          ),
        ),
        [ReviewIssueCode.futureDate],
      );
    });

    test('a reconciliation adjustment does not prove earlier balances', () {
      final obs = plannedOne(planObs('obs', observe(savings, 5000), history));
      final replay = replayOf([...history, obs]);
      expect(replay.balanceAt(savings.id, day(2, 1)), isA<UnknownBalance>());
    });
  });

  group('same-day coverage', () {
    final dca = transferOp('dca', on(2, 10), cash, fund, 10000);
    final history = [...openings, dca];

    test('unlisted same-day movements keep the observation a draft', () {
      expect(reviewIssues(planObs('obs', observe(fund, 115000), history)), [
        const ReviewIssue(ReviewIssueCode.unresolvedCoverage, ['obs', 'dca']),
      ]);
    });

    test('included and excluded movements land on the stated side', () {
      final included = plannedOne(
        planObs('obs', observe(fund, 115000, included: ['dca']), history),
      );
      final inReplay = replayOf([...history, included]);
      expect(inReplay.adjustmentFor(included.operationId)!.delta, baht(5000));
      expect(
        knownAmount(inReplay.balanceAt(fund.id, day(2, 10))),
        baht(115000),
      );

      final excluded = plannedOne(
        planObs('obs', observe(fund, 115000, excluded: ['dca']), history),
      );
      final exReplay = replayOf([...history, excluded]);
      expect(exReplay.adjustmentFor(excluded.operationId)!.delta, baht(15000));
      expect(
        knownAmount(exReplay.balanceAt(fund.id, day(2, 10))),
        baht(125000),
      );
    });

    test('known instants order same-day items without listing', () {
      final before = transferOp('t9', at(2, 10, 9), cash, fund, 1000);
      final after = transferOp('t17', at(2, 10, 17), cash, fund, 2000);
      final obs = plannedOne(
        planObs('obs', observe(fund, 101500, date: at(2, 10, 12)), [
          ...openings,
          before,
          after,
        ]),
      );
      final replay = replayOf([...openings, before, after, obs]);
      expect(replay.adjustmentFor(obs.operationId)!.delta, baht(500));
      expect(knownAmount(replay.balanceAt(fund.id, day(2, 10))), baht(103500));
    });

    test('a transfer is one indivisible node: fee and principal together', () {
      final withFee = transferOp('t', on(2, 10), cash, fund, 10000, fee: 25);
      final obs = plannedOne(
        planObs('obs-cash', observe(cash, 329975, included: ['t']), [
          ...openings,
          withFee,
        ]),
      );
      final replay = replayOf([...openings, withFee, obs]);
      final adjustment = replay.adjustmentFor(obs.operationId)!;
      expect(adjustment.coveredBalance, baht(329975));
      expect(adjustment.delta, baht(0));
    });

    test('backdated same-day movements need explicit coverage; stored '
        'conflicts are never placed on one side', () {
      final obs = plannedOne(
        planObs('obs', observe(fund, 115000, included: ['dca']), history),
      );
      final confirmed = [...history, obs];
      final late = transferOp('late', on(2, 10), cash, fund, 500);
      final ctx = context(accounts, confirmed);
      expect(reviewIssues(admit(PlannedRevisions([late]), ctx)), [
        const ReviewIssue(ReviewIssueCode.unresolvedCoverage, ['obs', 'late']),
      ], reason: 'coverage must be made explicit before posting');
      // Stored history in that state (e.g. after a coverage-changing void)
      // stays unresolved rather than guessed.
      final replay = replayOf([...confirmed, late]);
      expect(replay.issues, [
        const ReviewIssue(ReviewIssueCode.unresolvedCoverage, ['obs', 'late']),
      ]);
      expect(replay.adjustmentFor(obs.operationId)!.resolved, isFalse);
      expect(replay.adjustmentFor(obs.operationId)!.delta, isNull);
      expect(
        replay.balanceAt(fund.id, day(2, 10)),
        isA<UnknownBalance>().having(
          (u) => u.reason,
          'reason',
          UnknownBalanceReason.unresolvedCoverage,
        ),
      );
      expect(
        knownAmount(replay.balanceAt(fund.id, day(2, 9))),
        baht(100000),
        reason: 'earlier confirmed values remain',
      );

      // A newer resolved observation establishes later balances only.
      final march = plannedOne(
        planObs('march', observe(fund, 130000, date: on(3, 1)), [
          ...confirmed,
          late,
        ]),
      );
      final cured = replayOf([...confirmed, late, march]);
      expect(knownAmount(cured.balanceAt(fund.id, day(3, 1))), baht(130000));
      expect(
        cured.balanceAt(fund.id, day(2, 20)),
        isA<UnknownBalance>(),
        reason: 'later observations do not cure earlier gaps',
      );
      expect(cured.adjustmentFor(march.operationId)!.delta, isNull);
    });

    test('multiple same-day observations need an explicit order', () {
      final first = plannedOne(
        planObs('first', observe(fund, 112000, included: ['dca']), history),
      );
      final withFirst = [...history, first];
      expect(
        reviewIssues(
          planObs(
            'second',
            observe(fund, 113000, included: ['dca']),
            withFirst,
          ),
        ),
        [
          const ReviewIssue(ReviewIssueCode.unresolvedCoverage, [
            'second',
            'first',
          ]),
        ],
      );
      final second = plannedOne(
        planObs(
          'second',
          observe(fund, 113000, included: ['dca'], prior: 'first'),
          withFirst,
        ),
      );
      final replay = replayOf([...withFirst, second]);
      expect(replay.adjustmentFor(first.operationId)!.delta, baht(2000));
      expect(
        replay.adjustmentFor(second.operationId)!.coveredBalance,
        baht(112000),
      );
      expect(replay.adjustmentFor(second.operationId)!.delta, baht(1000));
      expect(knownAmount(replay.balanceAt(fund.id, day(2, 10))), baht(113000));
    });
  });

  group('cycles and time contradictions', () {
    test('coverage claims that form a cycle are rejected', () {
      final t1 = transferOp('t1', on(2, 10), cash, fund, 1000);
      final t2 = transferOp('t2', on(2, 10), fund, cash, 300);
      final base = [...openings, t1, t2];
      // Cash says t2 < obsCash < t1; fund says t1 < obsFund < t2.
      final obsCash = plannedOne(
        planObs(
          'obs-cash',
          observe(cash, 340300, included: ['t2'], excluded: ['t1']),
          base,
        ),
      );
      final cyclic = planObs(
        'obs-fund',
        observe(fund, 101000, included: ['t1'], excluded: ['t2']),
        [...base, obsCash],
      );
      expect(issueCodes(cyclic), [ReviewIssueCode.coverageCycle]);
      expect(reviewIssues(cyclic).single.subjects, [
        'obs-cash',
        'obs-fund',
        't1',
        't2',
      ]);
    });

    test('coverage that contradicts dates or instants is rejected', () {
      final next = transferOp('next', on(2, 11), cash, fund, 1);
      final prev = transferOp('prev', on(2, 9), cash, fund, 1);
      final late = transferOp('late', at(2, 10, 11), cash, fund, 1);
      final base = [...openings, next, prev, late];
      List<ReviewIssue> issues(ObservationPayload p) =>
          reviewIssues(planObs('obs', p, base));
      expect(
        issues(observe(fund, 1, date: at(2, 10, 12), included: ['next'])),
        [
          const ReviewIssue(ReviewIssueCode.coverageContradiction, [
            'obs',
            'next',
          ]),
        ],
      );
      expect(
        issues(observe(fund, 1, date: at(2, 10, 12), excluded: ['prev'])),
        [
          const ReviewIssue(ReviewIssueCode.coverageContradiction, [
            'obs',
            'prev',
          ]),
        ],
      );
      expect(
        issues(observe(fund, 1, date: at(2, 10, 10), included: ['late'])),
        [
          const ReviewIssue(ReviewIssueCode.coverageContradiction, [
            'obs',
            'late',
          ]),
        ],
      );
      expect(
        issues(
          observe(
            fund,
            1,
            date: on(2, 10),
            included: ['late'],
            excluded: ['late'],
          ),
        ),
        [
          const ReviewIssue(ReviewIssueCode.coverageContradiction, [
            'obs',
            'late',
          ]),
        ],
      );
    });
  });

  group('negative balances and chronology', () {
    final lean = [opening(cash, baht(100)), opening(fund, baht(0))];

    CommandPlan post(
      String id,
      RoutineEntryType type,
      int whole,
      List<OperationRevision> history, {
      EffectiveDate? date,
    }) {
      final ctx = context(accounts, history);
      return admit(
        planEntry(
          command(
            id,
            EntryPayload(
              type: type,
              accountId: cash.id,
              amount: baht(whole),
              effectiveDate: date ?? on(2, 1),
            ),
          ),
          ctx,
        ),
        ctx,
      );
    }

    test('a known negative stays pending and confirmed state is intact', () {
      final result = post('big', RoutineEntryType.expense, 150, lean);
      expect(reviewIssues(result), [
        const ReviewIssue(ReviewIssueCode.negativeBalance, [
          'cash',
          '2026-02-01',
        ]),
      ]);
      expect(at_(lean, cash, day(2, 1)), baht(100));
      expect(lean, hasLength(2), reason: 'nothing was written');
    });

    test('ID order cannot manufacture an overdraft', () {
      for (final (expenseId, incomeId) in [
        ('a-out', 'b-in'),
        ('z-out', 'b-in'),
      ]) {
        final income = plannedOne(
          planEntry(
            command(
              incomeId,
              EntryPayload(
                type: RoutineEntryType.income,
                accountId: cash.id,
                amount: baht(100),
                effectiveDate: on(2, 1),
              ),
            ),
            context(accounts, lean),
          ),
        );
        final withIncome = [...lean, income];
        final result = post(
          expenseId,
          RoutineEntryType.expense,
          150,
          withIncome,
        );
        // Closing 50 is fine; only the unknown intraday order is in doubt.
        expect(reviewIssues(result), [
          const ReviewIssue(ReviewIssueCode.chronologyUncertain, [
            'cash',
            '2026-02-01',
          ]),
        ], reason: expenseId);
      }
    });

    test('confirmed instants settle same-day order both ways', () {
      OperationRevision incomeAt(EffectiveDate date) => plannedOne(
        planEntry(
          command(
            'in',
            EntryPayload(
              type: RoutineEntryType.income,
              accountId: cash.id,
              amount: baht(100),
              effectiveDate: date,
            ),
          ),
          context(accounts, lean),
        ),
      );
      final early = [...lean, incomeAt(at(2, 1, 9))];
      expect(
        post('out', RoutineEntryType.expense, 150, early, date: at(2, 1, 10)),
        isA<PlannedRevisions>(),
      );
      final late = [...lean, incomeAt(at(2, 1, 11))];
      expect(
        issueCodes(
          post('out', RoutineEntryType.expense, 150, late, date: at(2, 1, 10)),
        ),
        [ReviewIssueCode.negativeBalance],
      );
    });

    test('other accounts stay usable beside an existing review item', () {
      final broken = [
        ...lean,
        op('legacy', on(1, 15), [move(fund, -10, MovementRole.expense)]),
      ];
      expect(replayOf(broken).issues, [
        const ReviewIssue(ReviewIssueCode.negativeBalance, [
          'fund',
          '2026-01-15',
        ]),
      ]);
      expect(
        post('ok', RoutineEntryType.expense, 50, broken),
        isA<PlannedRevisions>(),
      );
    });

    test('a negative covered history before an observation is reported', () {
      final history = [
        ...lean,
        op('spend', on(2, 1), [move(cash, -150, MovementRole.expense)]),
      ];
      final obs = plannedOne(
        planObs('obs', observe(cash, 0, date: on(2, 5)), history),
      );
      final replay = replayOf([...history, obs]);
      expect(
        replay.issues,
        contains(
          const ReviewIssue(ReviewIssueCode.negativeBalance, [
            'cash',
            '2026-02-01',
          ]),
        ),
      );
      expect(knownAmount(replay.balanceAt(cash.id, day(2, 5))), baht(0));
    });
  });

  group('deterministic replay', () {
    test('input order never changes balances, adjustments or issues', () {
      final dca = transferOp('dca', on(2, 10), cash, fund, 10000);
      final late = transferOp('late', on(2, 10), cash, fund, 500);
      final obs = plannedOne(
        planObs('obs', observe(fund, 115000, included: ['dca']), [
          ...openings,
          dca,
        ]),
      );
      final history = [...openings, dca, obs, late];
      final reference = replayOf(history);
      for (final permutation in [
        history.reversed.toList(),
        [late, obs, ...openings, dca],
        [dca, late, ...openings.reversed, obs],
      ]) {
        final other = replayOf(permutation);
        expect(other.issues, reference.issues);
        for (final a in accounts) {
          for (final d in [day(2, 9), day(2, 10), day(3, 1)]) {
            final x = other.balanceAt(a.id, d);
            final y = reference.balanceAt(a.id, d);
            expect(x.runtimeType, y.runtimeType);
            if (x is KnownBalance && y is KnownBalance) {
              expect(x.amount, y.amount);
              expect(x.contributors, y.contributors);
            }
          }
        }
      }
    });

    test('aggregates use observation-anchored balances and explain gaps', () {
      final dca = transferOp('dca', on(2, 1), cash, fund, 10000);
      final obs = plannedOne(
        planObs('obs', observe(fund, 115000), [...openings, dca]),
      );
      final history = [...openings, dca, obs];
      final replay = replayOf(history);
      AggregateView view(LedgerReplay r, List<OperationRevision> h) =>
          aggregate(
            accounts: [cash, fund],
            revisions: currentRevisions(h),
            selections: const {},
            groups: const [],
            aggregationRevisions: const [],
            asOf: day(2, 28),
            balanceOf: r.balanceOf,
          );
      expect(view(replay, history).recordedWealth, {'THB': baht(445000)});

      final obs2 = plannedOne(
        planObs('obs2', observe(fund, 120000, date: on(2, 15)), history),
      );
      final late = transferOp('late', on(2, 15), cash, fund, 500);
      final broken = [...history, obs2, late];
      final result = view(replayOf(broken), broken);
      expect(result.wealthComplete, isFalse);
      expect(result.wealthIssues, [
        const ReviewIssue(ReviewIssueCode.unresolvedCoverage, ['fund']),
      ]);
      expect(result.recordedWealth, {
        'THB': baht(329500),
      }, reason: 'only the known cash balance; fund is unresolved');
    });
  });

  group('untracked resolution by observation (T011)', () {
    test('a later confirmed observation covers the linked transfer', () {
      final out = plannedOne(
        planTransfer(
          command(
            'out',
            TransferPayload(
              source: TrackedEndpoint(cash.id),
              destination: const UntrackedEndpoint('Other bank'),
              sourceAmount: baht(5000),
              effectiveDate: on(3, 10),
            ),
          ),
          context(accounts, openings),
        ),
      );
      final obs = plannedOne(
        planObs('obs', observe(savings, 7000, date: on(3, 20)), [
          ...openings,
          out,
        ]),
      );
      final history = [...openings, out, obs];
      final linked = planned(
        planResolveTransfer(
          command(
            'link',
            ResolveTransferPayload(
              operationId: const OperationId('out'),
              baseRevision: 1,
              accountId: savings.id,
              reason: 'Other bank is savings',
            ),
          ),
          context(accounts, history),
        ),
      );
      expect(linked.map((r) => r.revisionToken), ['out@2']);
      final replay = replayOf([...history, ...linked]);
      expect(
        knownAmount(replay.balanceAt(savings.id, day(3, 20))),
        baht(7000),
        reason: 'covered, not added on top of the target',
      );
      expect(replay.balanceAt(savings.id, day(3, 15)), isA<UnknownBalance>());
    });

    test('an observation before the transfer does not cover it', () {
      final out = plannedOne(
        planTransfer(
          command(
            'out',
            TransferPayload(
              source: TrackedEndpoint(cash.id),
              destination: const UntrackedEndpoint('Other bank'),
              sourceAmount: baht(5000),
              effectiveDate: on(3, 10),
            ),
          ),
          context(accounts, openings),
        ),
      );
      final obs = plannedOne(
        planObs('obs', observe(savings, 7000, date: on(3, 1)), [
          ...openings,
          out,
        ]),
      );
      expect(
        issueCodes(
          planResolveTransfer(
            command(
              'link',
              ResolveTransferPayload(
                operationId: const OperationId('out'),
                baseRevision: 1,
                accountId: savings.id,
                reason: 'Other bank is savings',
              ),
            ),
            context(accounts, [...openings, out, obs]),
          ),
        ),
        [ReviewIssueCode.transferResolutionPending],
      );
    });
  });
}
