// T011: linked own-account transfers, fees, FX evidence and untracked
// endpoint resolution. Synthetic fixtures only.
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/money/money.dart';
import 'package:mobile/core/money/rate_evidence.dart';
import 'package:mobile/core/time/effective_date.dart';
import 'package:mobile/features/ledger/domain/accounts.dart';
import 'package:mobile/features/ledger/domain/aggregation.dart';
import 'package:mobile/features/ledger/domain/ledger_command.dart';
import 'package:mobile/features/ledger/domain/ledger_models.dart';
import 'package:mobile/features/ledger/domain/transfers.dart';

import '../fixtures/ledger_cases.dart';

void main() {
  final cash = account('cash', type: 'cash');
  final fund = account('fund', type: 'investment');
  final stocks = account('stocks', type: 'investment');
  final wallet = account('usd-wallet', type: 'eWallet', currency: 'USD');
  final savings = account('savings');
  final accounts = [cash, fund, stocks, wallet, savings];
  // Story 3 seed: 340,000 cash + 120,000 fund + 9,000 stocks.
  final seed = [
    opening(cash, baht(340000)),
    opening(fund, baht(120000)),
    opening(stocks, baht(9000)),
    opening(wallet, dollars(0)),
  ];

  TransferPayload transfer(
    TransferEndpoint from,
    TransferEndpoint to,
    Money amount, {
    Money? destinationAmount,
    Money? fee,
    AccountId? feeAccountId,
    RateEvidence? suppliedRate,
    EffectiveDate? date,
  }) => TransferPayload(
    source: from,
    destination: to,
    sourceAmount: amount,
    destinationAmount: destinationAmount,
    fee: fee,
    feeAccountId: feeAccountId,
    suppliedRate: suppliedRate,
    effectiveDate: date ?? on(3, 1),
  );

  TrackedEndpoint tracked(Account a) => TrackedEndpoint(a.id);

  CommandPlan plan(
    String id,
    CommandPayload payload,
    List<OperationRevision> history, {
    CalendarDate? today,
  }) {
    final ctx = context(accounts, history, today: today);
    final cmd = command(id, payload);
    return switch (payload) {
      TransferPayload() => planTransfer(cmd, ctx),
      ResolveTransferPayload() => planResolveTransfer(cmd, ctx),
      TransferReversalPayload() => planTransferReversal(cmd, ctx),
      _ => fail('unexpected payload'),
    };
  }

  /// Applies planned revisions so that only current revisions remain.
  List<OperationRevision> apply(
    List<OperationRevision> history,
    CommandPlan plan,
  ) => currentRevisions([...history, ...planned(plan)]);

  AggregateView view(
    List<OperationRevision> ops,
    CalendarDate asOf, {
    List<Account>? over,
  }) => aggregate(
    accounts: over ?? [cash, fund, stocks, wallet],
    revisions: ops,
    selections: const {},
    groups: const [],
    aggregationRevisions: const [],
    asOf: asOf,
  );

  CashFlowSummary flow(List<OperationRevision> ops) => cashFlow(
    revisions: ops,
    groups: const [],
    aggregationRevisions: const [],
    from: day(1, 1),
    to: day(12, 31),
  );

  Money balance(Account a, List<OperationRevision> ops, [CalendarDate? d]) =>
      knownAmount(ownedBalanceAt(a, ops, d ?? day(6, 30)));

  group('same-currency transfers', () {
    test('a transfer to the same account is rejected', () {
      expect(
        fieldErrors(
          plan('self', transfer(tracked(cash), tracked(cash), baht(100)), seed),
        ),
        [const FieldError('destination', FieldErrorCode.sameAccount)],
      );
    });

    test(
      'DCA 5,000 moves principal once: 335,000 / 125,000, total 469,000',
      () {
        final dca = plan(
          'dca',
          transfer(tracked(cash), tracked(fund), baht(5000)),
          seed,
        );
        final revision = plannedOne(dca);
        expect(revision.type, EntryType.transfer);
        expect(revision.movements, [
          move(cash, -5000, MovementRole.principal),
          move(fund, 5000, MovementRole.principal),
        ]);
        expect(revision.transfer!.isComplete, isTrue);
        final ops = apply(seed, dca);
        expect(balance(cash, ops), baht(335000));
        expect(balance(fund, ops), baht(125000));
        expect(view(ops, day(3, 1)).recordedWealth['THB'], baht(469000));
        final summary = flow(ops);
        expect(summary.income, isEmpty);
        expect(summary.expense, isEmpty, reason: 'principal is not spending');
      },
    );

    test('principal is conserved: unequal same-currency sides reject', () {
      expect(
        fieldErrors(
          plan(
            'uneven',
            transfer(
              tracked(cash),
              tracked(fund),
              baht(5000),
              destinationAmount: baht(4990),
            ),
            seed,
          ),
        ),
        [
          const FieldError(
            'destinationAmount',
            FieldErrorCode.principalMismatch,
          ),
        ],
      );
    });

    test('10,000 transfer + 25 fee reduces wealth by 25 only', () {
      final history = [...seed, opening(savings, baht(0))];
      final withSavings = apply(
        history,
        plan(
          'with-fee',
          transfer(tracked(cash), tracked(savings), baht(10000), fee: baht(25)),
          history,
        ),
      );
      expect(
        withSavings.where((r) => r.operationId.value == 'with-fee'),
        hasLength(1),
        reason: 'transfer and fee are one operation',
      );
      final over = [...accounts];
      final before = view(history, day(2, 1), over: over);
      final after = view(withSavings, day(3, 1), over: over);
      expect(after.wealthComplete, isTrue);
      final delta = after.recordedWealth['THB']!.minus(
        before.recordedWealth['THB']!,
      );
      expect((delta as MoneyOk<Money>).value, baht(-25));
      final summary = flow(withSavings);
      expect(summary.expense, {'THB': baht(25)});
      expect(summary.income, isEmpty);
    });

    test('Story 3 fee 50 from cash: 334,950 cash and 468,950 total', () {
      final ops = apply(
        seed,
        plan(
          'dca-fee',
          transfer(tracked(cash), tracked(fund), baht(5000), fee: baht(50)),
          seed,
        ),
      );
      final revision = ops.firstWhere((r) => r.operationId.value == 'dca-fee');
      expect(revision.movements, [
        move(cash, -5000, MovementRole.principal),
        move(fund, 5000, MovementRole.principal),
        move(cash, -50, MovementRole.fee),
      ]);
      expect(balance(cash, ops), baht(334950));
      expect(balance(fund, ops), baht(125000));
      expect(view(ops, day(3, 1)).recordedWealth['THB'], baht(468950));
      expect(flow(ops).expense, {'THB': baht(50)});
    });

    test('fees are positive amounts in the fee account currency', () {
      expect(
        fieldErrors(
          plan(
            'bad-fee',
            transfer(tracked(cash), tracked(fund), baht(10), fee: baht(0)),
            seed,
          ),
        ),
        [const FieldError('fee', FieldErrorCode.mustBePositive)],
      );
      expect(
        fieldErrors(
          plan(
            'usd-fee',
            transfer(tracked(cash), tracked(fund), baht(10), fee: dollars(1)),
            seed,
          ),
        ),
        [const FieldError('fee', FieldErrorCode.currencyMismatch)],
      );
    });

    test('future-dated transfers stay drafts', () {
      expect(
        issueCodes(
          plan(
            'later',
            transfer(tracked(cash), tracked(fund), baht(10), date: on(7, 2)),
            seed,
            today: day(7, 1),
          ),
        ),
        [ReviewIssueCode.futureDate],
      );
    });
  });

  group('cross-currency transfers', () {
    test('3,500 THB out / 100 USD in + 10 THB fee keeps both amounts', () {
      final fx = plan(
        'fx',
        transfer(
          tracked(cash),
          tracked(wallet),
          baht(3500),
          destinationAmount: dollars(100),
          fee: baht(10),
        ),
        seed,
      );
      final revision = plannedOne(fx);
      final details = revision.transfer!;
      expect(details.sourceAmount, baht(3500));
      expect(details.destinationAmount, dollars(100));
      expect(details.impliedRate!.base, usd);
      expect(details.impliedRate!.quote, thb);
      expect(details.impliedRate!.quotePerBase, Ratio.ints(35, 1));
      expect(revision.movements, [
        move(cash, -3500, MovementRole.principal),
        Movement(
          accountId: wallet.id,
          amount: dollars(100),
          role: MovementRole.principal,
        ),
        move(cash, -10, MovementRole.fee),
      ]);

      final ops = apply(seed, fx);
      final totals = view(ops, day(3, 1)).recordedWealth;
      expect(totals, {'THB': baht(465490), 'USD': dollars(100)});
      expect(flow(ops).expense, {'THB': baht(10)});

      final evidence = impliedRateEvidence(
        revision,
        id: 'fx-evidence',
        source: 'Amounts entered for transfer fx',
      )!;
      expect(evidence.origin, RateOrigin.impliedFromTransfer);
      expect(evidence.asOf, day(3, 1));

      final sameDay = convertForReporting(
        contributions: totals.values.toList(),
        reporting: thb,
        rates: RateTable([evidence]),
        asOf: day(3, 1),
      );
      expect(
        ((sameDay as MoneyOk<ReportingTotal>).value as CompleteReportingTotal)
            .total,
        baht(468990),
        reason: 'only the 10 THB fee left recorded wealth',
      );
      // No carry-forward: a later date without its own rate is incomplete.
      final later = convertForReporting(
        contributions: view(ops, day(4, 1)).recordedWealth.values.toList(),
        reporting: thb,
        rates: RateTable([evidence]),
        asOf: day(4, 1),
      );
      final incomplete =
          (later as MoneyOk<ReportingTotal>).value as IncompleteReportingTotal;
      expect(incomplete.missingCurrencies, ['USD']);
      expect(incomplete.currencySubtotals['USD'], dollars(100));
    });

    test('a missing counter-amount keeps the transfer for review', () {
      expect(
        issueCodes(
          plan(
            'no-fx',
            transfer(tracked(cash), tracked(wallet), baht(3500)),
            seed,
          ),
        ),
        [ReviewIssueCode.missingFx],
      );
    });

    test('a separately supplied rate is retained as dated evidence', () {
      final usdPerThb =
          (FxRate.of(thb, usd, Ratio.ints(1, 36)) as MoneyOk<FxRate>).value;
      final supplied = RateEvidence(
        id: 'manual-rate',
        rate: usdPerThb,
        asOf: day(3, 1),
        origin: RateOrigin.userSupplied,
        source: 'Synthetic bank notice',
        recordedAtUtc: auditTime,
      );
      final revision = plannedOne(
        plan(
          'fx-supplied',
          transfer(
            tracked(cash),
            tracked(wallet),
            baht(3500),
            destinationAmount: dollars(100),
            suppliedRate: supplied,
          ),
          seed,
        ),
      );
      expect(revision.transfer!.suppliedRate, same(supplied));
      expect(
        revision.transfer!.impliedRate!.quotePerBase,
        Ratio.ints(35, 1),
        reason: 'entered amounts stay authoritative',
      );

      final wrongDate = RateEvidence(
        id: 'old-rate',
        rate: usdPerThb,
        asOf: day(2, 1),
        origin: RateOrigin.userSupplied,
        source: 'Synthetic bank notice',
        recordedAtUtc: auditTime,
      );
      expect(
        fieldErrors(
          plan(
            'fx-old',
            transfer(
              tracked(cash),
              tracked(wallet),
              baht(3500),
              destinationAmount: dollars(100),
              suppliedRate: wrongDate,
            ),
            seed,
          ),
        ),
        [const FieldError('suppliedRate', FieldErrorCode.invalidDate)],
      );
    });
  });

  group('untracked owned endpoints', () {
    final outgoing = transfer(
      tracked(cash),
      const UntrackedEndpoint('Other bank'),
      baht(5000),
      date: on(3, 10),
    );

    test('an untracked side is an incomplete transfer, not spending', () {
      final ops = apply(seed, plan('out', outgoing, seed));
      final revision = ops.firstWhere((r) => r.operationId.value == 'out');
      expect(revision.transfer!.isComplete, isFalse);
      expect(revision.movements, [move(cash, -5000, MovementRole.principal)]);
      final result = view(ops, day(3, 31));
      expect(
        result.recordedWealth['THB'],
        baht(464000),
        reason: 'the tracked total can change',
      );
      expect(result.wealthComplete, isFalse);
      expect(result.wealthIssues, [
        const ReviewIssue(ReviewIssueCode.incompleteTransfer, ['out']),
      ]);
      final summary = flow(ops);
      expect(summary.expense, isEmpty);
      expect(summary.income, isEmpty);
      expect(
        view(ops, day(3, 9)).wealthComplete,
        isTrue,
        reason: 'before the transfer date nothing is missing',
      );
    });

    test('both sides untracked is not a ledger transfer', () {
      expect(
        fieldErrors(
          plan(
            'nowhere',
            transfer(
              const UntrackedEndpoint('A'),
              const UntrackedEndpoint('B'),
              baht(1),
            ),
            seed,
          ),
        ),
        [const FieldError('destination', FieldErrorCode.invalidEndpoint)],
      );
    });

    test('linking with an earlier opening revises the same operation', () {
      final withOut = apply(seed, plan('out', outgoing, seed));
      final history = [...withOut, opening(savings, baht(1000))];
      final resolved = plan(
        'link',
        ResolveTransferPayload(
          operationId: const OperationId('out'),
          baseRevision: 1,
          accountId: savings.id,
          reason: 'The other bank is my savings account',
        ),
        history,
      );
      final revision = plannedOne(resolved);
      expect(revision.operationId, const OperationId('out'));
      expect(revision.revision, 2);
      expect(revision.parentRevision, 1);
      expect(revision.reason, 'The other bank is my savings account');
      expect(revision.transfer!.isComplete, isTrue);
      expect(revision.movements, [
        move(cash, -5000, MovementRole.principal),
        move(savings, 5000, MovementRole.principal),
      ]);
      final ops = apply(history, resolved);
      expect(
        ops.where((r) => r.type == EntryType.transfer),
        hasLength(1),
        reason: 'no second movement or operation',
      );
      expect(balance(savings, ops), baht(6000));
      final result = view(ops, day(3, 31), over: accounts);
      expect(result.wealthComplete, isTrue);
      expect(result.recordedWealth['THB'], baht(470000));
    });

    test('an opening that already includes the transfer needs '
        'confirmation and stays the anchor', () {
      final withOut = apply(seed, plan('out', outgoing, seed));
      final history = [
        ...withOut,
        opening(savings, baht(8000), date: on(3, 20)),
      ];
      ResolveTransferPayload link({required bool rebase}) =>
          ResolveTransferPayload(
            operationId: const OperationId('out'),
            baseRevision: 1,
            accountId: savings.id,
            reason: 'Link savings',
            confirmRebase: rebase,
          );
      expect(reviewIssues(plan('link', link(rebase: false), history)), [
        const ReviewIssue(ReviewIssueCode.rebaseConfirmationRequired, [
          'open-savings',
        ]),
      ]);

      final confirmed = plan('link', link(rebase: true), history);
      expect(planned(confirmed).map((r) => r.revisionToken), [
        'out@2',
      ], reason: 'the opening is not rewritten');
      final ops = apply(history, confirmed);
      expect(
        balance(savings, ops),
        baht(8000),
        reason: 'the transfer is not added twice',
      );
      expect(
        ownedBalanceAt(savings, ops, day(3, 15)),
        isA<UnknownBalance>(),
        reason: 'no evidence before the opening date',
      );
      expect(balance(cash, ops), baht(335000));
    });

    test('without opening or covering observation it stays pending', () {
      final withOut = apply(seed, plan('out', outgoing, seed));
      expect(
        issueCodes(
          plan(
            'link',
            ResolveTransferPayload(
              operationId: const OperationId('out'),
              baseRevision: 1,
              accountId: savings.id,
              reason: 'Link savings',
            ),
            withOut,
          ),
        ),
        [ReviewIssueCode.transferResolutionPending],
      );
    });

    test('resolution checks base revision, completeness and endpoints', () {
      final withOut = apply(seed, plan('out', outgoing, seed));
      final history = [...withOut, opening(savings, baht(1000))];
      final stale = plan(
        'link',
        ResolveTransferPayload(
          operationId: const OperationId('out'),
          baseRevision: 0,
          accountId: savings.id,
          reason: 'Link',
        ),
        history,
      );
      expect(
        (rejected(stale) as Conflict).reason,
        ConflictReason.staleRevision,
      );
      expect(
        fieldErrors(
          plan(
            'link-self',
            ResolveTransferPayload(
              operationId: const OperationId('out'),
              baseRevision: 1,
              accountId: cash.id,
              reason: 'Link',
            ),
            history,
          ),
        ),
        [const FieldError('accountId', FieldErrorCode.sameAccount)],
      );
      final dca = apply(
        seed,
        plan('dca', transfer(tracked(cash), tracked(fund), baht(1)), seed),
      );
      expect(
        fieldErrors(
          plan(
            'link-complete',
            ResolveTransferPayload(
              operationId: const OperationId('dca'),
              baseRevision: 1,
              accountId: savings.id,
              reason: 'Link',
            ),
            [...dca, opening(savings, baht(1))],
          ),
        ),
        [const FieldError('operationId', FieldErrorCode.invalidLink)],
      );
      expect(
        fieldErrors(
          plan(
            'link-no-reason',
            ResolveTransferPayload(
              operationId: const OperationId('out'),
              baseRevision: 1,
              accountId: savings.id,
              reason: ' ',
            ),
            history,
          ),
        ),
        [const FieldError('reason', FieldErrorCode.required)],
      );
    });

    test('a different-currency linked account needs its own amount', () {
      final withOut = apply(seed, plan('out', outgoing, seed));
      final history = [...withOut];
      expect(
        issueCodes(
          plan(
            'link-usd',
            ResolveTransferPayload(
              operationId: const OperationId('out'),
              baseRevision: 1,
              accountId: wallet.id,
              reason: 'Link wallet',
            ),
            history,
          ),
        ),
        [ReviewIssueCode.missingFx],
      );
      final revision = plannedOne(
        plan(
          'link-usd',
          ResolveTransferPayload(
            operationId: const OperationId('out'),
            baseRevision: 1,
            accountId: wallet.id,
            counterpartAmount: dollars(140),
            reason: 'Link wallet',
          ),
          history,
        ),
      );
      expect(revision.transfer!.destinationAmount, dollars(140));
      expect(
        revision.transfer!.impliedRate!.quotePerBase,
        Ratio.ints(5000, 140),
      );
    });
  });

  group('paired reversals', () {
    final dcaPlan = plan(
      'dca',
      transfer(tracked(cash), tracked(fund), baht(5000)),
      seed,
    );
    final withDca = apply(seed, dcaPlan);

    test('a transfer reversal is itself a paired transfer, not income', () {
      final reversal = plan(
        'undo',
        TransferReversalPayload(
          originalOperationId: const OperationId('dca'),
          amount: baht(5000),
          effectiveDate: on(3, 5),
        ),
        withDca,
      );
      final revision = plannedOne(reversal);
      expect(revision.type, EntryType.reversal);
      expect(revision.linkedOperationId, const OperationId('dca'));
      expect(revision.movements, [
        move(fund, -5000, MovementRole.principal),
        move(cash, 5000, MovementRole.principal),
      ]);
      final ops = apply(withDca, reversal);
      expect(balance(cash, ops), baht(340000));
      expect(balance(fund, ops), baht(120000));
      expect(
        balance(cash, ops, day(3, 4)),
        baht(335000),
        reason: 'the reversal is dated',
      );
      final summary = flow(ops);
      expect(summary.income, isEmpty);
      expect(summary.expense, isEmpty);
      expect(summary.complete, isTrue);
    });

    test('a reversal cannot exceed the unreversed principal', () {
      final partial = apply(
        withDca,
        plan(
          'undo-1',
          TransferReversalPayload(
            originalOperationId: const OperationId('dca'),
            amount: baht(3000),
            effectiveDate: on(3, 5),
          ),
          withDca,
        ),
      );
      expect(
        remainingTransferPrincipal(
          const OperationId('dca'),
          context(accounts, partial),
        ),
        baht(2000),
      );
      expect(
        fieldErrors(
          plan(
            'undo-2',
            TransferReversalPayload(
              originalOperationId: const OperationId('dca'),
              amount: baht(2001),
              effectiveDate: on(3, 6),
            ),
            partial,
          ),
        ),
        [const FieldError('amount', FieldErrorCode.exceedsRemaining)],
      );
      expect(
        fieldErrors(
          plan(
            'undo-early',
            TransferReversalPayload(
              originalOperationId: const OperationId('dca'),
              amount: baht(1),
              effectiveDate: on(2, 28),
            ),
            partial,
          ),
        ),
        [const FieldError('effectiveDate', FieldErrorCode.beforeOriginal)],
      );
    });

    test('a cross-currency reversal needs both returned amounts', () {
      final fx = apply(
        seed,
        plan(
          'fx',
          transfer(
            tracked(cash),
            tracked(wallet),
            baht(3500),
            destinationAmount: dollars(100),
          ),
          seed,
        ),
      );
      expect(
        issueCodes(
          plan(
            'fx-undo',
            TransferReversalPayload(
              originalOperationId: const OperationId('fx'),
              amount: dollars(100),
              effectiveDate: on(3, 2),
            ),
            fx,
          ),
        ),
        [ReviewIssueCode.missingFx],
      );
      final revision = plannedOne(
        plan(
          'fx-undo',
          TransferReversalPayload(
            originalOperationId: const OperationId('fx'),
            amount: dollars(100),
            returnedAmount: baht(3400),
            effectiveDate: on(3, 2),
          ),
          fx,
        ),
      );
      expect(revision.movements, [
        Movement(
          accountId: wallet.id,
          amount: dollars(-100),
          role: MovementRole.principal,
        ),
        move(cash, 3400, MovementRole.principal),
      ]);
      // Source currency (USD) per destination unit (THB) for this reversal.
      expect(revision.transfer!.impliedRate!.base, thb);
      expect(revision.transfer!.impliedRate!.quotePerBase, Ratio.ints(1, 34));
    });
  });
}
