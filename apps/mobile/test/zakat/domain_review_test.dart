// Regression tests for the independent review of the 003 domain
// (2026-10-17) under the unapproved policy provisional-2026.1. Each group
// reproduces one finding; synthetic data only, nothing here is a ruling.
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/money/money.dart';
import 'package:mobile/core/money/rate_evidence.dart';
import 'package:mobile/core/time/effective_date.dart';
import 'package:mobile/features/ledger/domain/selections.dart';
import 'package:mobile/features/zakat/domain/benchmark.dart';
import 'package:mobile/features/zakat/domain/hawl_evaluator.dart';
import 'package:mobile/features/zakat/domain/hijri_calendar.dart';
import 'package:mobile/features/zakat/domain/policy_input.dart';
import 'package:mobile/features/zakat/domain/policy_result.dart';
import 'package:mobile/features/zakat/domain/policy_version.dart';
import 'package:mobile/features/zakat/domain/selected_base.dart';

import 'support/fixture_loader.dart';

BenchmarkPrice _gram(String day, [int minor = 400000]) =>
    BenchmarkPrice.tryCreate(
      date: date(day),
      price: baht(minor),
      unit: BenchmarkUnit.fineGram,
      source: 'synthetic',
      userSupplied: true,
    )!;

MovementFact _flow(
  String id,
  String day,
  MovementKind kind,
  int minor, {
  String account = 'bank',
  EffectiveDate? effective,
}) => MovementFact.flow(
  id: id,
  effective: effective ?? dateOnly(date(day)),
  kind: kind,
  accountId: account,
  amount: baht(minor),
);

PolicyAccount _bank(String id) =>
    PolicyAccount(id: id, type: PolicyAccountType.bank, currency: thb);

PolicySelection _full(String id, String account, String day) => PolicySelection(
  id: id,
  accountId: account,
  effective: date(day),
  mode: SelectionMode.full,
);

StartAssertion _asserted(String day) => StartAssertion(
  id: 'a1',
  date: date(day),
  source: 'recollection',
  reason: 'user recalls reaching the amount on this date',
);

List<String> _dates(PolicyResult result) =>
    result.timeline.map((p) => p.date.gregorian.toIso()).toList();

void _expectStrictlyIncreasing(PolicyResult result) {
  for (var i = 1; i < result.timeline.length; i++) {
    expect(
      result.timeline[i].date.gregorian.isAfter(
        result.timeline[i - 1].date.gregorian,
      ),
      isTrue,
      reason: 'timeline ${_dates(result)}',
    );
  }
}

List<PolicyInputErrorCode> _codes(FixtureParts p) =>
    switch (PolicyInput.validate(
      asOf: p.asOf,
      reportingCurrency: thb,
      accounts: p.accounts,
      movements: p.movements,
      selections: p.selections,
      benchmarks: p.benchmarks,
      fxRates: p.fxRates,
      assertions: p.assertions,
    )) {
      PolicyInputOk() => [],
      PolicyInputRejected(:final errors) => errors.map((e) => e.code).toList(),
    };

void main() {
  final document = loadFixtureDocument();
  FixtureParts parts(String id) =>
      partsFromJson(document, fixtureById(document, id));

  group('HIGH: an asserted hawl whose anniversary is not after the first '
      'record', () {
    test('P1: FX-05 with an assertion of 2024-06-01 is never back-dated', () {
      final asserted = date('2024-06-01');
      final anniversary = switch (dualDateOfHijri(
        anniversaryOf((toHijri(asserted) as CalendarOk<HijriDate>).value),
      )) {
        CalendarOk(:final value) => value.gregorian,
        CalendarOutOfRange() => fail('out of range'),
      };
      expect(anniversary, date('2025-05-22'));
      final p = parts('FX-05')
        ..assertions = [_asserted('2024-06-01')]
        ..benchmarks.add(_gram('2025-05-22'));
      final result = evaluateOk(p.toInput());
      _expectStrictlyIncreasing(result);
      expect(_dates(result), ['2026-01-05']);
      expect(result.status, ZakatStatus.needsReview);
      expect(result.reasons, [ReviewReason.anniversaryBeforeRecords]);
      expect(result.evidence, EvidenceQuality.incomplete);
      expect(result.assessments, isEmpty);
      expect(result.zakat, isNull);
      // The assertion stays visible next to the review.
      expect(result.hawlStart!.gregorian, asserted);
      expect(result.asOf.gregorian, date('2026-01-05'));
    });

    test('P1b: an anniversary on the first record is not processed twice', () {
      final p = FixtureParts(
        asOf: date('2026-01-05'),
        accounts: [_bank('bank')],
        movements: [
          _flow('o1', '2025-12-25', MovementKind.opening, 50000000),
          _flow('i1', '2026-01-05', MovementKind.income, 1),
        ],
        selections: [_full('s1', 'bank', '2025-12-25')],
        benchmarks: [_gram('2025-12-25'), _gram('2026-01-05')],
        fxRates: [],
        assertions: [_asserted('2025-01-05')],
      );
      final result = evaluateOk(p.toInput());
      _expectStrictlyIncreasing(result);
      expect(_dates(result), ['2025-12-25', '2026-01-05']);
      expect(result.timeline.first.base, baht(50000000));
      expect(result.selectedBase, baht(50000001));
      expect(result.status, ZakatStatus.needsReview);
      expect(result.reasons, [ReviewReason.anniversaryBeforeRecords]);
      expect(result.assessments, isEmpty);
      expect(result.zakat, isNull);
    });

    test('an anniversary after the first record still runs (FX-05 '
        'variant)', () {
      final p = parts('FX-05')..assertions = [_asserted('2025-11-20')];
      final result = evaluateOk(p.toInput());
      expect(result.status, ZakatStatus.hawlRunning);
      expect(result.evidence, EvidenceQuality.userAttested);
    });
  });

  group('MEDIUM: assertionConflict follows HWL-09', () {
    FixtureParts p2(String asserted) => FixtureParts(
      asOf: date('2026-03-01'),
      accounts: [_bank('bank')],
      movements: [
        _flow('o1', '2026-01-05', MovementKind.opening, 20000000),
        _flow('i1', '2026-02-01', MovementKind.income, 20000000),
      ],
      selections: [_full('s1', 'bank', '2026-01-05')],
      benchmarks: [_gram('2026-01-05'), _gram('2026-02-01')],
      fxRates: [],
      assertions: [_asserted(asserted)],
    );

    test('P2: a below-nisab point before the asserted date is no '
        'conflict', () {
      final withAssertion = evaluateOk(p2('2026-02-01').toInput());
      final without = evaluateOk((p2('2026-02-01')..assertions = []).toInput());
      expect(without.status, ZakatStatus.hawlRunning);
      expect(withAssertion.status, without.status);
      expect(withAssertion.reasons, isEmpty);
      expect(withAssertion.evidence, EvidenceQuality.supportedByRecords);
      expect(withAssertion.hawlStart, without.hawlStart);
      expect(withAssertion.hawlStart!.gregorian, date('2026-02-01'));
      expect(withAssertion.anniversary, without.anniversary);
    });

    test('a below-nisab point on or after the asserted date conflicts', () {
      final result = evaluateOk(p2('2026-01-05').toInput());
      expect(result.status, ZakatStatus.needsReview);
      expect(result.reasons, [ReviewReason.assertionConflict]);
    });

    test('a record-supported start on another date conflicts', () {
      final result = evaluateOk(p2('2026-01-20').toInput());
      expect(result.status, ZakatStatus.needsReview);
      expect(result.reasons, [ReviewReason.assertionConflict]);
      expect(result.hawlStart!.gregorian, date('2026-01-20'));
    });
  });

  group('MEDIUM: a confirmed intraday dip below nisab (FX-16 dipping '
      'order)', () {
    FixtureParts dipping({MovementKind first = MovementKind.expense}) {
      final day = date('2025-06-15');
      return parts('FX-16')
        ..movements = [
          for (final m in parts('FX-16').movements)
            if (m.date != day) m,
          _flow(
            'x1',
            '2025-06-15',
            first,
            10000000,
            effective: bangkokInstant(day, 9),
          ),
          _flow(
            'x2',
            '2025-06-15',
            MovementKind.income,
            9000000,
            effective: bangkokInstant(day, 18),
          ),
        ];
    }

    test('P5: an expense dip interrupts; the later income restarts', () {
      final result = evaluateOk(dipping().toInput());
      final last = result.timeline.last;
      expect(last.intradaySequence, [
        baht(36000000),
        baht(26000000),
        baht(35000000),
      ]);
      expect(last.base, baht(35000000));
      expect(last.transition, PointTransition.interrupted);
      expect(result.interruptedOn!.gregorian, date('2025-06-15'));
      expect(result.interruptedHawlStart!.gregorian, date('2025-02-01'));
      expect(result.abandonedAnniversary!.gregorian, date('2026-01-21'));
      expect(result.status, ZakatStatus.hawlRunning);
      expect(result.hawlStart!.gregorian, date('2025-06-15'));
      expect(result.evidence, EvidenceQuality.supportedByRecords);
    });

    test('a dip caused by an unsupported event needs review', () {
      final result = evaluateOk(
        dipping(first: MovementKind.untrackedTransferOut).toInput(),
      );
      expect(result.status, ZakatStatus.needsReview);
      expect(result.reasons, [ReviewReason.incompleteTransfer]);
      expect(result.interruptedOn, isNull);
    });

    test('an attested hawl with a confirmed dip is assertionConflict', () {
      final p = parts('FX-05')
        ..asOf = date('2026-02-01')
        ..assertions = [_asserted('2025-11-20')]
        ..benchmarks.add(_gram('2026-02-01'))
        ..movements.addAll([
          _flow(
            'x1',
            '2026-02-01',
            MovementKind.expense,
            20000000,
            effective: bangkokInstant(date('2026-02-01'), 9),
          ),
          _flow(
            'x2',
            '2026-02-01',
            MovementKind.income,
            20000000,
            effective: bangkokInstant(date('2026-02-01'), 18),
          ),
        ]);
      final result = evaluateOk(p.toInput());
      expect(result.status, ZakatStatus.needsReview);
      expect(result.reasons, [ReviewReason.assertionConflict]);
    });
  });

  group('MEDIUM: a negative owned balance is never a deduction (DEB-01)', () {
    test('P3: the negative account is unknown, not subtracted', () {
      final p = FixtureParts(
        asOf: date('2025-02-01'),
        accounts: [_bank('a'), _bank('b')],
        movements: [
          _flow(
            'o1',
            '2025-01-05',
            MovementKind.opening,
            20000000,
            account: 'a',
          ),
          _flow('o2', '2025-01-05', MovementKind.opening, 0, account: 'b'),
          _flow(
            'i1',
            '2025-02-01',
            MovementKind.income,
            20000000,
            account: 'a',
          ),
          _flow(
            'e1',
            '2025-02-01',
            MovementKind.expense,
            7000000,
            account: 'b',
          ),
        ],
        selections: [
          _full('s1', 'a', '2025-01-05'),
          _full('s2', 'b', '2025-01-05'),
        ],
        benchmarks: [_gram('2025-01-05'), _gram('2025-02-01')],
        fxRates: [],
        assertions: [],
      );
      final result = evaluateOk(p.toInput());
      final last = result.timeline.last;
      expect(last.base, isNull);
      expect(last.knownSubtotal, baht(40000000));
      expect(last.reasons, [ReviewReason.negativeBalance]);
      expect(result.status, ZakatStatus.needsReview);
      expect(result.reasons, [ReviewReason.negativeBalance]);
      expect(result.selectedBase, isNull);
    });

    test('assembleSelectedBase clamps a negative contribution and flags '
        'it', () {
      final base = (assembleSelectedBase(
        positions: [
          AccountPosition(
            accountId: 'a',
            currency: thb,
            owned: baht(40000000),
            mode: SelectionMode.full,
          ),
          AccountPosition(
            accountId: 'b',
            currency: thb,
            owned: baht(-7000000),
            mode: SelectionMode.full,
          ),
        ],
        reporting: thb,
        rates: RateTable(const []),
        rateDates: [date('2025-02-01')],
      ) as MoneyOk<SelectedBase>).value;
      expect(base, isA<UnknownBase>());
      final unknown = base as UnknownBase;
      expect(unknown.reasons, [ReviewReason.negativeBalance]);
      expect(unknown.knownSubtotal, baht(40000000));
    });
  });

  group('MEDIUM: assessments carry the policy status', () {
    test('every assessment has policyStatus unapproved', () {
      final result = evaluateOk(parts('FX-03').toInput());
      expect(result.assessments.single.policyStatus, PolicyStatus.unapproved);
    });
  });

  group('LOW: input validation', () {
    PolicySelection specified(String id, String day, int? minor) =>
        PolicySelection(
          id: id,
          accountId: 'bank',
          effective: date(day),
          mode: SelectionMode.specified,
          specifiedAmount: minor == null ? null : baht(minor),
        );

    test('P4: a specified amount above the owned balance is rejected', () {
      final p = FixtureParts(
        asOf: date('2026-03-01'),
        accounts: [_bank('bank')],
        movements: [_flow('o1', '2026-03-01', MovementKind.opening, 1000)],
        selections: [specified('s1', '2026-03-01', 50000000)],
        benchmarks: [_gram('2026-03-01')],
        fxRates: [],
        assertions: [],
      );
      expect(_codes(p), [PolicyInputErrorCode.invalidSelection]);
      final ok = p..selections = [specified('s1', '2026-03-01', 1000)];
      expect(_codes(ok), isEmpty);
    });

    test('specified mode needs an amount; other modes reject one', () {
      final missing = parts('FX-03')
        ..selections = [specified('s1', '2025-01-05', null)];
      expect(_codes(missing), [PolicyInputErrorCode.invalidSelection]);
      final extra = parts('FX-03')
        ..selections = [
          PolicySelection(
            id: 's1',
            accountId: 'bank',
            effective: date('2025-01-05'),
            mode: SelectionMode.full,
            specifiedAmount: baht(1),
          ),
        ];
      expect(_codes(extra), [PolicyInputErrorCode.invalidSelection]);
    });

    test('assembleSelectedBase treats specified above owned as stale', () {
      final base = (assembleSelectedBase(
        positions: [
          AccountPosition(
            accountId: 'bank',
            currency: thb,
            owned: baht(1000),
            mode: SelectionMode.specified,
            specified: baht(50000000),
          ),
        ],
        reporting: thb,
        rates: RateTable(const []),
        rateDates: [date('2026-03-01')],
      ) as MoneyOk<SelectedBase>).value;
      expect((base as UnknownBase).reasons, [ReviewReason.staleSelection]);
    });

    test('a blank assertion source or reason is rejected', () {
      for (final (source, reason) in [
        ('', 'a reason'),
        ('recollection', '  '),
      ]) {
        final p = parts('FX-05')
          ..assertions = [
            StartAssertion(
              id: 'a1',
              date: date('2025-11-20'),
              source: source,
              reason: reason,
            ),
          ];
        expect(_codes(p), [PolicyInputErrorCode.invalidAssertion]);
      }
    });
  });

  group('LOW: policy, threshold, calendar and arithmetic guards', () {
    test('an approved version may not reuse the id provisional-2026.1', () {
      expect(
        () => PolicyVersion.approved(
          id: 'provisional-2026.1',
          parameters: provisional2026_1.parameters,
          calendarConvention: tabularCivilConvention,
          approval: ApprovalRecord(
            reviewerName: 'Named reviewer',
            qualification: 'Qualified',
            approvalDate: date('2026-10-17'),
            references: const ['ref'],
            approvedFixtureIds: const ['FX-01'],
          ),
        ),
        throwsArgumentError,
      );
    });

    test('a threshold beyond int64 is an overflow, not missingBenchmark', () {
      final huge = BenchmarkPrice.tryCreate(
        date: date('2026-03-01'),
        price: baht(9000000000000000000),
        unit: BenchmarkUnit.fineGram,
        source: 'synthetic',
        userSupplied: true,
      )!;
      expect(
        thresholdOn(date('2026-03-01'), [huge], provisional2026_1.parameters),
        isA<ThresholdOverflow>(),
      );
      final p = parts('FX-01')..benchmarks = [huge];
      expect(
        evaluatePolicy(p.toInput()),
        isA<PolicyEvaluationFailed>().having(
          (f) => f.error,
          'error',
          PolicyEvaluationError.overflow,
        ),
      );
    });

    test('jdnToHijri rejects a day before the epoch', () {
      expect(jdnToHijri(islamicEpochJdn), HijriDate.tryCreate(1, 1, 1));
      expect(() => jdnToHijri(islamicEpochJdn - 1), throwsArgumentError);
    });

    test('sensitivity and the base without investments use wide '
        'arithmetic', () {
      const max = 9223372036854775807;
      final base = KnownBase(
        total: baht(max),
        investmentPart: baht(-1),
        flaggedPart: baht(0),
        contributions: const [],
      );
      expect(base.sensitivityReasons(baht(max)), isEmpty);
      expect(base.withoutInvestments, isNull);
    });

    test('conflicting same-date rates are conflictingFxRates', () {
      RateEvidence rate(String id, int numerator) => RateEvidence(
        id: id,
        rate: (FxRate.of(
          usd,
          thb,
          Ratio.ints(numerator, 100),
        ) as MoneyOk<FxRate>).value,
        asOf: date('2026-03-01'),
        origin: RateOrigin.userSupplied,
        source: 'user-entered',
        recordedAtUtc: DateTime.utc(2026, 10, 17),
      );
      final base = (assembleSelectedBase(
        positions: [
          AccountPosition(
            accountId: 'usdWallet',
            currency: usd,
            owned: Money(usd, minorUnits: 150000),
            mode: SelectionMode.full,
          ),
        ],
        reporting: thb,
        rates: RateTable([rate('r1', 3500), rate('r2', 3600)]),
        rateDates: [date('2026-03-01')],
      ) as MoneyOk<SelectedBase>).value;
      expect((base as UnknownBase).reasons, [ReviewReason.conflictingFxRates]);
      expect(base.unconverted, [Money(usd, minorUnits: 150000)]);
    });

    test('B_min is the lowest candidate with a same-day target', () {
      final p = FixtureParts(
        asOf: date('2025-06-15'),
        accounts: [_bank('bank')],
        movements: [
          _flow('o1', '2025-01-05', MovementKind.opening, 30000000),
          _flow('i1', '2025-02-01', MovementKind.income, 70000000),
          _flow('e1', '2025-06-15', MovementKind.expense, 30000000),
          MovementFact.target(
            id: 'r1',
            effective: dateOnly(date('2025-06-15')),
            kind: MovementKind.reconciliation,
            accountId: 'bank',
            target: baht(80000000),
          ),
        ],
        selections: [_full('s1', 'bank', '2025-01-05')],
        benchmarks: [
          _gram('2025-01-05'),
          _gram('2025-02-01'),
          _gram('2025-06-15'),
        ],
        fxRates: [],
        assertions: [],
      );
      final last = evaluateOk(p.toInput()).timeline.last;
      expect(last.base, baht(80000000));
      expect(last.baseMin, baht(70000000));
    });
  });
}
