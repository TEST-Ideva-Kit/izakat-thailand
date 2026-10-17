// T013: atomic full and partial sale bundles. Synthetic fixtures only; no
// units, cost basis or market prices are recorded or guessed.
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/money/money.dart';
import 'package:mobile/core/time/effective_date.dart';
import 'package:mobile/features/ledger/domain/accounts.dart';
import 'package:mobile/features/ledger/domain/aggregation.dart';
import 'package:mobile/features/ledger/domain/ledger_command.dart';
import 'package:mobile/features/ledger/domain/ledger_models.dart';
import 'package:mobile/features/ledger/domain/replay.dart';
import 'package:mobile/features/ledger/domain/sales.dart';
import 'package:mobile/features/ledger/domain/transfers.dart';

import '../fixtures/ledger_cases.dart';

void main() {
  final cash = account('cash', type: 'cash');
  final fund = account('fund', type: 'investment');
  final usdFund = account('usd-fund', type: 'investment', currency: 'USD');
  final bank = account('bank');
  final accounts = [cash, fund, usdFund, bank];

  SalePayload sale({
    SaleKind kind = SaleKind.full,
    Account? from,
    required Money preSale,
    Money? removed,
    Money? gross,
    Money? net,
    Money? fee,
    bool feeConfirmed = false,
    Money? cashProceeds,
    EffectiveDate? date,
    List<String> included = const [],
  }) => SalePayload(
    saleKind: kind,
    investmentAccountId: (from ?? fund).id,
    cashAccountId: cash.id,
    recordedPreSaleBalance: preSale,
    removedValue: removed,
    grossProceeds: gross,
    netProceeds: net,
    fee: fee,
    feeConfirmed: feeConfirmed,
    cashProceeds: cashProceeds,
    effectiveDate: date ?? on(4, 1),
    coverage: ObservationCoverage(
      included: [for (final id in included) OperationId(id)],
    ),
  );

  CommandPlan plan(SalePayload payload, List<OperationRevision> history) {
    final ctx = context(accounts, history);
    return admit(planSale(command('sale', payload), ctx), ctx);
  }

  LedgerReplay replayOf(List<OperationRevision> history) =>
      LedgerReplay.run(accounts: accounts, revisions: history);

  Money balance(List<OperationRevision> h, Account a, [CalendarDate? d]) =>
      knownAmount(replayOf(h).balanceAt(a.id, d ?? day(4, 30)));

  CashFlowSummary flow(List<OperationRevision> h) => cashFlow(
    revisions: currentRevisions(h),
    groups: const [],
    aggregationRevisions: const [],
    from: day(1, 1),
    to: day(12, 31),
  );

  group('full sale', () {
    final history = [opening(cash, baht(10000)), opening(fund, baht(128000))];

    test(
      '128,000 sold for gross 130,000 with fee 100: fund 0, cash +129,900',
      () {
        final revision = plannedOne(
          plan(
            sale(preSale: baht(128000), gross: baht(130000), fee: baht(100)),
            history,
          ),
        );
        expect(revision.operationId, const OperationId('sale'));
        expect(revision.movements, [
          move(fund, -130000, MovementRole.principal),
          move(cash, 130000, MovementRole.principal),
          move(cash, -100, MovementRole.fee),
        ]);
        expect(revision.observation!.target, baht(130000));
        expect(revision.transfer!.sale!.kind, SaleKind.full);
        expect(revision.transfer!.sale!.removedValue, baht(128000));

        final all = [...history, revision];
        final replay = replayOf(all);
        expect(replay.adjustmentFor(revision.operationId)!.delta, baht(2000));
        expect(balance(all, fund), baht(0), reason: 'no residual value');
        expect(balance(all, cash), baht(139900));
        expect(replay.issues, isEmpty);

        final summary = flow(all);
        expect(summary.income, isEmpty, reason: 'gain is not income');
        expect(summary.expense, {'THB': baht(100)});
      },
    );

    test('a sale bundle is corrected or voided, never transfer-reversed', () {
      final revision = plannedOne(
        plan(sale(preSale: baht(128000), gross: baht(130000)), history),
      );
      final ctx = context(accounts, [...history, revision]);
      expect(
        fieldErrors(
          planTransferReversal(
            command(
              'undo',
              TransferReversalPayload(
                originalOperationId: revision.operationId,
                amount: baht(1000),
                effectiveDate: on(4, 2),
              ),
            ),
            ctx,
          ),
        ),
        [const FieldError('originalOperationId', FieldErrorCode.invalidLink)],
      );
    });

    test('the valuation, transfer and fee are one bundle', () {
      final revision = plannedOne(
        plan(
          sale(preSale: baht(128000), gross: baht(130000), fee: baht(100)),
          history,
        ),
      );
      final voided = revision.successor(
        commandId: const CommandId('void-sale'),
        recordedAtUtc: auditTime,
        reason: 'Entered on the wrong account',
        state: RecordState.voided,
      );
      final all = [...history, revision, voided];
      expect(balance(all, fund), baht(128000));
      expect(balance(all, cash), baht(10000));
      expect(replayOf(all).adjustmentFor(revision.operationId), isNull);
      expect(flow(all).expense, isEmpty);
    });

    test('net-only proceeds need a confirmed fee before deriving gross', () {
      expect(
        issueCodes(
          plan(sale(preSale: baht(128000), net: baht(129900)), history),
        ),
        [ReviewIssueCode.feeConfirmationRequired],
      );
      expect(
        issueCodes(
          plan(
            sale(preSale: baht(128000), net: baht(129900), fee: baht(100)),
            history,
          ),
        ),
        [ReviewIssueCode.feeConfirmationRequired],
      );
      final revision = plannedOne(
        plan(
          sale(
            preSale: baht(128000),
            net: baht(129900),
            fee: baht(100),
            feeConfirmed: true,
          ),
          history,
        ),
      );
      expect(revision.transfer!.sale!.grossProceeds, baht(130000));
      expect(revision.transfer!.sale!.netProceeds, baht(129900));
      expect(balance([...history, revision], cash), baht(139900));
      final noFee = plannedOne(
        plan(
          sale(
            preSale: baht(128000),
            net: baht(129900),
            fee: baht(0),
            feeConfirmed: true,
          ),
          history,
        ),
      );
      expect(noFee.movements, [
        move(fund, -129900, MovementRole.principal),
        move(cash, 129900, MovementRole.principal),
      ]);
    });

    test('gross and net must agree with the fee', () {
      expect(
        fieldErrors(
          plan(
            sale(
              preSale: baht(128000),
              gross: baht(130000),
              net: baht(129000),
              fee: baht(100),
            ),
            history,
          ),
        ),
        [const FieldError('netProceeds', FieldErrorCode.principalMismatch)],
      );
    });

    test('the confirmed pre-sale balance must match the ledger', () {
      expect(
        fieldErrors(
          plan(sale(preSale: baht(125000), gross: baht(130000)), history),
        ),
        [
          const FieldError(
            'recordedPreSaleBalance',
            FieldErrorCode.doesNotMatchLedger,
          ),
        ],
      );
      expect(
        reviewIssues(
          plan(sale(preSale: baht(1), gross: baht(1)), [
            opening(cash, baht(1)),
          ]),
        ),
        [
          const ReviewIssue(ReviewIssueCode.unknownBalance, ['fund']),
        ],
      );
    });

    test('same-day movements on the investment need explicit coverage', () {
      final dca = plannedOne(
        planTransfer(
          command(
            'dca',
            TransferPayload(
              source: TrackedEndpoint(cash.id),
              destination: TrackedEndpoint(fund.id),
              sourceAmount: baht(2000),
              effectiveDate: on(4, 1),
            ),
          ),
          context(accounts, history),
        ),
      );
      final withDca = [...history, dca];
      expect(
        issueCodes(
          plan(sale(preSale: baht(130000), gross: baht(131000)), withDca),
        ),
        [ReviewIssueCode.unresolvedCoverage],
      );
      final revision = plannedOne(
        plan(
          sale(preSale: baht(130000), gross: baht(131000), included: ['dca']),
          withDca,
        ),
      );
      final all = [...withDca, revision];
      expect(
        replayOf(all).adjustmentFor(revision.operationId)!.delta,
        baht(1000),
      );
      expect(balance(all, fund), baht(0));
    });

    test('a sale is validated like any posting: not the same account', () {
      final payload = SalePayload(
        saleKind: SaleKind.full,
        investmentAccountId: fund.id,
        cashAccountId: fund.id,
        recordedPreSaleBalance: baht(128000),
        grossProceeds: baht(130000),
        effectiveDate: on(4, 1),
      );
      expect(fieldErrors(plan(payload, history)), [
        const FieldError('cashAccountId', FieldErrorCode.sameAccount),
      ]);
      final notInvestment = SalePayload(
        saleKind: SaleKind.full,
        investmentAccountId: bank.id,
        cashAccountId: cash.id,
        recordedPreSaleBalance: baht(1),
        grossProceeds: baht(1),
        effectiveDate: on(4, 1),
      );
      expect(fieldErrors(plan(notInvestment, history)), [
        const FieldError(
          'investmentAccountId',
          FieldErrorCode.notAllowedForAccountType,
        ),
      ]);
    });
  });

  group('partial sale', () {
    final history = [opening(cash, baht(10000)), opening(fund, baht(100000))];

    test(
      '100,000, removed 20,000, gross 22,000, fee 100: 80,000 / +21,900',
      () {
        final revision = plannedOne(
          plan(
            sale(
              kind: SaleKind.partial,
              preSale: baht(100000),
              removed: baht(20000),
              gross: baht(22000),
              fee: baht(100),
            ),
            history,
          ),
        );
        expect(revision.movements, [
          move(fund, -22000, MovementRole.principal),
          move(cash, 22000, MovementRole.principal),
          move(cash, -100, MovementRole.fee),
        ]);
        final all = [...history, revision];
        final replay = replayOf(all);
        expect(replay.adjustmentFor(revision.operationId)!.delta, baht(2000));
        expect(balance(all, fund), baht(80000));
        expect(balance(all, cash), baht(31900));
        final summary = flow(all);
        expect(summary.income, isEmpty);
        expect(summary.expense, {'THB': baht(100)});
      },
    );

    test('a missing removed value keeps the sale for review', () {
      expect(
        issueCodes(
          plan(
            sale(
              kind: SaleKind.partial,
              preSale: baht(100000),
              gross: baht(22000),
            ),
            history,
          ),
        ),
        [ReviewIssueCode.missingRemovedValue],
      );
    });

    test('the removed value must be part of the recorded balance', () {
      for (final removed in [0, 100000, 100001]) {
        expect(
          fieldErrors(
            plan(
              sale(
                kind: SaleKind.partial,
                preSale: baht(100000),
                removed: baht(removed),
                gross: baht(22000),
              ),
              history,
            ),
          ),
          [
            FieldError(
              'removedValue',
              removed == 0
                  ? FieldErrorCode.mustBePositive
                  : FieldErrorCode.exceedsOwnedBalance,
            ),
          ],
          reason: '$removed',
        );
      }
    });

    test('a later correction of covered history keeps the remaining value', () {
      final revision = plannedOne(
        plan(
          sale(
            kind: SaleKind.partial,
            preSale: baht(100000),
            removed: baht(20000),
            gross: baht(22000),
          ),
          history,
        ),
      );
      final missedFee = op('missed', on(3, 1), [
        move(fund, -1000, MovementRole.fee),
      ]);
      final all = [...history, revision, missedFee];
      final replay = replayOf(all);
      expect(replay.adjustmentFor(revision.operationId)!.delta, baht(3000));
      expect(balance(all, fund), baht(80000));
    });
  });

  group('cross-currency sale', () {
    final history = [opening(cash, baht(0)), opening(usdFund, dollars(1000))];

    test('missing cash-currency proceeds remain a review item', () {
      expect(
        issueCodes(
          plan(
            sale(from: usdFund, preSale: dollars(1000), gross: dollars(1100)),
            history,
          ),
        ),
        [ReviewIssueCode.missingFx],
      );
    });

    test('both amounts are kept with the exact implied rate', () {
      final revision = plannedOne(
        plan(
          sale(
            from: usdFund,
            preSale: dollars(1000),
            gross: dollars(1100),
            cashProceeds: baht(38500),
            fee: baht(50),
          ),
          history,
        ),
      );
      expect(revision.transfer!.impliedRate!.quotePerBase, Ratio.ints(1, 35));
      final all = [...history, revision];
      expect(
        replayOf(all).adjustmentFor(revision.operationId)!.delta,
        dollars(100),
      );
      expect(balance(all, usdFund), dollars(0));
      expect(balance(all, cash), baht(38450));
    });
  });
}
