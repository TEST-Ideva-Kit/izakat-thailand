// 004 T004: the ledger-to-policy input assembler (ACC-01). Pure tests over
// 002 ledger histories, including every 003 fixture executed through the
// assembler and the evaluator. Synthetic data only; the policy is
// UNAPPROVED and every result is provisional.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/money/money.dart';
import 'package:mobile/features/ledger/domain/accounts.dart';
import 'package:mobile/features/ledger/domain/aggregation.dart';
import 'package:mobile/features/ledger/domain/ledger_models.dart';
import 'package:mobile/features/ledger/domain/selections.dart';
import 'package:mobile/features/zakat/application/planning_models.dart';
import 'package:mobile/features/zakat/application/policy_evaluator.dart';
import 'package:mobile/features/zakat/application/policy_input_assembler.dart';
import 'package:mobile/features/zakat/domain/benchmark.dart';
import 'package:mobile/features/zakat/domain/hawl_evaluator.dart';
import 'package:mobile/features/zakat/domain/policy_input.dart';
import 'package:mobile/features/zakat/domain/policy_result.dart';

import 'support/fixture_loader.dart' as fx;
import 'support/planning_ledger.dart';

AssembledPolicyInput assembled(AssembledInput result) => switch (result) {
  AssembledPolicyInput() => result,
  PolicyInputUnavailable(:final errors) => fail('unavailable: $errors'),
};

PolicyResult evaluated(AssembledPolicyInput input) =>
    switch (evaluatePolicy(input.input)) {
      PolicyEvaluated(:final result) => result,
      PolicyEvaluationFailed(:final error) => fail('failed: $error'),
    };

/// 340,000.00 THB on [date] (4,000.00 per fine gram).
BenchmarkPrice price(String date, [int minor = 400000]) =>
    BenchmarkPrice.tryCreate(
      date: d(date),
      price: satang(minor),
      unit: BenchmarkUnit.fineGram,
      source: 'Synthetic dealer board',
      userSupplied: true,
    )!;

List<String> describe(PolicyInput input) => [
  'asOf ${input.asOf}',
  for (final a in input.accounts)
    'account ${a.id} ${a.type.name} ${a.currency.code}',
  for (final m in input.movements)
    'move ${m.id} ${m.date} ${m.kind.name} ${m.accountId} ${m.fromAccountId} '
        '${m.toAccountId} ${m.amount?.minorUnits} ${m.toAmount?.minorUnits} '
        '${m.target?.minorUnits}',
  for (final s in input.selections)
    'select ${s.id} ${s.accountId} ${s.effective} ${s.mode.name} '
        '${s.specifiedAmount?.minorUnits}',
  for (final b in input.benchmarks) 'price ${b.date} ${b.price.minorUnits}',
  for (final r in input.fxRates) 'fx ${r.id} ${r.asOf} ${r.rate}',
];

List<String> kindsOf(PolicyInput input, String operation) => [
  for (final m in input.movements)
    if (m.id == 'op:$operation' || m.id.startsWith('op:$operation#'))
      '${m.id.substring(3)}=${m.kind.name}',
];

Set<PlanningInputIssueCode> codes(AssembledInput input) => {
  for (final i in input.issues) i.code,
};

void main() {
  final document = fx.loadFixtureDocument();

  group('operation-kind mapping (data-model table)', () {
    const expected = {
      OperationKind.createAccount: OperationMapping.notAMovement,
      OperationKind.updateAccount: OperationMapping.notAMovement,
      OperationKind.archiveAccount: OperationMapping.notAMovement,
      OperationKind.recordOpening: OperationMapping.opening,
      OperationKind.postIncome: OperationMapping.income,
      OperationKind.postExpense: OperationMapping.expense,
      OperationKind.postRefund: OperationMapping.refund,
      OperationKind.postReversal: OperationMapping.unsupported,
      OperationKind.transfer: OperationMapping.transfer,
      OperationKind.resolveTransfer: OperationMapping.transfer,
      OperationKind.confirmObservation: OperationMapping.observation,
      OperationKind.confirmSelection: OperationMapping.notAMovement,
      OperationKind.confirmOwnership: OperationMapping.opening,
      OperationKind.configureAggregation: OperationMapping.notAMovement,
      OperationKind.switchAggregation: OperationMapping.unsupported,
      OperationKind.reviseOperation: OperationMapping.ofOrigin,
      OperationKind.voidOperation: OperationMapping.ofOrigin,
      OperationKind.recordSale: OperationMapping.sale,
      OperationKind.recordFxEvidence: OperationMapping.notAMovement,
      OperationKind.adjustOwnership: OperationMapping.ownershipChange,
      OperationKind.reviseRepresentation: OperationMapping.unsupported,
      OperationKind.retireFxEvidence: OperationMapping.notAMovement,
    };

    test('every 002 OperationKind is mapped explicitly; a new kind fails '
        'here until it is added', () {
      expect(
        OperationKind.values.toSet(),
        expected.keys.toSet(),
        reason: 'map every new OperationKind in the data model first',
      );
      for (final kind in OperationKind.values) {
        expect(mapOperationKind(kind), expected[kind], reason: kind.name);
      }
    });

    test('opening, income, refund, expense and ownership change map to '
        'their 003 kinds', () {
      final ledger = LedgerBuilder()..account('bank');
      ledger
        ..opening('o', 'bank', 1000000, dateOnlyOn('2026-01-05'))
        ..income('i', 'bank', 50000, dateOnlyOn('2026-01-06'))
        ..refund('r', 'bank', 2000, dateOnlyOn('2026-01-07'))
        ..expense('e', 'bank', 3000, dateOnlyOn('2026-01-08'))
        ..ownershipAdjustment('w', 'bank', -4000, dateOnlyOn('2026-01-09'));
      final input = assembled(assemblePolicyInput(ledger.history('2026-01-10')))
          .input;
      expect(
        [
          for (final id in ['o', 'i', 'r', 'e', 'w']) ...kindsOf(input, id),
        ],
        ['o=opening', 'i=income', 'r=refund', 'e=expense', 'w=ownershipChange'],
      );
      final w = input.movements.singleWhere((m) => m.id == 'op:w');
      expect(w.amount, satang(4000), reason: 'a non-negative 003 amount');
    });

    test('postReversal gives no movement (unsupportedTransition) and the '
        'unmappedOperation input issue', () {
      final ledger = LedgerBuilder()..account('bank');
      ledger
        ..opening('o', 'bank', 1000000, dateOnlyOn('2026-01-05'))
        ..income('i', 'bank', 50000, dateOnlyOn('2026-01-06'))
        ..reversal('rev', 'bank', -50000, dateOnlyOn('2026-01-07'), of: 'i');
      final result = assembled(
        assemblePolicyInput(ledger.history('2026-01-10')),
      );
      expect(kindsOf(result.input, 'rev'), isEmpty);
      expect(
        result.issues,
        contains(
          const PlanningInputIssue(PlanningInputIssueCode.unmappedOperation, [
            'rev',
            '2026-01-07',
          ]),
        ),
      );
      expect(result.mappings[const OperationId('rev')], [
        PolicyMovementKind.unsupportedTransition,
      ]);
    });

    test('a positive ownership adjustment and a refund that lowers the '
        'balance have no 003 kind', () {
      final ledger = LedgerBuilder()..account('bank');
      ledger
        ..opening('o', 'bank', 1000000, dateOnlyOn('2026-01-05'))
        ..ownershipAdjustment('up', 'bank', 4000, dateOnlyOn('2026-01-06'))
        ..refund('neg', 'bank', -100, dateOnlyOn('2026-01-07'));
      final result = assembled(
        assemblePolicyInput(ledger.history('2026-01-10')),
      );
      expect(kindsOf(result.input, 'up'), isEmpty);
      expect(kindsOf(result.input, 'neg'), isEmpty);
      expect(
        result.issues.where(
          (i) => i.code == PlanningInputIssueCode.unmappedOperation,
        ),
        hasLength(2),
      );
    });

    test('a sale expands to valuation, transfer and fee expense; the '
        'balances match the ledger replay', () {
      final ledger = LedgerBuilder()
        ..account('fund', type: AccountType.investment)
        ..account('cash', type: AccountType.cash);
      ledger
        ..opening('of', 'fund', 1000000, dateOnlyOn('2026-01-05'))
        ..opening('oc', 'cash', 50000, dateOnlyOn('2026-01-05'))
        ..sale(
          's',
          investment: 'fund',
          cash: 'cash',
          preSaleValue: 1200000,
          gross: 400000,
          fee: 1000,
          date: dateOnlyOn('2026-01-08'),
        );
      final result = assembled(
        assemblePolicyInput(ledger.history('2026-01-10')),
      );
      expect(kindsOf(result.input, 's'), [
        's=transfer',
        's#fee=expense',
        's#valuation=valuation',
      ]);
      final valuation = result.input.movements.singleWhere(
        (m) => m.id == 'op:s#valuation',
      );
      expect(
        valuation.target,
        satang(800000),
        reason: 'the end-of-day value after the sale',
      );
      expect(codes(result), isEmpty, reason: '${result.issues}');
      expect(result.mappings[const OperationId('s')], [
        PolicyMovementKind.valuation,
        PolicyMovementKind.transfer,
        PolicyMovementKind.expense,
      ]);
    });

    test('a transfer fee is a separate expense', () {
      final ledger = LedgerBuilder()
        ..account('bank')
        ..account('cash', type: AccountType.cash);
      ledger
        ..opening('ob', 'bank', 1000000, dateOnlyOn('2026-01-05'))
        ..opening('oc', 'cash', 0, dateOnlyOn('2026-01-05'))
        ..transfer(
          't',
          'bank',
          'cash',
          20000,
          dateOnlyOn('2026-01-07'),
          fee: 500,
        );
      final input = assembled(assemblePolicyInput(ledger.history('2026-01-10')))
          .input;
      expect(kindsOf(input, 't'), ['t=transfer', 't#fee=expense']);
      final t = input.movements.singleWhere((m) => m.id == 'op:t');
      expect([t.fromAccountId, t.toAccountId], ['bank', 'cash']);
    });

    test('an expense linked to a payment maps to payment', () {
      final ledger = LedgerBuilder()..account('bank');
      ledger
        ..opening('o', 'bank', 1000000, dateOnlyOn('2026-01-05'))
        ..expense('paid', 'bank', 25000, dateOnlyOn('2026-01-06'))
        ..expense('food', 'bank', 1000, dateOnlyOn('2026-01-06'));
      final input = assembled(
        assemblePolicyInput(
          ledger.history('2026-01-10'),
          planning: PlanningInputs(
            paymentLinkedExpenses: {const OperationId('paid')},
          ),
        ),
      ).input;
      expect(kindsOf(input, 'paid'), ['paid=payment']);
      expect(kindsOf(input, 'food'), ['food=expense']);
    });

    test('an untracked transfer maps to untrackedTransfer and its '
        'resolution replaces it', () {
      final ledger = LedgerBuilder()
        ..account('bank')
        ..account('cash', type: AccountType.cash);
      ledger
        ..opening('ob', 'bank', 1000000, dateOnlyOn('2026-01-05'))
        ..opening('oc', 'cash', 0, dateOnlyOn('2026-01-05'))
        ..untrackedTransfer(
          'away',
          dateOnlyOn('2026-01-07'),
          from: 'bank',
          minor: 30000,
        )
        ..untrackedTransfer(
          'back',
          dateOnlyOn('2026-01-08'),
          to: 'bank',
          minor: 1000,
        );
      final before = assembled(
        assemblePolicyInput(ledger.history('2026-01-10')),
      ).input;
      expect(kindsOf(before, 'away'), ['away=untrackedTransferOut']);
      expect(kindsOf(before, 'back'), ['back=untrackedTransferIn']);

      ledger.revise(
        'away',
        (prior) => ledger.successorOf(
          prior,
          movements: [
            ledger.move('bank', -30000, MovementRole.principal),
            ledger.move('cash', 30000, MovementRole.principal),
          ],
          transfer: TransferDetails(
            source: const TrackedEndpoint(AccountId('bank')),
            destination: const TrackedEndpoint(AccountId('cash')),
            sourceAmount: satang(30000),
            destinationAmount: satang(30000),
          ),
        ),
        kind: OperationKind.resolveTransfer,
      );
      final after = assembled(
        assemblePolicyInput(ledger.history('2026-01-10')),
      );
      expect(kindsOf(after.input, 'away'), ['away=transfer']);
      expect(after.correctedOperations, [const OperationId('away')]);
    });

    test('drafts never exist in the history; voided and later-dated '
        'operations are not mapped', () {
      final ledger = LedgerBuilder()..account('bank');
      ledger
        ..opening('o', 'bank', 1000000, dateOnlyOn('2026-01-05'))
        ..expense('gone', 'bank', 1000, dateOnlyOn('2026-01-06'))
        ..expense('later', 'bank', 1000, dateOnlyOn('2026-02-06'))
        ..voidOperation('gone');
      final input = assembled(
        assemblePolicyInput(
          ledger.history('2026-02-10'),
          asOf: d('2026-01-31'),
        ),
      ).input;
      expect(kindsOf(input, 'gone'), isEmpty);
      expect(kindsOf(input, 'later'), isEmpty);
      expect(input.asOf, d('2026-01-31'));
    });
  });

  group('aggregation representations', () {
    LedgerBuilder portfolio() {
      final ledger = LedgerBuilder();
      for (final id in ['port', 'h1', 'h2']) {
        ledger.account(id, type: AccountType.investment);
      }
      ledger
        ..opening('op', 'port', 10000000, dateOnlyOn('2026-01-05'))
        ..opening('o1', 'h1', 6000000, dateOnlyOn('2026-01-05'))
        ..opening('o2', 'h2', 4000000, dateOnlyOn('2026-01-05'))
        ..group('grp', 'port', ['h1', 'h2']);
      for (final id in ['port', 'h1', 'h2']) {
        ledger.select('s-$id', id, '2026-01-05', SelectionMode.full);
      }
      return ledger;
    }

    test('only the active representation contributes on each date', () {
      final ledger = portfolio()
        ..represent('r1', 'grp', '2026-01-05', Representation.total)
        ..represent(
          'r2',
          'grp',
          '2026-02-01',
          Representation.holdings,
          reconciled: 10000000,
        )
        ..income('gain', 'h1', 100000, dateOnlyOn('2026-02-10'));
      final result = assembled(
        assemblePolicyInput(
          ledger.history('2026-02-10'),
          planning: PlanningInputs(
            benchmarks: [
              price('2026-01-05'),
              price('2026-02-01'),
              price('2026-02-10'),
            ],
          ),
        ),
      );
      expect(codes(result), isEmpty, reason: '${result.issues}');
      final timeline = evaluated(result).timeline;
      final byDate = {
        for (final p in timeline)
          p.date.gregorian.toIso(): {
            for (final c in p.contributions)
              if (c.mode != SelectionMode.excluded) c.accountId,
          },
      };
      expect(byDate['2026-01-05'], {'port'});
      expect(byDate['2026-02-01'], {'h1', 'h2'});
      expect(timeline.last.base, satang(10100000));
    });

    test('an unreconciled switch or an unchosen representation gives '
        'representationUnresolved', () {
      final unreconciled = portfolio()
        ..represent('r1', 'grp', '2026-01-05', Representation.total)
        ..represent('r2', 'grp', '2026-02-01', Representation.holdings);
      expect(
        codes(assemblePolicyInput(unreconciled.history('2026-02-10'))),
        contains(PlanningInputIssueCode.representationUnresolved),
      );
      final unchosen = portfolio();
      final result = assemblePolicyInput(unchosen.history('2026-02-10'));
      expect(
        codes(result),
        contains(PlanningInputIssueCode.representationUnresolved),
      );
      // Unchosen: no member counts.
      final input = assembled(result).input;
      expect(input.selections.map((s) => s.mode).toSet(), {
        SelectionMode.excluded,
      });
    });
  });

  group('selections, review items and unknowns', () {
    test('a specified selection is stale after +1,000 then -1,000', () {
      final ledger = LedgerBuilder()..account('cash', type: AccountType.cash);
      ledger
        ..opening('o', 'cash', 50000000, dateOnlyOn('2026-01-05'))
        ..select(
          's',
          'cash',
          '2026-01-06',
          SelectionMode.specified,
          specified: 40000000,
        )
        ..income('plus', 'cash', 100000, dateOnlyOn('2026-01-07'))
        ..expense('minus', 'cash', 100000, dateOnlyOn('2026-01-08'));
      final result = evaluated(
        assembled(
          assemblePolicyInput(
            ledger.history('2026-01-10'),
            planning: PlanningInputs(benchmarks: [price('2026-01-05')]),
          ),
        ),
      );
      final last = result.timeline.last;
      expect(last.base, isNull, reason: 'never the old amount, never zero');
      expect(last.reasons, contains(ReviewReason.staleSelection));
      final atSelection = result.timeline.firstWhere(
        (p) => p.date.gregorian == d('2026-01-06'),
      );
      expect(atSelection.base, satang(40000000));
    });

    // Final review F2: a backdated expense leaves a specified amount above
    // the owned balance on its own date; the input stays available.
    test('a specified amount above the owned balance on its date is '
        'undecided with a stale ledgerReviewOpen issue, so the view needs '
        'review instead of being unavailable', () {
      final ledger = LedgerBuilder()..account('bank');
      ledger
        ..opening('o', 'bank', 10000000, dateOnlyOn('2026-01-01'))
        ..select(
          's',
          'bank',
          '2026-01-05',
          SelectionMode.specified,
          specified: 9000000,
        )
        ..expense('late', 'bank', 5000000, dateOnlyOn('2026-01-03'));
      final result = assemblePolicyInput(
        ledger.history('2026-01-10'),
        planning: PlanningInputs(benchmarks: [price('2026-01-01')]),
      );
      final input = assembled(result);
      final selection = input.input.selections.single;
      expect(selection.mode, SelectionMode.undecided);
      expect(selection.specifiedAmount, isNull);
      expect(
        input.issues,
        contains(
          const PlanningInputIssue(PlanningInputIssueCode.ledgerReviewOpen, [
            'staleSelection',
            'bank',
            '2026-01-05',
          ]),
        ),
      );
      final view = evaluatePlanning(result);
      expect(view.inputErrors, isEmpty);
      expect(view.result, isNotNull);
      expect(view.displayStatus, ZakatStatus.needsReview);

      // The same amount within the owned balance stays specified.
      final fits = LedgerBuilder()..account('bank');
      fits
        ..opening('o', 'bank', 10000000, dateOnlyOn('2026-01-01'))
        ..select(
          's',
          'bank',
          '2026-01-05',
          SelectionMode.specified,
          specified: 9000000,
        );
      final kept = assembled(assemblePolicyInput(fits.history('2026-01-10')));
      expect(kept.input.selections.single.mode, SelectionMode.specified);
      expect(codes(kept), isEmpty);
    });

    test('a selection correction never conflicts; conflicting same-date '
        'choices are undecided with ledgerReviewOpen', () {
      final ledger = LedgerBuilder()..account('bank');
      ledger
        ..opening('o', 'bank', 50000000, dateOnlyOn('2026-01-05'))
        ..select('s1', 'bank', '2026-01-05', SelectionMode.excluded)
        ..select('s2', 'bank', '2026-01-05', SelectionMode.full, prior: 's1');
      final corrected = assembled(
        assemblePolicyInput(ledger.history('2026-01-10')),
      );
      expect(corrected.input.selections.single.mode, SelectionMode.full);
      expect(codes(corrected), isEmpty);

      ledger.select('s3', 'bank', '2026-01-08', SelectionMode.excluded);
      ledger.select('s4', 'bank', '2026-01-08', SelectionMode.full);
      final conflicted = assembled(
        assemblePolicyInput(ledger.history('2026-01-10')),
      );
      expect(conflicted.input.selections.last.mode, SelectionMode.undecided);
      expect(
        conflicted.issues,
        contains(
          const PlanningInputIssue(PlanningInputIssueCode.ledgerReviewOpen, [
            'conflictingSelection',
            'bank',
            '2026-01-08',
          ]),
        ),
      );
    });

    test('an open 002 review item on an included account gives '
        'ledgerReviewOpen', () {
      final ledger = LedgerBuilder()..account('cash', type: AccountType.cash);
      ledger
        ..opening('o', 'cash', 10000, dateOnlyOn('2026-01-05'))
        ..expense('big', 'cash', 20000, dateOnlyOn('2026-01-06'))
        ..select('s', 'cash', '2026-01-05', SelectionMode.full);
      final result = assemblePolicyInput(ledger.history('2026-01-10'));
      expect(
        result.issues,
        contains(
          const PlanningInputIssue(PlanningInputIssueCode.ledgerReviewOpen, [
            'negativeBalance',
            'cash',
            '2026-01-06',
          ]),
        ),
      );
      // Excluded accounts do not raise it.
      ledger.select(
        'x',
        'cash',
        '2026-01-05',
        SelectionMode.excluded,
        prior: 's',
      );
      expect(
        codes(assemblePolicyInput(ledger.history('2026-01-10'))),
        isNot(contains(PlanningInputIssueCode.ledgerReviewOpen)),
      );
    });

    test('unknown balances stay unknown, never zero', () {
      final ledger = LedgerBuilder()
        ..account('bank')
        ..account('cash', type: AccountType.cash);
      ledger
        ..opening('o', 'bank', 50000000, dateOnlyOn('2026-01-05'))
        // No opening value: the cash balance is unknown.
        ..income('gift', 'cash', 100000, dateOnlyOn('2026-01-06'))
        ..select('sb', 'bank', '2026-01-05', SelectionMode.full)
        ..select('sc', 'cash', '2026-01-05', SelectionMode.full);
      final result = assembled(
        assemblePolicyInput(ledger.history('2026-01-10')),
      );
      final cash = result.balances[const AccountId('cash')];
      expect(cash, isA<UnknownBalance>());
      expect(
        (cash! as UnknownBalance).reason,
        UnknownBalanceReason.noOpeningValue,
      );
      expect(result.balances[const AccountId('bank')], isA<KnownBalance>());
      expect(
        result.issues,
        contains(
          const PlanningInputIssue(PlanningInputIssueCode.ledgerReviewOpen, [
            'unknownBalance',
            'cash',
            '2026-01-06',
          ]),
        ),
      );
      expect(result.unknownBalanceAccounts, {const AccountId('cash')});
    });

    test('a date outside the 003 range is a typed issue, not a crash', () {
      final ledger = LedgerBuilder()..account('bank');
      ledger
        ..opening('old', 'bank', 50000000, dateOnlyOn('1899-12-30'))
        ..income('i', 'bank', 1000, dateOnlyOn('2026-01-06'));
      final result = assemblePolicyInput(ledger.history('2026-01-10'));
      expect(
        result.issues,
        contains(
          const PlanningInputIssue(PlanningInputIssueCode.dateOutOfRange, [
            'old',
            '1899-12-30',
          ]),
        ),
      );
    });

    test('no confirmed history before the as-of date is unavailable with '
        'the 003 input error, never an empty result', () {
      final ledger = LedgerBuilder()..account('bank');
      ledger.opening('o', 'bank', 50000000, dateOnlyOn('2026-01-05'));
      final result = assemblePolicyInput(
        ledger.history('2026-01-10'),
        asOf: d('2026-01-04'),
      );
      expect(result, isA<PolicyInputUnavailable>());
      expect((result as PolicyInputUnavailable).errors.map((e) => e.code), [
        PolicyInputErrorCode.noMovements,
      ]);
    });
  });

  group('determinism', () {
    LedgerBuilder busy({String prefix = ''}) {
      final ledger = LedgerBuilder()
        ..account('bank')
        ..account('cash', type: AccountType.cash)
        ..account('fund', type: AccountType.investment)
        ..account('usd', currency: 'USD');
      ledger
        ..opening('${prefix}ob', 'bank', 30000000, dateOnlyOn('2026-01-05'))
        ..opening('${prefix}oc', 'cash', 100000, dateOnlyOn('2026-01-05'))
        ..opening('${prefix}of', 'fund', 2000000, dateOnlyOn('2026-01-05'))
        ..opening('${prefix}ou', 'usd', 10000, dateOnlyOn('2026-01-05'))
        ..income('${prefix}i1', 'bank', 5000000, dateOnlyOn('2026-02-01'))
        ..expense('${prefix}e1', 'cash', 5000, dateOnlyOn('2026-02-01'))
        ..transfer(
          '${prefix}t1',
          'bank',
          'fund',
          100000,
          dateOnlyOn('2026-02-03'),
        )
        ..observation('${prefix}v1', 'fund', 2500000, dateOnlyOn('2026-02-04'))
        ..select('${prefix}s1', 'bank', '2026-01-05', SelectionMode.full)
        ..select('${prefix}s2', 'cash', '2026-01-05', SelectionMode.full)
        ..select('${prefix}s3', 'fund', '2026-01-05', SelectionMode.excluded)
        ..select('${prefix}s4', 'usd', '2026-01-05', SelectionMode.full)
        ..rate('${prefix}fx', '2026-02-04', 'USD', 'THB', Ratio.ints(35, 1));
      return ledger;
    }

    final prices = [
      price('2026-01-05'),
      price('2026-02-01'),
      price('2026-02-04'),
    ];

    test('the output is identical for shuffled input order', () {
      final reference = describe(
        assembled(
          assemblePolicyInput(
            busy().history('2026-02-04'),
            planning: PlanningInputs(benchmarks: prices),
          ),
        ).input,
      );
      for (final seed in [1, 2, 3, 4, 5]) {
        expect(
          describe(
            assembled(
              assemblePolicyInput(
                busy().history('2026-02-04', seed: seed),
                planning: PlanningInputs(benchmarks: prices.reversed.toList()),
              ),
            ).input,
          ),
          reference,
          reason: 'seed $seed',
        );
      }
    });

    test('opaque IDs never change the evaluation', () {
      PolicyResult run(String prefix) => evaluated(
        assembled(
          assemblePolicyInput(
            busy(prefix: prefix).history('2026-02-04'),
            planning: PlanningInputs(benchmarks: prices),
          ),
        ),
      );
      String summary(PolicyResult r) => [
        r.status.name,
        r.evidence.name,
        r.reasons.map((x) => x.name).join(','),
        r.selectedBase?.minorUnits,
        r.knownSubtotal?.minorUnits,
        for (final p in r.timeline)
          '${p.date} ${p.base?.minorUnits} ${p.classification.name} '
              '${p.transition?.name} ${p.reasons.map((x) => x.name)}',
      ].join('|');
      expect(summary(run('zz')), summary(run('')));
      expect(summary(run('a0')), summary(run('')));
    });
  });

  group('003 fixtures executed through the assembler', () {
    for (final fixture in fx.fixturesOf(document)) {
      final id = fixture['id']! as String;
      test('$id gives the fixture result and timeline', () {
        final ledger = fixtureLedger(fixture);
        final asOf = (fixture['asOf']! as fx.Json)['gregorian']! as String;
        final result = assembled(
          assemblePolicyInput(
            ledger.history(asOf),
            planning: PlanningInputs(
              benchmarks: fixturePrices(document, fixture),
            ),
          ),
        );
        expect(result.issues, isEmpty, reason: '$id issues');
        final evaluation = evaluated(result);
        fx.expectResult(evaluation, fixture['expected']! as fx.Json, id);
        fx.expectTimeline(
          evaluation,
          fixture['expectedTimeline']! as List<Object?>,
          id,
        );
      });
    }

    test('FX-02 variant: 3,999,999 income stays below nisab', () {
      final fixture = fx.fixtureById(document, 'FX-02');
      final variant = (fixture['variants']! as List).single as fx.Json;
      final ledger = fixtureLedger(fixture);
      ledger.revise(
        'FX-02-e1',
        (prior) => ledger.successorOf(
          prior,
          movements: [ledger.move('bank', 3999999, MovementRole.income)],
        ),
      );
      final result = assembled(
        assemblePolicyInput(
          ledger.history('2026-03-10'),
          planning: PlanningInputs(
            benchmarks: fixturePrices(document, fixture),
          ),
        ),
      );
      expect(result.correctedOperations, [const OperationId('FX-02-e1')]);
      fx.expectResult(
        evaluated(result),
        variant['expected']! as fx.Json,
        'FX-02 variant',
      );
    });

    test('FX-11 variant: a same-date 002 FX record converts the USD', () {
      final fixture = fx.fixtureById(document, 'FX-11');
      final variant = (fixture['variants']! as List).single as fx.Json;
      final ledger = fixtureLedger(fixture);
      addFixtureRates(ledger, 'FX-11v', variant['fxRates']! as List);
      final result = assembled(
        assemblePolicyInput(
          ledger.history('2026-03-01'),
          planning: PlanningInputs(
            benchmarks: fixturePrices(document, fixture),
          ),
        ),
      );
      fx.expectResult(
        evaluated(result),
        variant['expected']! as fx.Json,
        'FX-11 variant',
      );
    });

    // Variant 0: income 09:00, expense 18:00. Variant 1 (added by the
    // 2026-10-17 domain review): expense 09:00, income 18:00, which dips
    // below nisab during the day.
    for (final (index, expenseHour, incomeHour) in [(0, 18, 9), (1, 9, 18)]) {
      test('FX-16 variant $index: confirmed instants give the intraday '
          'sequence', () {
        final fixture = fx.fixtureById(document, 'FX-16');
        final variant = (fixture['variants']! as List)[index] as fx.Json;
        final ledger = fixtureLedger(fixture);
        for (final (op, hour) in [
          ('FX-16-e2', expenseHour),
          ('FX-16-e3', incomeHour),
        ]) {
          ledger.revise(
            op,
            (prior) =>
                ledger.successorOf(prior, date: instantOn('2025-06-15', hour)),
          );
        }
        final result = assembled(
          assemblePolicyInput(
            ledger.history('2025-06-15'),
            planning: PlanningInputs(
              benchmarks: fixturePrices(document, fixture),
            ),
          ),
        );
        fx.expectResult(
          evaluated(result),
          variant['expected']! as fx.Json,
          'FX-16 variant $index',
        );
      });
    }
  });

  test('planning application files import no Flutter, dart:io or network '
      'code and use no double', () {
    final files = Directory('lib/features/zakat/application')
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .toList();
    expect(files, isNotEmpty);
    for (final file in files) {
      final code = file.readAsLinesSync().where(
        (l) => !l.trimLeft().startsWith('//'),
      );
      for (final line in code) {
        for (final banned in [
          'package:flutter',
          'dart:io',
          'dart:html',
          'HttpClient',
          'Socket',
          'double',
          'print(',
          'DateTime.now',
        ]) {
          expect(line, isNot(contains(banned)), reason: '${file.path}: $line');
        }
      }
    }
  });
}
