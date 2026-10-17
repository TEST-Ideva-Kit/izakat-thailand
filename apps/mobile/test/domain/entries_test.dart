// T010: routine entries, refunds/reversals and draft templates. Synthetic
// THB fixtures only; bookkeeping totals, no Nisab/Hawl conclusion.
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/money/money.dart';
import 'package:mobile/core/time/effective_date.dart';
import 'package:mobile/features/ledger/domain/accounts.dart';
import 'package:mobile/features/ledger/domain/aggregation.dart';
import 'package:mobile/features/ledger/domain/entries.dart';
import 'package:mobile/features/ledger/domain/ledger_command.dart';
import 'package:mobile/features/ledger/domain/ledger_models.dart';
import 'package:mobile/features/ledger/domain/selections.dart';
import 'package:mobile/features/ledger/domain/templates.dart';

import '../fixtures/ledger_cases.dart';

void main() {
  final cash = account('cash', type: 'cash');
  final fund = account('fund', type: 'investment');
  final stocks = account('stocks', type: 'investment');
  final accounts = [cash, fund, stocks];
  final openings = [
    opening(cash, baht(40000)),
    opening(fund, baht(120000)),
    opening(stocks, baht(9000)),
  ];

  EntryPayload entry(
    RoutineEntryType type,
    Account a,
    int whole, {
    EffectiveDate? date,
    OperationId? linked,
    EntryType? offsets,
    String? categoryId,
  }) => EntryPayload(
    type: type,
    accountId: a.id,
    amount: baht(whole),
    effectiveDate: date ?? on(2, 1),
    linkedOperationId: linked,
    offsetsEntryType: offsets,
    categoryId: categoryId,
  );

  CommandPlan plan(
    String commandId,
    EntryPayload payload,
    List<OperationRevision> history, {
    CalendarDate? today,
  }) => planEntry(
    command(commandId, payload),
    context(accounts, history, today: today),
  );

  Map<String, Money> wealth(List<OperationRevision> ops, CalendarDate asOf) =>
      aggregate(
        accounts: accounts,
        revisions: ops,
        selections: const {},
        groups: const [],
        aggregationRevisions: const [],
        asOf: asOf,
      ).recordedWealth;

  CashFlowSummary flow(List<OperationRevision> ops) => cashFlow(
    revisions: ops,
    groups: const [],
    aggregationRevisions: const [],
    from: day(1, 1),
    to: day(12, 31),
  );

  group('routine income and expense', () {
    test('169,000 + 300,000 bonus = 469,000; then 200 expense = 468,800', () {
      expect(wealth(openings, day(1, 31)), {'THB': baht(169000)});
      final bonus = plannedOne(
        plan('bonus', entry(RoutineEntryType.income, cash, 300000), openings),
      );
      expect(bonus.type, EntryType.income);
      expect(bonus.movements, [move(cash, 300000, MovementRole.income)]);
      final afterBonus = [...openings, bonus];
      expect(
        knownAmount(ownedBalanceAt(cash, afterBonus, day(2, 1))),
        baht(340000),
      );
      expect(wealth(afterBonus, day(2, 1)), {'THB': baht(469000)});

      final coffee = plannedOne(
        plan(
          'coffee',
          entry(RoutineEntryType.expense, cash, 200, date: on(2, 2)),
          afterBonus,
        ),
      );
      expect(coffee.movements, [move(cash, -200, MovementRole.expense)]);
      final afterExpense = [...afterBonus, coffee];
      expect(
        knownAmount(ownedBalanceAt(cash, afterExpense, day(2, 2))),
        baht(339800),
      );
      expect(wealth(afterExpense, day(2, 2)), {'THB': baht(468800)});

      final summary = flow(afterExpense);
      expect(summary.income, {'THB': baht(300000)});
      expect(summary.expense, {'THB': baht(200)});
      expect(summary.netExpense, {'THB': baht(200)});
      expect(summary.complete, isTrue);
    });

    test('the operation ID is the command ID, so retries cannot duplicate', () {
      final revision = plannedOne(
        plan('cmd-77', entry(RoutineEntryType.expense, cash, 200), openings),
      );
      expect(revision.operationId, const OperationId('cmd-77'));
      expect(revision.commandId, const CommandId('cmd-77'));
      expect(revision.revision, 1);
      expect(revision.parentRevision, isNull);
      expect(revision.recordedAtUtc, auditTime);
    });

    test('two intentional identical purchases are two valid operations', () {
      final payload = entry(RoutineEntryType.expense, cash, 200);
      final first = command('purchase-1', payload);
      final second = command('purchase-2', payload);
      expect(first.payloadDigest, second.payloadDigest);

      final ctx = context(accounts, openings);
      final a = plannedOne(planEntry(first, ctx));
      final receipt = CommandReceipt(
        commandId: first.id,
        payloadDigest: first.payloadDigest,
        operationIds: [a.operationId],
        resultingRevision: LedgerRevision(1),
      );
      // A retry of the first returns its receipt; the second is new work.
      final retry = preflight(
        first,
        existingReceipt: receipt,
        currentRevision: LedgerRevision(1),
      );
      expect((retry as RespondWith).result, isA<AlreadyCommitted>());
      expect(
        preflight(
          command('purchase-2', payload, revision: 1),
          existingReceipt: null,
          currentRevision: LedgerRevision(1),
        ),
        isA<ProceedWithCommand>(),
      );

      final b = plannedOne(planEntry(second, ctx.withRevisions([a])));
      expect(b.operationId, isNot(a.operationId));
      final both = [...openings, a, b];
      expect(knownAmount(ownedBalanceAt(cash, both, day(2, 1))), baht(39600));
      expect(flow(both).expense, {'THB': baht(400)});
    });

    test('amounts are positive magnitudes in the account currency', () {
      expect(
        fieldErrors(
          plan('neg', entry(RoutineEntryType.expense, cash, -200), openings),
        ),
        [const FieldError('amount', FieldErrorCode.mustBePositive)],
      );
      expect(
        fieldErrors(
          plan('zero', entry(RoutineEntryType.income, cash, 0), openings),
        ),
        [const FieldError('amount', FieldErrorCode.mustBePositive)],
      );
      final usdPayload = EntryPayload(
        type: RoutineEntryType.expense,
        accountId: cash.id,
        amount: dollars(5),
        effectiveDate: on(2, 1),
      );
      expect(fieldErrors(plan('usd', usdPayload, openings)), [
        const FieldError('amount', FieldErrorCode.currencyMismatch),
      ]);
      final missing = EntryPayload(
        type: RoutineEntryType.expense,
        accountId: const AccountId('nowhere'),
        amount: baht(5),
        effectiveDate: on(2, 1),
      );
      expect(fieldErrors(plan('nowhere', missing, openings)), [
        const FieldError('accountId', FieldErrorCode.unknownAccount),
      ]);
    });

    test('future-dated entries stay drafts', () {
      final result = plan(
        'later',
        entry(RoutineEntryType.income, cash, 1000, date: on(7, 1)),
        openings,
        today: day(6, 30),
      );
      expect(issueCodes(result), [ReviewIssueCode.futureDate]);
    });

    test('only the active representation accepts new posts', () {
      final group = valid(
        defineAggregationGroup(
          id: 'grp',
          totalAccountId: fund.id,
          holdingAccountIds: [stocks.id],
          existingGroups: const [],
        ),
      );
      final ctx = context(
        accounts,
        openings,
        groups: [group],
        aggregationRevisions: [
          AggregationRevision(
            id: 'r1',
            groupId: 'grp',
            effectiveDate: day(1, 1),
            representation: Representation.total,
          ),
        ],
      );
      final result = planEntry(
        command('fee', entry(RoutineEntryType.expense, stocks, 10)),
        ctx,
      );
      expect(issueCodes(result), [ReviewIssueCode.inactiveRepresentation]);
      expect(
        planEntry(
          command('fee2', entry(RoutineEntryType.expense, fund, 10)),
          ctx,
        ),
        isA<PlannedRevisions>(),
      );
    });
  });

  group('refunds', () {
    final purchase = op('purchase', on(2, 1), [
      move(cash, -1000, MovementRole.expense),
    ]);
    final history = [...openings, purchase];

    test('a linked 200 refund on a 1,000 expense nets 800 once', () {
      final refund = plannedOne(
        plan(
          'refund',
          entry(
            RoutineEntryType.refund,
            cash,
            200,
            date: on(2, 10),
            linked: purchase.operationId,
          ),
          history,
        ),
      );
      expect(refund.type, EntryType.refund);
      expect(refund.linkedOperationId, purchase.operationId);
      expect(refund.movements, [move(cash, 200, MovementRole.refund)]);

      final summary = flow([...history, refund]);
      expect(summary.expense, {'THB': baht(1000)});
      expect(summary.refunds, {'THB': baht(200)});
      expect(summary.netExpense, {'THB': baht(800)});
      expect(summary.income, isEmpty, reason: 'a refund is not income');
      expect(summary.complete, isTrue);
      expect(
        knownAmount(ownedBalanceAt(cash, [...history, refund], day(2, 10))),
        baht(39200),
      );
    });

    test('refunds cannot exceed the remaining refundable amount', () {
      final first = plannedOne(
        plan(
          'refund-1',
          entry(
            RoutineEntryType.refund,
            cash,
            200,
            linked: purchase.operationId,
          ),
          history,
        ),
      );
      final withFirst = [...history, first];
      expect(
        remainingReversible(purchase.operationId, context(accounts, withFirst)),
        baht(800),
      );
      expect(
        fieldErrors(
          plan(
            'refund-2',
            entry(
              RoutineEntryType.refund,
              cash,
              801,
              linked: purchase.operationId,
            ),
            withFirst,
          ),
        ),
        [const FieldError('amount', FieldErrorCode.exceedsRemaining)],
      );
      expect(
        plan(
          'refund-3',
          entry(
            RoutineEntryType.refund,
            cash,
            800,
            linked: purchase.operationId,
          ),
          withFirst,
        ),
        isA<PlannedRevisions>(),
      );
    });

    test('an unlinked refund needs an explicit classification', () {
      final unclassified = plan(
        'mystery',
        entry(RoutineEntryType.refund, cash, 300),
        history,
      );
      expect(issueCodes(unclassified), [
        ReviewIssueCode.cashFlowClassificationPending,
      ]);

      final classified = plannedOne(
        plan(
          'classified',
          entry(
            RoutineEntryType.refund,
            cash,
            300,
            offsets: EntryType.expense,
            categoryId: 'groceries',
          ),
          history,
        ),
      );
      expect(classified.offsetsEntryType, EntryType.expense);
      final summary = flow([...history, classified]);
      expect(summary.refunds, {'THB': baht(300)});
      expect(summary.income, isEmpty);
      expect(summary.complete, isTrue);

      expect(
        fieldErrors(
          plan(
            'as-income',
            entry(
              RoutineEntryType.refund,
              cash,
              300,
              offsets: EntryType.income,
            ),
            history,
          ),
        ),
        [const FieldError('offsetsEntryType', FieldErrorCode.invalidLink)],
      );
    });

    test('stored refunds without linkage never silently become income', () {
      final legacy = op('legacy', on(2, 3), [
        move(cash, 50, MovementRole.refund),
      ], type: EntryType.refund);
      final summary = flow([...history, legacy]);
      expect(summary.income, isEmpty);
      expect(summary.refunds, isEmpty);
      expect(summary.issues, [
        const ReviewIssue(ReviewIssueCode.cashFlowClassificationPending, [
          'legacy',
        ]),
      ]);
    });

    test('a refund must link to an active expense in the same currency', () {
      final salary = op('salary', on(1, 25), [
        move(cash, 5000, MovementRole.income),
      ], type: EntryType.income);
      final voided = op(
        'voided',
        on(1, 26),
        [move(cash, -500, MovementRole.expense)],
        revision: 2,
        state: RecordState.voided,
      );
      final ctxHistory = [...history, salary, voided];
      for (final target in ['salary', 'voided', 'missing']) {
        expect(
          fieldErrors(
            plan(
              'r-$target',
              entry(
                RoutineEntryType.refund,
                cash,
                10,
                linked: OperationId(target),
              ),
              ctxHistory,
            ),
          ),
          [const FieldError('linkedOperationId', FieldErrorCode.invalidLink)],
          reason: target,
        );
      }
    });
  });

  group('reversals', () {
    final purchase = op('purchase', on(2, 1), [
      move(cash, -1000, MovementRole.expense),
    ]);
    final salary = op('salary', on(2, 1), [
      move(cash, 5000, MovementRole.income),
    ], type: EntryType.income);
    final history = [...openings, purchase, salary];

    test('a reversal is dated, linked and leaves the original active', () {
      final reversal = plannedOne(
        plan(
          'rev',
          entry(
            RoutineEntryType.reversal,
            cash,
            1000,
            date: on(2, 5),
            linked: purchase.operationId,
          ),
          history,
        ),
      );
      expect(reversal.type, EntryType.reversal);
      expect(reversal.effectiveDate.date, day(2, 5));
      expect(reversal.movements, [move(cash, 1000, MovementRole.reversal)]);
      final all = [...history, reversal];
      expect(
        all.firstWhere((r) => r.operationId.value == 'purchase').isActive,
        isTrue,
      );
      final summary = flow(all);
      expect(summary.expense, {'THB': baht(1000)});
      expect(summary.expenseReversals, {'THB': baht(1000)});
      expect(summary.netExpense, {'THB': baht(0)});
      expect(summary.complete, isTrue);
      // The balance before the reversal date still shows the purchase.
      expect(knownAmount(ownedBalanceAt(cash, all, day(2, 4))), baht(44000));
      expect(knownAmount(ownedBalanceAt(cash, all, day(2, 5))), baht(45000));
    });

    test('an income reversal reduces net income, never expense', () {
      final reversal = plannedOne(
        plan(
          'rev-income',
          entry(
            RoutineEntryType.reversal,
            cash,
            5000,
            linked: salary.operationId,
          ),
          history,
        ),
      );
      expect(reversal.movements, [move(cash, -5000, MovementRole.reversal)]);
      final summary = flow([...history, reversal]);
      expect(summary.incomeReversals, {'THB': baht(5000)});
      expect(summary.netIncome, {'THB': baht(0)});
      expect(summary.netExpense, {'THB': baht(1000)});
    });

    test('a reversal cannot predate its original or exceed the remainder', () {
      expect(
        fieldErrors(
          plan(
            'early',
            entry(
              RoutineEntryType.reversal,
              cash,
              100,
              date: on(1, 31),
              linked: purchase.operationId,
            ),
            history,
          ),
        ),
        [const FieldError('effectiveDate', FieldErrorCode.beforeOriginal)],
      );
      final refund = op('refund', on(2, 2), [
        move(cash, 600, MovementRole.refund),
      ], type: EntryType.refund);
      final linkedRefund = OperationRevision(
        operationId: refund.operationId,
        revision: 1,
        commandId: refund.commandId,
        type: EntryType.refund,
        state: RecordState.confirmed,
        effectiveDate: refund.effectiveDate,
        movements: refund.movements,
        source: EntrySource.manual,
        recordedAtUtc: auditTime,
        linkedOperationId: purchase.operationId,
      );
      final withRefund = [...history, linkedRefund];
      expect(
        fieldErrors(
          plan(
            'too-much',
            entry(
              RoutineEntryType.reversal,
              cash,
              401,
              linked: purchase.operationId,
            ),
            withRefund,
          ),
        ),
        [const FieldError('amount', FieldErrorCode.exceedsRemaining)],
      );
      expect(
        plan(
          'rest',
          entry(
            RoutineEntryType.reversal,
            cash,
            400,
            linked: purchase.operationId,
          ),
          withRefund,
        ),
        isA<PlannedRevisions>(),
      );
    });

    test('a reversal requires a link to the original on its account', () {
      expect(
        fieldErrors(
          plan('unlinked', entry(RoutineEntryType.reversal, cash, 10), history),
        ),
        [const FieldError('linkedOperationId', FieldErrorCode.required)],
      );
      expect(
        fieldErrors(
          plan(
            'other-account',
            entry(
              RoutineEntryType.reversal,
              fund,
              10,
              linked: purchase.operationId,
            ),
            history,
          ),
        ),
        [const FieldError('accountId', FieldErrorCode.invalidLink)],
      );
    });
  });

  group('cash-flow exclusions', () {
    test('opening, valuation and transfer principal never enter cash flow', () {
      final ops = [
        ...openings,
        op('dca', on(3, 1), [
          move(cash, -5000, MovementRole.principal),
          move(fund, 5000, MovementRole.principal),
        ], type: EntryType.transfer),
        op('valuation', on(3, 2), [
          move(fund, 3000, MovementRole.adjustment),
        ], type: EntryType.valuation),
      ];
      final summary = flow(ops);
      expect(summary.income, isEmpty);
      expect(summary.expense, isEmpty);
      expect(summary.refunds, isEmpty);
      expect(summary.netExpense, isEmpty);
      expect(summary.complete, isTrue);
    });
  });

  group('drafts and templates', () {
    final salaryTemplate = valid(
      validateTemplate(
        id: 'tpl-salary',
        name: 'Monthly salary',
        type: RoutineEntryType.income,
        accountId: cash.id,
        amount: baht(30000),
        categoryId: 'salary',
        recurrence: MonthlyRecurrence(dayOfMonth: 25, startsOn: day(1, 1)),
      ),
    );

    test('quick entry defaults to a visible, editable today and account', () {
      final draft = quickEntryDraft(
        id: 'draft-1',
        commandId: const CommandId('cmd-q1'),
        type: RoutineEntryType.expense,
        today: day(3, 4),
        timeZoneId: bangkok,
        recentAccountId: cash.id,
      );
      expect(draft.date, day(3, 4));
      expect(draft.dateSource, DateEvidenceSource.quickEntryDefault);
      expect(draft.accountId, cash.id);
      expect(draft.missingFields, ['amount']);
      final edited = draft.edit(date: day(3, 3), amount: baht(200));
      expect(edited.date, day(3, 3));
      expect(edited.dateSource, DateEvidenceSource.userEntered);
      expect(edited.commandId, draft.commandId, reason: 'stable retry ID');
      expect(edited.missingFields, isEmpty);
    });

    test('occurrences that arrive become drafts; balances do not move', () {
      final due = dueOccurrences(salaryTemplate, through: day(3, 31));
      expect(due.map((o) => o.date), [day(1, 25), day(2, 25), day(3, 25)]);
      expect(due.first.id, 'tpl-salary@2026-01-25');
      final drafts = [
        for (final o in due)
          draftFromOccurrence(
            salaryTemplate,
            o,
            id: 'draft-${o.date}',
            commandId: CommandId('cmd-${o.date}'),
            timeZoneId: bangkok,
          ),
      ];
      expect(drafts.every((d) => d.source == EntrySource.template), isTrue);
      expect(drafts.first.occurrenceId, 'tpl-salary@2026-01-25');
      // Drafts are not revisions: the ledger and its totals are unchanged.
      expect(
        knownAmount(ownedBalanceAt(cash, openings, day(3, 31))),
        baht(40000),
      );
      expect(flow(openings).income, isEmpty);
    });

    test('dismissed or drafted occurrences are not offered again', () {
      final due = dueOccurrences(
        salaryTemplate,
        through: day(3, 31),
        handled: {'tpl-salary@2026-02-25', 'tpl-salary@2026-01-25'},
      );
      expect(due.map((o) => o.date), [day(3, 25)]);
    });

    test('day 31 falls on the last day of shorter months', () {
      final tpl = valid(
        validateTemplate(
          id: 'tpl-rent',
          name: 'Rent',
          type: RoutineEntryType.expense,
          recurrence: MonthlyRecurrence(dayOfMonth: 31, startsOn: day(1, 1)),
        ),
      );
      expect(dueOccurrences(tpl, through: day(4, 30)).map((o) => o.date), [
        day(1, 31),
        day(2, 28),
        day(3, 31),
        day(4, 30),
      ]);
    });

    test('editing a template changes later drafts, never posted entries', () {
      final edited = salaryTemplate.edit(amount: baht(32000));
      final occurrence = dueOccurrences(edited, through: day(1, 31)).single;
      final draft = draftFromOccurrence(
        edited,
        occurrence,
        id: 'd',
        commandId: const CommandId('c'),
        timeZoneId: bangkok,
      );
      expect(draft.amount, baht(32000));
      expect(salaryTemplate.amount, baht(30000));
    });

    test('a draft submits only after confirmation of every field', () {
      final draft = quickEntryDraft(
        id: 'draft-2',
        commandId: const CommandId('cmd-q2'),
        type: RoutineEntryType.expense,
        today: day(3, 4),
        timeZoneId: bangkok,
      );
      final notReady = submitDraft(
        draft,
        expectedRevision: LedgerRevision(3),
        today: day(3, 4),
      );
      expect(
        (notReady as DraftNotReady).result,
        isA<ValidationFailed>().having((v) => v.errors, 'errors', [
          const FieldError('accountId', FieldErrorCode.required),
          const FieldError('amount', FieldErrorCode.required),
        ]),
      );

      final future = submitDraft(
        draft.edit(accountId: cash.id, amount: baht(200), date: day(3, 9)),
        expectedRevision: LedgerRevision(3),
        today: day(3, 4),
      );
      expect(((future as DraftNotReady).result as NeedsReview).issues, [
        const ReviewIssue(ReviewIssueCode.futureDate),
      ]);

      final ready = submitDraft(
        draft.edit(accountId: cash.id, amount: baht(200)),
        expectedRevision: LedgerRevision(3),
        today: day(3, 4),
      );
      final cmd = (ready as DraftReady).command;
      expect(cmd.id, const CommandId('cmd-q2'));
      expect(cmd.expectedRevision, LedgerRevision(3));
      final payload = cmd.payload as EntryPayload;
      expect(payload.amount, baht(200));
      expect(
        payload.effectiveDate.source,
        DateEvidenceSource.quickEntryDefault,
      );
      expect(payload.effectiveDate.date, day(3, 4));
      expect(
        plannedOne(planEntry(cmd, context(accounts, openings))).movements,
        [move(cash, -200, MovementRole.expense)],
      );
    });

    test('templates reject invalid definitions', () {
      expect(
        validateTemplate(
          id: 'bad id',
          name: ' ',
          type: RoutineEntryType.refund,
          amount: baht(-1),
          recurrence: MonthlyRecurrence(dayOfMonth: 32, startsOn: day(1, 1)),
        ),
        isA<Invalid<EntryTemplate>>().having((i) => i.errors, 'errors', [
          const FieldError('id', FieldErrorCode.invalidStableId),
          const FieldError('name', FieldErrorCode.required),
          const FieldError('type', FieldErrorCode.notAllowedForMode),
          const FieldError('amount', FieldErrorCode.mustBePositive),
          const FieldError('recurrence', FieldErrorCode.invalidRecurrence),
        ]),
      );
    });
  });

  test('a selection stays the user’s choice after routine entries', () {
    // Specified amounts go stale on any balance change (FR-015).
    final selection = valid(
      confirmSelection(
        id: 'sel-cash',
        account: cash,
        effectiveDate: on(1, 1),
        mode: SelectionMode.specified,
        specifiedAmount: baht(10000),
        balance: ownedBalanceAt(cash, openings, day(1, 1)),
        recordedAtUtc: auditTime,
      ),
    );
    final expense = plannedOne(
      plan('e', entry(RoutineEntryType.expense, cash, 200), openings),
    );
    expect(
      evaluateSelection(
        history: [selection],
        balance: ownedBalanceAt(cash, [...openings, expense], day(2, 1)),
        asOf: day(2, 1),
      ),
      isA<StaleSpecified>(),
    );
  });
}
