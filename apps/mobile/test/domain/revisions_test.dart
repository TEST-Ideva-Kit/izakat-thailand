// T014: revisions, correction preview and dependent invalidation.
// Synthetic fixtures only.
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
import 'package:mobile/features/ledger/domain/revisions.dart';
import 'package:mobile/features/ledger/domain/selections.dart';
import 'package:mobile/features/ledger/domain/transfers.dart';

import '../fixtures/ledger_cases.dart';

void main() {
  final cash = account('cash', type: 'cash');
  final fund = account('fund', type: 'investment');
  final savings = account('savings');
  final accounts = [cash, fund, savings];
  final openings = [
    opening(cash, baht(40000)),
    opening(fund, baht(100000)),
    opening(savings, baht(20000)),
  ];
  final today = day(6, 30);

  EntryPayload expense(int whole, {EffectiveDate? date, Account? from}) =>
      EntryPayload(
        type: RoutineEntryType.expense,
        accountId: (from ?? cash).id,
        amount: baht(whole),
        effectiveDate: date ?? on(2, 10),
      );

  /// Plans [payload] as a new command and returns the history with it.
  List<OperationRevision> post(
    List<OperationRevision> history,
    String id,
    CommandPayload payload,
  ) {
    final ctx = context(accounts, history, today: today);
    final cmd = command(id, payload);
    final plan = switch (payload) {
      EntryPayload() => planEntry(cmd, ctx),
      TransferPayload() => planTransfer(cmd, ctx),
      ObservationPayload() => planObservation(cmd, ctx),
      _ => fail('unexpected payload'),
    };
    return [...history, ...planned(admit(plan, ctx))];
  }

  CommandPlan revise(
    List<OperationRevision> history,
    String id,
    CommandPayload payload,
  ) {
    final ctx = context(accounts, history, today: today);
    return admit(planRevision(command(id, payload), ctx), ctx);
  }

  Money cashAt(List<OperationRevision> history, CalendarDate d) => knownAmount(
    LedgerReplay.run(
      accounts: accounts,
      revisions: history,
    ).balanceAt(cash.id, d),
  );

  CashFlowSummary flow(List<OperationRevision> history) => cashFlow(
    revisions: currentRevisions(history),
    groups: const [],
    aggregationRevisions: const [],
    from: day(1, 1),
    to: day(12, 31),
  );

  final withExpense = post(openings, 'buy', expense(1000));
  const buy = OperationId('buy');

  group('correction, void and actual reversal are distinct', () {
    test('a correction replaces the active details and keeps the original', () {
      final original = withExpense.last;
      final correction = plannedOne(
        revise(
          withExpense,
          'fix',
          ReviseOperationPayload(
            operationId: buy,
            baseRevision: 1,
            reason: 'Receipt said 800',
            replacement: expense(800),
          ),
        ),
      );
      expect(correction.operationId, buy);
      expect(correction.revision, 2);
      expect(correction.parentRevision, 1);
      expect(correction.commandId, const CommandId('fix'));
      expect(correction.reason, 'Receipt said 800');
      expect(correction.recordedAtUtc, auditTime);
      final history = [...withExpense, correction];
      expect(cashAt(history, day(2, 10)), baht(39200));
      expect(flow(history).expense, {'THB': baht(800)});
      expect(auditTrail(buy, history), [original, correction]);
      expect(original.movements, [
        move(cash, -1000, MovementRole.expense),
      ], reason: 'the original is immutable');
    });

    test('a void is an auditable revision with no balance effect', () {
      final voided = plannedOne(
        revise(
          withExpense,
          'void',
          VoidOperationPayload(
            operationId: buy,
            baseRevision: 1,
            reason: 'Duplicate of a cash slip',
          ),
        ),
      );
      expect(voided.state, RecordState.voided);
      expect(voided.reason, 'Duplicate of a cash slip');
      expect(
        voided.movements,
        withExpense.last.movements,
        reason: 'what was voided stays visible',
      );
      final history = [...withExpense, voided];
      expect(cashAt(history, day(2, 10)), baht(40000));
      expect(flow(history).expense, isEmpty);
      expect(auditTrail(buy, history).map((r) => r.state), [
        RecordState.confirmed,
        RecordState.voided,
      ]);
    });

    test('an actual reversal is a new dated event; the original stays', () {
      final history = post(
        withExpense,
        'rev',
        EntryPayload(
          type: RoutineEntryType.reversal,
          accountId: cash.id,
          amount: baht(1000),
          effectiveDate: on(2, 20),
          linkedOperationId: buy,
        ),
      );
      expect(auditTrail(buy, history), hasLength(1));
      expect(cashAt(history, day(2, 15)), baht(39000));
      expect(cashAt(history, day(2, 20)), baht(40000));
      final summary = flow(history);
      expect(summary.expense, {'THB': baht(1000)});
      expect(summary.expenseReversals, {'THB': baht(1000)});
    });

    test('a backdated correction records its new effective date', () {
      final correction = plannedOne(
        revise(
          withExpense,
          'backdate',
          ReviseOperationPayload(
            operationId: buy,
            baseRevision: 1,
            reason: 'Paid in January',
            replacement: expense(1000, date: on(1, 20)),
          ),
        ),
      );
      final history = [...withExpense, correction];
      expect(withExpense.last.effectiveDate.date, day(2, 10));
      expect(correction.effectiveDate.date, day(1, 20));
      expect(cashAt(history, day(1, 25)), baht(39000));
      expect(cashAt(withExpense, day(1, 25)), baht(40000));
    });

    test('revisions require the current base, a reason and the same kind', () {
      final stale = revise(
        withExpense,
        'stale',
        ReviseOperationPayload(
          operationId: buy,
          baseRevision: 0,
          reason: 'x',
          replacement: expense(1),
        ),
      );
      expect(
        (rejected(stale) as Conflict).reason,
        ConflictReason.staleRevision,
      );
      expect(
        fieldErrors(
          revise(
            withExpense,
            'no-reason',
            VoidOperationPayload(operationId: buy, baseRevision: 1, reason: ''),
          ),
        ),
        [const FieldError('reason', FieldErrorCode.required)],
      );
      expect(
        fieldErrors(
          revise(
            withExpense,
            'kind',
            ReviseOperationPayload(
              operationId: buy,
              baseRevision: 1,
              reason: 'x',
              replacement: TransferPayload(
                source: TrackedEndpoint(cash.id),
                destination: TrackedEndpoint(fund.id),
                sourceAmount: baht(1),
                effectiveDate: on(2, 10),
              ),
            ),
          ),
        ),
        [const FieldError('replacement', FieldErrorCode.notAllowedForMode)],
      );
      final voided = [
        ...withExpense,
        plannedOne(
          revise(
            withExpense,
            'void',
            VoidOperationPayload(
              operationId: buy,
              baseRevision: 1,
              reason: 'x',
            ),
          ),
        ),
      ];
      expect(
        fieldErrors(
          revise(
            voided,
            'again',
            VoidOperationPayload(
              operationId: buy,
              baseRevision: 2,
              reason: 'x',
            ),
          ),
        ),
        [const FieldError('operationId', FieldErrorCode.alreadyVoided)],
      );
      expect(
        fieldErrors(
          revise(
            withExpense,
            'missing',
            VoidOperationPayload(
              operationId: const OperationId('nope'),
              baseRevision: 1,
              reason: 'x',
            ),
          ),
        ),
        [const FieldError('operationId', FieldErrorCode.invalidLink)],
      );
    });

    test('a correction that would overdraw stays pending', () {
      expect(
        issueCodes(
          revise(
            withExpense,
            'too-big',
            ReviseOperationPayload(
              operationId: buy,
              baseRevision: 1,
              reason: 'Typo',
              replacement: expense(41000),
            ),
          ),
        ),
        [ReviewIssueCode.negativeBalance],
      );
    });
  });

  group('transfers and bundles stay atomic', () {
    final withDca = post(
      openings,
      'dca',
      TransferPayload(
        source: TrackedEndpoint(cash.id),
        destination: TrackedEndpoint(fund.id),
        sourceAmount: baht(5000),
        fee: baht(50),
        effectiveDate: on(3, 1),
      ),
    );

    test('correcting a transfer revises both legs and the fee together', () {
      final correction = plannedOne(
        revise(
          withDca,
          'fix-dca',
          ReviseOperationPayload(
            operationId: const OperationId('dca'),
            baseRevision: 1,
            reason: 'Amount was 4,000',
            replacement: TransferPayload(
              source: TrackedEndpoint(cash.id),
              destination: TrackedEndpoint(fund.id),
              sourceAmount: baht(4000),
              fee: baht(50),
              effectiveDate: on(3, 1),
            ),
          ),
        ),
      );
      expect(correction.movements, [
        move(cash, -4000, MovementRole.principal),
        move(fund, 4000, MovementRole.principal),
        move(cash, -50, MovementRole.fee),
      ]);
    });

    test('voiding a transfer removes both legs and its fee', () {
      final voided = plannedOne(
        revise(
          withDca,
          'void-dca',
          VoidOperationPayload(
            operationId: const OperationId('dca'),
            baseRevision: 1,
            reason: 'Never executed',
          ),
        ),
      );
      final history = [...withDca, voided];
      expect(cashAt(history, day(3, 31)), baht(40000));
      expect(flow(history).expense, isEmpty);
    });
  });

  group('dependent invalidation', () {
    final withRefund = post(
      withExpense,
      'refund',
      EntryPayload(
        type: RoutineEntryType.refund,
        accountId: cash.id,
        amount: baht(600),
        effectiveDate: on(2, 15),
        linkedOperationId: buy,
      ),
    );

    test('a linked original cannot be voided under its refunds', () {
      expect(
        reviewIssues(
          revise(
            withRefund,
            'void',
            VoidOperationPayload(
              operationId: buy,
              baseRevision: 1,
              reason: 'x',
            ),
          ),
        ),
        [
          const ReviewIssue(ReviewIssueCode.dependentRecords, ['refund']),
        ],
      );
    });

    test('a correction may not shrink an original below its refunds', () {
      expect(
        reviewIssues(
          revise(
            withRefund,
            'shrink',
            ReviseOperationPayload(
              operationId: buy,
              baseRevision: 1,
              reason: 'x',
              replacement: expense(500),
            ),
          ),
        ),
        [
          const ReviewIssue(ReviewIssueCode.dependentRecords, ['refund']),
        ],
      );
      expect(
        reviewIssues(
          revise(
            withRefund,
            'later',
            ReviseOperationPayload(
              operationId: buy,
              baseRevision: 1,
              reason: 'x',
              replacement: expense(1000, date: on(2, 20)),
            ),
          ),
        ),
        [
          const ReviewIssue(ReviewIssueCode.dependentRecords, ['refund']),
        ],
      );
      expect(
        revise(
          withRefund,
          'ok',
          ReviseOperationPayload(
            operationId: buy,
            baseRevision: 1,
            reason: 'x',
            replacement: expense(600),
          ),
        ),
        isA<PlannedRevisions>(),
      );
    });

    test('a refund itself can be corrected within the remaining amount', () {
      final fixed = revise(
        withRefund,
        'fix-refund',
        ReviseOperationPayload(
          operationId: const OperationId('refund'),
          baseRevision: 1,
          reason: 'Was the full amount',
          replacement: EntryPayload(
            type: RoutineEntryType.refund,
            accountId: cash.id,
            amount: baht(1000),
            effectiveDate: on(2, 15),
            linkedOperationId: buy,
          ),
        ),
      );
      expect(plannedOne(fixed).movements, [
        move(cash, 1000, MovementRole.refund),
      ]);
    });
  });

  group('correction preview', () {
    final withDca = post(
      openings,
      'dca',
      TransferPayload(
        source: TrackedEndpoint(cash.id),
        destination: TrackedEndpoint(fund.id),
        sourceAmount: baht(10000),
        effectiveDate: on(2, 1),
      ),
    );
    final withObs = post(
      withDca,
      'obs',
      ObservationPayload(
        accountId: fund.id,
        target: baht(115000),
        kind: ObservationKind.valuation,
        effectiveDate: on(2, 10),
      ),
    );
    final history = post(withObs, 'buy', expense(200, date: on(3, 1)));

    final cashSelection = valid(
      confirmSelection(
        id: 'sel-cash',
        account: cash,
        effectiveDate: on(6, 1),
        mode: SelectionMode.specified,
        specifiedAmount: baht(10000),
        balance: LedgerReplay.run(
          accounts: accounts,
          revisions: history,
        ).balanceAt(cash.id, day(6, 1)),
        recordedAtUtc: auditTime,
      ),
    );
    final fundSelection = valid(
      confirmSelection(
        id: 'sel-fund',
        account: fund,
        effectiveDate: on(6, 1),
        mode: SelectionMode.specified,
        specifiedAmount: baht(50000),
        balance: LedgerReplay.run(
          accounts: accounts,
          revisions: history,
        ).balanceAt(fund.id, day(6, 1)),
        recordedAtUtc: auditTime,
      ),
    );
    final savingsSelection = valid(
      confirmSelection(
        id: 'sel-savings',
        account: savings,
        effectiveDate: on(6, 1),
        mode: SelectionMode.specified,
        specifiedAmount: baht(1000),
        balance: LedgerReplay.run(
          accounts: accounts,
          revisions: history,
        ).balanceAt(savings.id, day(6, 1)),
        recordedAtUtc: auditTime,
      ),
    );
    final selections = {
      cash.id: [cashSelection],
      fund.id: [fundSelection],
      savings.id: [savingsSelection],
    };

    CorrectionPreview preview(CommandPayload payload) => previewCorrection(
      command: command('preview', payload, revision: 4),
      context: context(accounts, history, today: today),
      selections: selections,
    );

    test('shows affected accounts, periods and changed adjustments', () {
      final result = preview(
        ReviseOperationPayload(
          operationId: const OperationId('dca'),
          baseRevision: 1,
          reason: 'Transfer was 8,000',
          replacement: TransferPayload(
            source: TrackedEndpoint(cash.id),
            destination: TrackedEndpoint(fund.id),
            sourceAmount: baht(8000),
            effectiveDate: on(2, 1),
          ),
        ),
      );
      expect(result.canSubmit, isTrue);
      expect(result.basedOn, LedgerRevision(4));
      expect(result.affectedDates, [day(2, 1)]);
      expect(result.affectedAccounts.map((a) => a.accountId), [
        cash.id,
        fund.id,
      ]);
      final cashEffect = result.affectedAccounts.first;
      expect(cashEffect.affectedFrom, day(2, 1));
      expect(cashEffect.affectedUntil, isNull);
      expect(knownAmount(cashEffect.before), baht(29800));
      expect(knownAmount(cashEffect.after), baht(31800));
      final fundEffect = result.affectedAccounts.last;
      expect(fundEffect.affectedFrom, day(2, 1));
      expect(
        fundEffect.affectedUntil,
        day(2, 10),
        reason: 'the observation anchors later balances',
      );
      expect(knownAmount(fundEffect.before), knownAmount(fundEffect.after));

      final change = result.adjustmentChanges.single;
      expect(change.observationId, const OperationId('obs'));
      expect(change.target, baht(115000));
      expect(change.before, baht(5000));
      expect(change.after, baht(7000));

      expect(result.invalidatedSelections, [
        'sel-cash',
      ], reason: 'targeted: fund stays anchored, savings is unrelated');
      expect(result.newIssues, isEmpty);
    });

    test('unrelated accounts are unchanged and not listed', () {
      final result = preview(
        ReviseOperationPayload(
          operationId: const OperationId('buy'),
          baseRevision: 1,
          reason: 'Was 300',
          replacement: expense(300, date: on(3, 1)),
        ),
      );
      expect(result.affectedAccounts.map((a) => a.accountId), [cash.id]);
      final replay = LedgerReplay.run(accounts: accounts, revisions: history);
      expect(knownAmount(replay.balanceAt(savings.id, today)), baht(20000));
      expect(result.adjustmentChanges, isEmpty);
      expect(result.invalidatedSelections, ['sel-cash']);
    });

    test('a preview never writes and reports rejection reasons', () {
      final before = [...history];
      final result = preview(
        VoidOperationPayload(
          operationId: const OperationId('open-cash'),
          baseRevision: 1,
          reason: 'Wrong opening',
        ),
      );
      expect(history, before);
      expect(result.canSubmit, isTrue);
      expect(
        result.affectedAccounts.single.after,
        isA<UnknownBalance>(),
        reason: 'without an opening the balance is unknown, never zero',
      );
      final rejectedPreview = preview(
        ReviseOperationPayload(
          operationId: const OperationId('buy'),
          baseRevision: 1,
          reason: 'Typo',
          replacement: expense(99999, date: on(3, 1)),
        ),
      );
      expect(rejectedPreview.canSubmit, isFalse);
      expect((rejectedPreview.plan as PlanRejected).result, isA<NeedsReview>());
      expect(rejectedPreview.affectedAccounts, isEmpty);
    });

    test('a backdated correction that breaks coverage asks for it first', () {
      final result = preview(
        ReviseOperationPayload(
          operationId: const OperationId('buy'),
          baseRevision: 1,
          reason: 'Same day as the valuation',
          replacement: expense(200, date: on(2, 10), from: fund),
        ),
      );
      expect(result.canSubmit, isFalse);
      expect(((result.plan as PlanRejected).result as NeedsReview).issues, [
        const ReviewIssue(ReviewIssueCode.unresolvedCoverage, ['obs', 'buy']),
      ]);
      expect(result.affectedAccounts, isEmpty);
    });
  });

  group('archive', () {
    test('archiving hides routine choices but keeps balance and history', () {
      final history = post(openings, 'sv', expense(100, from: savings));
      final archived = savings.archive();
      final all = [cash, fund, archived];
      expect(routineEntryAccounts(all), [cash, fund]);
      final view = aggregate(
        accounts: all,
        revisions: currentRevisions(history),
        selections: const {},
        groups: const [],
        aggregationRevisions: const [],
        asOf: today,
      );
      expect(view.recordedWealth['THB'], baht(159900));
      expect(view.countedAccounts, contains(savings.id));
      expect(auditTrail(const OperationId('sv'), history), hasLength(1));
      // History of the archived account stays correctable.
      final ctx = context(all, history, today: today);
      final fix = planRevision(
        command(
          'fix-sv',
          VoidOperationPayload(
            operationId: const OperationId('sv'),
            baseRevision: 1,
            reason: 'Belonged to cash',
          ),
        ),
        ctx,
      );
      final voided = plannedOne(fix);
      final after = aggregate(
        accounts: all,
        revisions: currentRevisions([...history, voided]),
        selections: const {},
        groups: const [],
        aggregationRevisions: const [],
        asOf: today,
      );
      expect(after.recordedWealth['THB'], baht(160000));
    });
  });
}
