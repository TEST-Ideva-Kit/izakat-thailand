// T010: anniversary estimate (1/40, half-up once per assessment) and
// assessments that later events cannot erase (HWL-08, PRC-02..03, RCP-01,
// DEB-01..05). Provisional, unapproved, synthetic.
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/money/money.dart';
import 'package:mobile/features/ledger/domain/selections.dart';
import 'package:mobile/features/zakat/domain/benchmark.dart';
import 'package:mobile/features/zakat/domain/policy_input.dart';
import 'package:mobile/features/zakat/domain/policy_result.dart';
import 'package:mobile/features/zakat/domain/policy_version.dart';
import 'package:mobile/features/zakat/domain/zakat_estimate.dart';

import 'support/fixture_loader.dart';

ZakatEstimate _estimate(int baseMinor) => (estimateZakat(
  baht(baseMinor),
  provisional2026_1.parameters.zakatRate,
) as MoneyOk<ZakatEstimate>).value;

BenchmarkPrice _gram(String day) => BenchmarkPrice.tryCreate(
  date: date(day),
  price: baht(400000),
  unit: BenchmarkUnit.fineGram,
  source: 'synthetic',
  userSupplied: true,
)!;

void main() {
  final document = loadFixtureDocument();
  FixtureParts parts(String id) =>
      partsFromJson(document, fixtureById(document, id));
  Json expectedOf(String id) => fixtureById(document, id)['expected']! as Json;

  group('estimateZakat', () {
    test('40,000,000 gives 1,000,000 exactly, not rounded', () {
      final e = _estimate(40000000);
      expect(e.amount, baht(1000000));
      expect(e.exact, Ratio.ints(1000000, 1));
      expect(e.wasRounded, isFalse);
    });

    test('35,000,020 gives exact 1750001/2 and 875,001 half-up', () {
      final e = _estimate(35000020);
      expect(e.exact, Ratio.ints(1750001, 2));
      expect(e.amount, baht(875001));
      expect(e.wasRounded, isTrue);
    });

    test('35,000,050 gives exact 3500005/4 and 875,001', () {
      final e = _estimate(35000050);
      expect(e.exact, Ratio.ints(3500005, 4));
      expect(e.amount, baht(875001));
      expect(e.wasRounded, isTrue);
    });

    test('rounding happens once on the total, never per account', () {
      // Two accounts of 20 satang: per-account rounding would give
      // round(0.5) + round(0.5) = 2; the total 40 / 40 gives exactly 1.
      expect(_estimate(20 + 20).amount, baht(1));
      expect(_estimate(20).amount, baht(1));
      expect(_estimate(19).amount, baht(0));
      expect(_estimate(59).amount, baht(1));
      expect(_estimate(60).amount, baht(2));
    });

    test('a negative or overflowing base is rejected', () {
      expect(
        estimateZakat(baht(-1), provisional2026_1.parameters.zakatRate),
        isA<MoneyFailure<ZakatEstimate>>(),
      );
    });
  });

  test('FX-03: 1,000,000 not rounded; next hawl starts 2026-01-21', () {
    final result = evaluateOk(parts('FX-03').toInput());
    expectResult(result, expectedOf('FX-03'), 'FX-03');
    expect(result.status, ZakatStatus.dueProvisional);
    expect(result.zakat!.wasRounded, isFalse);
    expect(result.nextHawlStart!.gregorian, date('2026-01-21'));
    final assessment = result.assessments.single;
    expect(assessment.hawlStart.gregorian, date('2025-02-01'));
    expect(assessment.evidence, EvidenceQuality.supportedByRecords);
    expect(assessment.threshold.ceiling, baht(34000000));
  });

  test('FX-07: exact 1750001/2 gives 875,001, rounded', () {
    final result = evaluateOk(parts('FX-07').toInput());
    expectResult(result, expectedOf('FX-07'), 'FX-07');
    expect(result.zakat!.exact, Ratio.ints(1750001, 2));
  });

  test('FX-08: 1,225,000 with the three receipts itemised (RCP-01)', () {
    final result = evaluateOk(parts('FX-08').toInput());
    expectResult(result, expectedOf('FX-08'), 'FX-08');
    final receipts = result.assessments.single.receipts;
    expect(receipts.map((r) => r.date.gregorian.toIso()), [
      '2025-05-25',
      '2025-09-25',
      '2025-12-25',
    ]);
    expect(receipts.map((r) => r.category), ['salary', 'salary', 'gift']);
    // RCP-02 is documented data only: it is not a receipt rule here.
    expect(provisional2026_1.receiptRule, ReceiptRule.singleHawl);
    expect(ReceiptRule.values, [ReceiptRule.singleHawl]);
  });

  test('FX-09: belowNisab now; the 1,000,000 assessment persists', () {
    final result = evaluateOk(parts('FX-09').toInput());
    expectResult(result, expectedOf('FX-09'), 'FX-09');
    expect(result.status, ZakatStatus.belowNisab);
    expect(result.zakat, isNull);
    final assessment = result.assessments.single;
    expect(assessment.outstanding, baht(1000000));
    // Not subtracted from the later base (DEB-05).
    expect(result.selectedBase, baht(10000000));
  });

  test('FX-12: 875,001 on the clamped anniversary', () {
    final result = evaluateOk(parts('FX-12').toInput());
    expectResult(result, expectedOf('FX-12'), 'FX-12');
    expect(result.anniversary!.hijri.toIso(), '1448-12-29');
    expect(result.anniversaryDayClamped, isTrue);
  });

  test('two consecutive anniversaries produce two assessments; the first '
      'is not deducted from the second (DEB-05)', () {
    final p = parts('FX-03')
      ..asOf = date('2027-01-11')
      ..benchmarks.add(_gram('2027-01-11'));
    final result = evaluateOk(p.toInput());
    // 1447-08-02 -> 1448-08-02 = 2027-01-11 (1447 is a 355-day year).
    expect(result.assessments.map((a) => a.anniversary.gregorian.toIso()), [
      '2026-01-21',
      '2027-01-11',
    ]);
    expect(result.assessments.map((a) => a.estimate.amount), [
      baht(1000000),
      baht(1000000),
    ]);
    expect(result.assessments.map((a) => a.outstanding), [
      baht(1000000),
      baht(1000000),
    ]);
    expect(result.assessments[1].hawlStart.gregorian, date('2026-01-21'));
    expect(result.status, ZakatStatus.dueProvisional);
    expect(result.nextHawlStart!.gregorian, date('2027-01-11'));
  });

  test('an investment-inclusive base gives needsReview with an illustrative '
      'amount (INV-02)', () {
    final p = FixtureParts(
      asOf: date('2026-01-21'),
      accounts: [
        PolicyAccount(id: 'bank', type: PolicyAccountType.bank, currency: thb),
        PolicyAccount(
          id: 'fund',
          type: PolicyAccountType.investment,
          currency: thb,
        ),
      ],
      movements: [
        for (final (id, account, day, kind, minor) in [
          ('o1', 'bank', '2025-01-05', MovementKind.opening, 20000000),
          ('o2', 'fund', '2025-01-05', MovementKind.opening, 1000000),
          ('i1', 'bank', '2025-02-01', MovementKind.income, 20000000),
        ])
          MovementFact.flow(
            id: id,
            effective: dateOnly(date(day)),
            kind: kind,
            accountId: account,
            amount: baht(minor),
          ),
      ],
      selections: [
        for (final account in ['bank', 'fund'])
          PolicySelection(
            id: 's-$account',
            accountId: account,
            effective: date('2025-01-05'),
            mode: SelectionMode.full,
          ),
      ],
      benchmarks: [
        _gram('2025-01-05'),
        _gram('2025-02-01'),
        _gram('2026-01-21'),
      ],
      fxRates: [],
      assertions: [],
    );
    final result = evaluateOk(p.toInput());
    expect(result.status, ZakatStatus.needsReview);
    expect(result.reasons, [ReviewReason.declaredInvestment]);
    final assessment = result.assessments.single;
    expect(assessment.status, ZakatStatus.needsReview);
    expect(assessment.isIllustrative, isTrue);
    expect(assessment.base, baht(41000000));
    expect(assessment.estimate.amount, baht(1025000));
    expect(result.zakat!.amount, baht(1025000));
    expect(result.isCertified, isFalse);
  });

  test('no debt or earmark deduction exists (DEB-01, DEB-02)', () {
    // The input model has no debt, earmark or deduction kind.
    expect(
      MovementKind.values
          .map((k) => k.name)
          .where(
            (n) =>
                n.contains('debt') ||
                n.contains('deduct') ||
                n.contains('earmark'),
          ),
      isEmpty,
    );
    final result = evaluateOk(parts('FX-03').toInput());
    expect(result.assessments.single.base, result.selectedBase);
    expect(
      result.zakat!.amount,
      _estimate(result.selectedBase!.minorUnits).amount,
    );
  });
}
