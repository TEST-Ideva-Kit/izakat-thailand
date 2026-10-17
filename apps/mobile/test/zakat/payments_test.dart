// 004 T010: payment, ledger link and allocation rules (ACC-09; FR-017 to
// FR-019; DEB-03 to DEB-05). A payment is the user's declaration, not
// proof of distribution or acceptance; "remaining after your allocations"
// is provisional and never an outstanding obligation. Synthetic data.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/time/effective_date.dart';
import 'package:mobile/features/ledger/domain/ledger_models.dart';
import 'package:mobile/features/zakat/application/anniversary_review.dart';
import 'package:mobile/features/zakat/application/payments.dart';
import 'package:mobile/features/zakat/application/planning_models.dart';
import 'package:mobile/features/zakat/application/policy_input_assembler.dart';
import 'package:mobile/features/zakat/application/snapshots.dart';

import 'support/fixture_loader.dart' as fx;
import 'support/planning_ledger.dart';

final CalendarDate today = d('2026-10-17');

T ok<T>(Validated<T> result) => switch (result) {
  Valid(:final value) => value,
  Invalid(:final errors) => fail('expected valid, got $errors'),
};

List<FieldError> errors<T>(Validated<T> result) => switch (result) {
  Valid() => fail('expected field errors'),
  Invalid(:final errors) => errors,
};

void main() {
  final document = fx.loadFixtureDocument();

  AssessmentSnapshot snapshotOf(String fixture, String id) {
    final f = fx.fixtureById(document, fixture);
    final asOf = (f['asOf']! as fx.Json)['gregorian']! as String;
    return buildSnapshot(
      openAnniversaryReview(
        history: fixtureLedger(f).history(asOf),
        anniversary: d(asOf),
        planning: PlanningInputs(benchmarks: fixturePrices(document, f)),
      ),
      id: id,
    );
  }

  late final fx03 = snapshotOf('FX-03', 'snap03');

  final ledger = LedgerBuilder()
    ..account('bank')
    ..account('usd', currency: 'USD');
  ledger
    ..opening('o', 'bank', 50000000, dateOnlyOn('2026-01-05'))
    ..opening('ou', 'usd', 100000, dateOnlyOn('2026-01-05'))
    ..expense('paid', 'bank', 1000000, dateOnlyOn('2026-01-25'))
    ..expense('usdpaid', 'usd', 1000, dateOnlyOn('2026-01-25'))
    ..income('salary', 'bank', 1000, dateOnlyOn('2026-01-25'))
    ..expense('gone', 'bank', 500, dateOnlyOn('2026-01-25'))
    ..voidOperation('gone');
  final history = ledger.history('2026-02-01');
  OperationRevision tip(String id) =>
      ledger.revisions.lastWhere((r) => r.operationId.value == id);

  Validated<PaymentRecord> pay({
    String id = 'pay1',
    String amount = '10,000.00',
    String currency = 'THB',
    String date = '2026-01-25',
    PaymentLedgerLink link = PaymentLedgerLink.none,
    String? linked,
    List<PaymentRecord> payments = const [],
  }) => validatePayment(
    paymentId: id,
    amountText: amount,
    currencyCode: currency,
    effectiveDate: dateOnlyOn(date),
    today: today,
    link: link,
    linkedOperationId: linked == null ? null : OperationId(linked),
    linkedExpense: linked == null
        ? null
        : history.operation(OperationId(linked))?.active,
    payments: payments,
  );

  group('payments', () {
    test('amount, currency precision and date evidence follow 002 rules', () {
      final p = ok(pay());
      expect(p.amount, satang(1000000));
      expect(p.revision, 1);
      expect(p.state, PaymentState.confirmed);
      expect(p.effectiveDate.timeZoneId, 'Asia/Bangkok');
      expect(errors(pay(amount: '0')), [
        const FieldError('amount', FieldErrorCode.mustBePositive),
      ]);
      expect(errors(pay(amount: '-5')), [
        const FieldError('amount', FieldErrorCode.invalidFormat),
      ]);
      expect(errors(pay(amount: '1.234')), [
        const FieldError('amount', FieldErrorCode.excessPrecision),
      ]);
      expect(errors(pay(currency: 'XYZ')), [
        const FieldError('currency', FieldErrorCode.unsupportedCurrency),
      ]);
      expect(errors(pay(date: '2026-10-18')), [
        const FieldError('effectiveDate', FieldErrorCode.invalidDate),
      ]);
      expect(ok(pay(currency: 'JPY', amount: '1500')).amount.minorUnits, 1500);
    });

    test('existingExpense accepts only a confirmed expense in the same '
        'currency not linked to another confirmed payment', () {
      final linked = ok(
        pay(link: PaymentLedgerLink.existingExpense, linked: 'paid'),
      );
      expect(linked.linkedOperationId, const OperationId('paid'));
      expect(
        errors(pay(link: PaymentLedgerLink.existingExpense, linked: 'salary')),
        [const FieldError('linkedOperationId', FieldErrorCode.invalidLink)],
        reason: 'not an expense',
      );
      expect(
        errors(pay(link: PaymentLedgerLink.existingExpense, linked: 'gone')),
        [const FieldError('linkedOperationId', FieldErrorCode.invalidLink)],
        reason: 'voided',
      );
      expect(
        errors(pay(link: PaymentLedgerLink.existingExpense, linked: 'usdpaid')),
        [
          const FieldError(
            'linkedOperationId',
            FieldErrorCode.currencyMismatch,
          ),
        ],
      );
      expect(
        errors(
          pay(
            id: 'pay2',
            link: PaymentLedgerLink.existingExpense,
            linked: 'paid',
            payments: [linked],
          ),
        ),
        [const FieldError('linkedOperationId', FieldErrorCode.invalidLink)],
        reason: 'one expense links to at most one confirmed payment',
      );
      // Once that payment is voided, the expense can be linked again.
      final voided = ok(voidPayment(prior: linked, reason: 'Recorded twice'));
      ok(
        pay(
          id: 'pay2',
          link: PaymentLedgerLink.existingExpense,
          linked: 'paid',
          payments: [linked, voided],
        ),
      );
      expect(errors(pay(link: PaymentLedgerLink.existingExpense)), [
        const FieldError('linkedOperationId', FieldErrorCode.required),
      ]);
      expect(errors(pay(linked: 'paid')), [
        const FieldError('linkedOperationId', FieldErrorCode.notAllowedForMode),
      ]);
    });

    test('a linked expense is counted once: it maps to the 003 kind '
        'payment and the balance changes once', () {
      final linked = ok(
        pay(link: PaymentLedgerLink.existingExpense, linked: 'paid'),
      );
      final ids = paymentLinkedExpenses([linked]);
      expect(ids, {const OperationId('paid')});
      final assembled = assemblePolicyInput(
        history,
        planning: PlanningInputs(paymentLinkedExpenses: ids),
      ) as AssembledPolicyInput;
      final facts = assembled.input.movements
          .where((m) => m.accountId == 'bank')
          .map((m) => '${m.id} ${m.kind.name} ${m.amount!.minorUnits}')
          .toList();
      expect(facts, [
        'op:o opening 50000000',
        'op:paid payment 1000000',
        'op:salary income 1000',
      ]);
      expect(assembled.issues, isEmpty, reason: '${assembled.issues}');
      // A payment without a link has no balance effect at all.
      final unlinked = ok(pay(id: 'cash1'));
      expect(paymentLinkedExpenses([unlinked]), isEmpty);
      expect(paymentLedgerState(unlinked, null).reflectedInBalances, isFalse);
    });

    test('revise and void keep history; a voided linked expense gives '
        'linkedExpenseVoided and the payment stays', () {
      final p1 = ok(
        pay(link: PaymentLedgerLink.existingExpense, linked: 'paid'),
      );
      expect(paymentLedgerState(p1, tip('paid')).reflectedInBalances, isTrue);
      expect(
        errors(revisePayment(prior: p1, amountText: '9,000.00', reason: ' ')),
        [const FieldError('reason', FieldErrorCode.required)],
      );
      final p2 = ok(
        revisePayment(prior: p1, amountText: '9,000.00', reason: 'Typo'),
      );
      expect([p2.revision, p2.priorRevision], [2, 1]);
      expect(p2.amount, satang(900000));
      expect(p1.amount, satang(1000000), reason: 'never edited');

      final voidedTip = ledger.successorOf(
        tip('paid'),
        state: RecordState.voided,
      );
      final state = paymentLedgerState(p2, voidedTip);
      expect(state.linkedExpenseVoided, isTrue);
      expect(state.reflectedInBalances, isFalse);
      expect(currentPayments([p1, p2]).single.revision, 2);
    });
  });

  group('allocations', () {
    PaymentRecord payment({
      String date = '2026-01-25',
      String amount = '10,000.00',
      String currency = 'THB',
    }) => ok(pay(date: date, amount: amount, currency: currency));

    test('same-currency only; over-allocation is rejected; a snapshot '
        'with amount kind none cannot receive one', () {
      final p = payment();
      final a1 = ok(
        validateAllocation(
          id: 'al1',
          payment: p,
          snapshot: fx03,
          amountText: '6,000.00',
          allocations: const [],
        ),
      );
      expect(a1.amount, satang(600000));
      expect(
        errors(
          validateAllocation(
            id: 'al2',
            payment: p,
            snapshot: fx03,
            amountText: '4,000.01',
            allocations: [a1],
          ),
        ),
        [const FieldError('amount', FieldErrorCode.exceedsRemaining)],
      );
      final usd = payment(currency: 'USD', amount: '300.00');
      expect(
        errors(
          validateAllocation(
            id: 'al3',
            payment: usd,
            snapshot: fx03,
            amountText: '300.00',
            allocations: const [],
          ),
        ),
        [const FieldError('snapshotId', FieldErrorCode.currencyMismatch)],
      );
      final below = snapshotOf('FX-01', 'snap01');
      expect(below.amountKind, AmountKind.none);
      expect(
        errors(
          validateAllocation(
            id: 'al4',
            payment: p,
            snapshot: below,
            amountText: '1.00',
            allocations: const [],
          ),
        ),
        [const FieldError('snapshotId', FieldErrorCode.notAllowedForMode)],
      );
    });

    test('a payment dated before the anniversary needs an explicit '
        'confirmation that adds advancePayment (DEB-03)', () {
      final early = payment(date: '2026-01-10');
      expect(
        errors(
          validateAllocation(
            id: 'al1',
            payment: early,
            snapshot: fx03,
            amountText: '10,000.00',
            allocations: const [],
          ),
        ),
        [
          const FieldError(
            'advancePaymentConfirmation',
            FieldErrorCode.required,
          ),
        ],
      );
      final confirmed = ok(
        validateAllocation(
          id: 'al1',
          payment: early,
          snapshot: fx03,
          amountText: '10,000.00',
          allocations: const [],
          confirmAdvancePayment: true,
        ),
      );
      expect(confirmed.reviewNote, AllocationReviewNote.advancePayment);
    });

    test('remaining after your allocations follows invariant 8, including '
        'allocated more than the estimate', () {
      final p = payment();
      final a1 = ok(
        validateAllocation(
          id: 'al1',
          payment: p,
          snapshot: fx03,
          amountText: '10,000.00',
          allocations: const [],
        ),
      );
      final exact = summarizeAllocations(fx03, [a1], [p]);
      expect(exact.allocatedTotal, satang(1000000));
      expect(exact.remainingAfterYourAllocations, satang(0));
      expect(exact.allocatedMoreThanEstimate, isFalse);
      expect(exact.isProvisional, isTrue);
      expect(exact.allocationRulesApproved, isFalse);

      final big = payment(amount: '12,000.00');
      final a2 = ok(
        validateAllocation(
          id: 'al2',
          payment: big,
          snapshot: fx03,
          amountText: '12,000.00',
          allocations: const [],
        ),
      );
      final over = summarizeAllocations(fx03, [a2], [big]);
      expect(over.remainingAfterYourAllocations, satang(-200000));
      expect(over.allocatedMoreThanEstimate, isTrue, reason: 'not clamped');

      final withdrawn = ok(withdrawAllocation(allocation: a2, id: 'al3'));
      final after = summarizeAllocations(fx03, [a2, withdrawn], [big]);
      expect(after.allocatedTotal, satang(0));
      expect(after.remainingAfterYourAllocations, satang(1000000));

      final below = snapshotOf('FX-01', 'snap01');
      expect(
        summarizeAllocations(
          below,
          const [],
          const [],
        ).remainingAfterYourAllocations,
        isNull,
        reason: 'shown only for an amount',
      );
    });

    test('a voided payment\'s allocations no longer count and stay '
        'visible for review', () {
      final p = payment();
      final a1 = ok(
        validateAllocation(
          id: 'al1',
          payment: p,
          snapshot: fx03,
          amountText: '10,000.00',
          allocations: const [],
        ),
      );
      final voided = ok(voidPayment(prior: p, reason: 'Not paid after all'));
      final summary = summarizeAllocations(fx03, [a1], [p, voided]);
      expect(summary.allocatedTotal, satang(0));
      expect(summary.remainingAfterYourAllocations, satang(1000000));
      expect(summary.allocatedFromVoidPayment.single.id, 'al1');
      expect(
        errors(
          validateAllocation(
            id: 'al2',
            payment: voided,
            snapshot: fx03,
            amountText: '1.00',
            allocations: [a1],
          ),
        ),
        [const FieldError('paymentId', FieldErrorCode.invalidLink)],
      );
    });
  });

  test('no code or view field names an outstanding obligation', () {
    final code = File('lib/features/zakat/application/payments.dart')
        .readAsLinesSync()
        .where((l) => !l.trimLeft().startsWith('//'))
        .join('\n')
        .toLowerCase();
    for (final word in [
      'outstanding',
      'owe',
      'obligation',
      'settled',
      'accepted',
      'certified',
      'due',
    ]) {
      expect(
        RegExp('\\b$word').hasMatch(code),
        isFalse,
        reason: 'payments.dart must not name "$word"',
      );
    }
  });
}
