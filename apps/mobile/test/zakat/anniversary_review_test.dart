// 004 T008: the anniversary review itemisation (ACC-06; FR-012, FR-013;
// HWL-08, PRC-03, INV-02). Balances are replayed as of the anniversary,
// never today. Synthetic data; the policy is UNAPPROVED and every amount
// is a provisional planning estimate.
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/money/money.dart';
import 'package:mobile/core/time/effective_date.dart';
import 'package:mobile/features/ledger/domain/accounts.dart';
import 'package:mobile/features/ledger/domain/ledger_models.dart';
import 'package:mobile/features/ledger/domain/selections.dart';
import 'package:mobile/features/zakat/application/anniversary_review.dart';
import 'package:mobile/features/zakat/application/planning_models.dart';
import 'package:mobile/features/zakat/application/policy_input_assembler.dart';
import 'package:mobile/features/zakat/domain/policy_result.dart';

import 'support/fixture_loader.dart' as fx;
import 'support/planning_ledger.dart';

final CalendarDate anniversary = d('2026-01-21');

AnniversaryReview reviewFixture(
  fx.Json document,
  String id, {
  void Function(LedgerBuilder ledger)? change,
  String readAt = '2026-01-21',
}) {
  final fixture = fx.fixtureById(document, id);
  final ledger = fixtureLedger(fixture);
  change?.call(ledger);
  return openAnniversaryReview(
    history: ledger.history(readAt),
    anniversary: anniversary,
    planning: PlanningInputs(benchmarks: fixturePrices(document, fixture)),
  );
}

String describe(AnniversaryReview r) => [
  r.anniversary,
  r.ledgerRevision,
  r.evaluation.displayStatus.name,
  r.evaluation.reasons,
  r.evaluation.inputIssues,
  r.amountKind.name,
  r.formulaBase?.minorUnits,
  r.amount?.minorUnits,
  r.exact,
  r.wasRounded,
  for (final i in r.items)
    '${i.accountId.value} ${_balance(i.owned)} ${i.selectionMode?.name} '
        '${i.specified?.minorUnits} ${i.freshness.name} '
        '${i.contributionStatus.name} ${i.contribution?.minorUnits} '
        '${i.rate?.id} ${i.wasRounded} ${i.lastValuationDate} '
        '${i.confirmation.name} ${i.unresolved}',
].join('\n');

String _balance(AccountBalance b) => switch (b) {
  KnownBalance(:final amount) => '${amount.minorUnits}',
  UnknownBalance(:final reason) => 'unknown:${reason.name}',
};

AnniversaryAccountItem item(AnniversaryReview r, String id) =>
    r.items.singleWhere((i) => i.accountId == AccountId(id));

/// FX-03's history plus an included investment account.
LedgerBuilder withFund(fx.Json document, {bool valuedOnAnniversary = false}) {
  final ledger = fixtureLedger(fx.fixtureById(document, 'FX-03'))
    ..account('fund', type: AccountType.investment);
  ledger
    ..opening('of', 'fund', 1000000, dateOnlyOn('2025-01-05'))
    ..observation('vf0', 'fund', 1000000, dateOnlyOn('2025-03-01'))
    ..select('sf', 'fund', '2025-01-05', SelectionMode.full);
  if (valuedOnAnniversary) {
    ledger.observation('vf', 'fund', 1000000, dateOnlyOn('2026-01-21'));
  }
  return ledger;
}

AnniversaryReview reviewFund(
  fx.Json document,
  LedgerBuilder ledger, {
  Set<AccountId> confirmed = const {},
}) => openAnniversaryReview(
  history: ledger.history('2026-01-21'),
  anniversary: anniversary,
  planning: PlanningInputs(
    benchmarks: fixturePrices(document, fx.fixtureById(document, 'FX-03')),
  ),
  userConfirmed: confirmed,
);

void main() {
  final document = fx.loadFixtureDocument();

  test('balances are replayed as of the anniversary: an expense after it '
      'does not change the FX-03 review (base 40,000,000; amount '
      '1,000,000)', () {
    final plain = reviewFixture(document, 'FX-03');
    expect(plain.formulaBase, satang(40000000));
    expect(plain.amount, satang(1000000));
    expect(plain.amountKind, AmountKind.provisional);
    expect(plain.evaluation.displayStatus, ZakatStatus.dueProvisional);

    final later = reviewFixture(
      document,
      'FX-03',
      readAt: '2026-02-10',
      change: (ledger) =>
          ledger.expense('spend', 'bank', 30000000, dateOnlyOn('2026-02-10')),
    );
    expect(describe(later), describe(plain));
    expect(_balance(item(later, 'bank').owned), '40000000');
  });

  test('the formula and amount match FX-03 and FX-07 (875,001, '
      'rounded)', () {
    final fx03 = reviewFixture(document, 'FX-03');
    expect(fx03.formulaKey, 'zakatPlanningFormulaBaseTimesRate');
    expect(fx03.rate, Ratio.ints(1, 40));
    expect(fx03.exact, Ratio.ints(1000000, 1));
    expect(fx03.wasRounded, isFalse);

    final fx07 = reviewFixture(document, 'FX-07');
    final expected = fx.fixtureById(document, 'FX-07')['expected']! as fx.Json;
    expect(fx07.amount!.minorUnits, expected['zakatMinor']);
    expect(fx07.amount, satang(875001));
    expect(fx07.exact, Ratio.ints(1750001, 2));
    expect(fx07.wasRounded, isTrue);
    expect(fx07.formulaBase, satang(35000020));
    expect(fx07.amountKind, AmountKind.provisional);
    expect(fx07.labelKeys, planningLabelKeys);
    expect(fx07.policyId, 'provisional-2026.1');
    expect(fx07.isCertified, isFalse);
  });

  test('each item shows owned balance, selection, contribution, '
      'conversion, last valuation date, source and unresolved items', () {
    final ledger = withFund(document, valuedOnAnniversary: true)
      ..account('usd', type: AccountType.eWallet, currency: 'USD')
      ..account('cash', type: AccountType.cash)
      ..account('wallet', type: AccountType.eWallet);
    ledger
      ..opening('ou', 'usd', 10000, dateOnlyOn('2025-01-05'))
      ..opening('oc', 'cash', 500000, dateOnlyOn('2025-01-05'))
      ..opening('ow', 'wallet', 70000, dateOnlyOn('2025-01-05'))
      ..select('su', 'usd', '2025-01-05', SelectionMode.full)
      ..select('sc', 'cash', '2025-01-05', SelectionMode.excluded)
      ..select('sw', 'wallet', '2025-01-05', SelectionMode.undecided)
      ..rate('fxA', '2026-01-21', 'USD', 'THB', Ratio.ints(3550, 100));
    final review = reviewFund(document, ledger);

    final bank = item(review, 'bank');
    expect(_balance(bank.owned), '40000000');
    expect(bank.selectionMode, SelectionMode.full);
    expect(bank.contributionStatus, ContributionStatus.included);
    expect(bank.contribution, satang(40000000));
    expect(bank.confirmation, AnniversaryConfirmation.notRequired);
    expect(bank.unresolved, isEmpty);

    final usd = item(review, 'usd');
    expect(usd.contributionStatus, ContributionStatus.included);
    expect(usd.contribution, satang(355000));
    expect(usd.rate!.id, 'fx:fxA');
    expect(usd.wasRounded, isFalse);

    final fund = item(review, 'fund');
    expect(fund.lastValuationDate, anniversary);
    expect(fund.confirmation, AnniversaryConfirmation.observedOnDate);
    expect(fund.contribution, satang(1000000));

    final cash = item(review, 'cash');
    expect(cash.contributionStatus, ContributionStatus.excluded);
    expect(cash.contribution, satang(0), reason: 'an explicit, visible 0');

    final wallet = item(review, 'wallet');
    expect(wallet.contributionStatus, ContributionStatus.undecided);
    expect(wallet.contribution, isNull, reason: 'never zero');
    expect(wallet.unresolved, [AccountReviewFlag.undecided]);
    expect(review.amountKind, AmountKind.none);
    expect(review.evaluation.displayStatus, ZakatStatus.needsReview);
  });

  test('a missing same-date rate and a stale amount are unresolved, never '
      'zero', () {
    final ledger = fixtureLedger(fx.fixtureById(document, 'FX-03'))
      ..account('usd', type: AccountType.eWallet, currency: 'USD')
      ..account('cash', type: AccountType.cash);
    ledger
      ..opening('ou', 'usd', 10000, dateOnlyOn('2025-01-05'))
      ..opening('oc', 'cash', 500000, dateOnlyOn('2025-01-05'))
      ..select('su', 'usd', '2025-01-05', SelectionMode.full)
      ..select(
        'sc',
        'cash',
        '2025-01-05',
        SelectionMode.specified,
        specified: 100000,
      )
      ..expense('c1', 'cash', 100, dateOnlyOn('2025-06-01'));
    final review = reviewFund(document, ledger);
    expect(
      item(review, 'usd').contributionStatus,
      ContributionStatus.missingFx,
    );
    expect(item(review, 'usd').unresolved, [AccountReviewFlag.missingFx]);
    expect(item(review, 'usd').contribution, isNull);
    final cash = item(review, 'cash');
    expect(cash.contributionStatus, ContributionStatus.stale);
    expect(cash.freshness, SelectionFreshness.stale);
    expect(cash.specified, satang(100000));
    expect(cash.contribution, isNull);
  });

  group('investment values on the anniversary', () {
    test('an included investment with no valuation dated on the anniversary '
        'gives anniversaryValueUnconfirmed', () {
      final review = reviewFund(document, withFund(document));
      final fund = item(review, 'fund');
      expect(fund.lastValuationDate, d('2025-03-01'));
      expect(fund.confirmation, AnniversaryConfirmation.unresolved);
      expect(fund.unresolved, [AccountReviewFlag.anniversaryValueUnconfirmed]);
      expect(
        review.evaluation.inputIssues,
        contains(
          const PlanningInputIssue(
            PlanningInputIssueCode.anniversaryValueUnconfirmed,
            ['fund', '2026-01-21'],
          ),
        ),
      );
      expect(review.evaluation.displayStatus, ZakatStatus.needsReview);
      expect(review.amountKind, AmountKind.illustrative);
    });

    test('a 002 valuation on that date clears it', () {
      final review = reviewFund(
        document,
        withFund(document, valuedOnAnniversary: true),
      );
      expect(
        item(review, 'fund').confirmation,
        AnniversaryConfirmation.observedOnDate,
      );
      expect(
        review.evaluation.inputIssues.map((i) => i.code),
        isNot(contains(PlanningInputIssueCode.anniversaryValueUnconfirmed)),
      );
    });

    test('a user confirmation clears it and is recorded as '
        'user-attested', () {
      final review = reviewFund(
        document,
        withFund(document),
        confirmed: {const AccountId('fund')},
      );
      final fund = item(review, 'fund');
      expect(fund.confirmation, AnniversaryConfirmation.userConfirmed);
      expect(fund.isUserAttested, isTrue);
      expect(fund.unresolved, isEmpty);
      expect(review.confirmations, {
        const AccountId('fund'): AnniversaryConfirmation.userConfirmed,
      });
    });

    test('an investment-inclusive base gives an illustrative amount that '
        'needs review (INV-02, the FX-14 reason)', () {
      final review = reviewFund(
        document,
        withFund(document, valuedOnAnniversary: true),
      );
      expect(review.evaluation.inputIssues, isEmpty);
      expect(review.assessment!.status, ZakatStatus.needsReview);
      expect(review.evaluation.reasons, [ReviewReason.declaredInvestment]);
      expect(review.amountKind, AmountKind.illustrative);
      expect(review.formulaBase, satang(41000000));
      expect(review.amount, satang(1025000));
      expect(review.evaluation.displayStatus, ZakatStatus.needsReview);
    });
  });

  test('no code path reads today\'s balance for a past anniversary', () {
    final ledger = withFund(document, valuedOnAnniversary: true);
    final atAnniversary = reviewFund(document, ledger);
    ledger
      ..income('later', 'bank', 99900000, dateOnlyOn('2026-03-01'))
      ..observation('vlater', 'fund', 5000000, dateOnlyOn('2026-03-02'))
      ..select('sl', 'bank', '2026-03-03', SelectionMode.excluded);
    final readLater = openAnniversaryReview(
      history: ledger.history('2026-04-01'),
      anniversary: anniversary,
      planning: PlanningInputs(
        benchmarks: fixturePrices(document, fx.fixtureById(document, 'FX-03')),
      ),
    );
    expect(describe(readLater), describe(atAnniversary));
    expect(readLater.asOf, anniversary);
  });

  test('a future or not-yet-reached anniversary date is rejected', () {
    final ledger = fixtureLedger(fx.fixtureById(document, 'FX-03'));
    expect(
      () => openAnniversaryReview(
        history: ledger.history('2026-01-20'),
        anniversary: anniversary,
      ),
      throwsArgumentError,
    );
  });
}
