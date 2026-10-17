// T008 (input validation, evaluation points, replay) and T009 (cause test
// and hawl state machine) under the unapproved policy provisional-2026.1.
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/money/money.dart';
import 'package:mobile/features/ledger/domain/selections.dart';
import 'package:mobile/features/zakat/domain/benchmark.dart';
import 'package:mobile/features/zakat/domain/policy_input.dart';
import 'package:mobile/features/zakat/domain/policy_result.dart';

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
}) => MovementFact.flow(
  id: id,
  effective: dateOnly(date(day)),
  kind: kind,
  accountId: account,
  amount: baht(minor),
);

PolicyAccount _bankAccount(String id) =>
    PolicyAccount(id: id, type: PolicyAccountType.bank, currency: thb);

PolicySelection _full(String id, String account, String day) => PolicySelection(
  id: id,
  accountId: account,
  effective: date(day),
  mode: SelectionMode.full,
);

List<T> _shuffled<T>(List<T> items, Random random) =>
    [...items]..shuffle(random);

void main() {
  final document = loadFixtureDocument();
  FixtureParts parts(String id) =>
      partsFromJson(document, fixtureById(document, id));
  Json expectedOf(String id) => fixtureById(document, id)['expected']! as Json;

  group('T008 input validation', () {
    List<PolicyInputErrorCode> codes(FixtureParts p) =>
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
          PolicyInputRejected(:final errors) =>
            errors.map((e) => e.code).toList(),
        };

    test('a valid fixture is accepted', () {
      expect(codes(parts('FX-03')), isEmpty);
    });

    test('unknown accounts are rejected', () {
      final p = parts('FX-03')
        ..movements.add(
          _flow('x', '2025-03-01', MovementKind.income, 1, account: 'ghost'),
        );
      expect(codes(p), [PolicyInputErrorCode.unknownAccount]);
      final s = parts('FX-03')
        ..selections.add(_full('sx', 'ghost', '2025-03-01'));
      expect(codes(s), [PolicyInputErrorCode.unknownAccount]);
    });

    test('currency mismatches are rejected', () {
      final p = parts('FX-03')
        ..movements.add(
          MovementFact.flow(
            id: 'x',
            effective: dateOnly(date('2025-03-01')),
            kind: MovementKind.income,
            accountId: 'bank',
            amount: Money(usd, minorUnits: 100),
          ),
        );
      expect(codes(p), [PolicyInputErrorCode.currencyMismatch]);
    });

    test('events after the as-of date are rejected', () {
      final p = parts('FX-03')
        ..movements.add(_flow('x', '2026-01-22', MovementKind.income, 1));
      expect(codes(p), [PolicyInputErrorCode.eventAfterAsOf]);
    });

    test('duplicate IDs are rejected', () {
      final p = parts(
        'FX-03',
      )..movements.add(_flow('FX-03-e0', '2025-03-01', MovementKind.income, 1));
      expect(codes(p), [PolicyInputErrorCode.duplicateId]);
    });

    test('non-positive flow amounts and missing records are rejected', () {
      final p = parts('FX-03')
        ..movements.add(_flow('x', '2025-03-01', MovementKind.expense, -5));
      expect(codes(p), [PolicyInputErrorCode.invalidMovement]);
      final empty = parts('FX-03')..movements.clear();
      expect(codes(empty), [PolicyInputErrorCode.noMovements]);
    });
  });

  group('T008 evaluation points', () {
    test('event, selection, benchmark and as-of dates are points', () {
      final p = parts('FX-04')..asOf = date('2026-03-05');
      final result = evaluateOk(p.toInput());
      expect(result.timeline.map((t) => t.date.gregorian.toIso()), [
        '2026-01-05',
        '2026-02-01',
        '2026-03-01',
        '2026-03-05',
      ]);
      final scope = evaluateOk(parts('FX-15').toInput());
      expect(scope.timeline.last.date.gregorian, date('2025-06-01'));
    });

    test('an anniversary becomes a point when it is reached', () {
      final p = parts('FX-03')
        ..asOf = date('2026-02-01')
        ..benchmarks = [
          _gram('2025-01-05'),
          _gram('2025-02-01'),
          _gram('2026-01-01'),
          _gram('2026-02-01'),
        ];
      final result = evaluateOk(p.toInput());
      expect(result.timeline.map((t) => t.date.gregorian.toIso()), [
        '2025-01-05',
        '2025-02-01',
        '2026-01-01',
        '2026-01-21',
        '2026-02-01',
      ]);
      expect(result.timeline[3].transition, PointTransition.anniversary);
      expect(result.timeline[3].threshold!.price.date, date('2026-01-01'));
      expect(result.status, ZakatStatus.hawlRunning);
      expect(result.hawlStart!.gregorian, date('2026-01-21'));
      expect(result.assessments.single.outstanding, baht(1000000));
    });

    test('closing balances replay the FX-14 transfer and valuation', () {
      final result = evaluateOk(parts('FX-14').toInput());
      Money owned(int point, String account) => result
          .timeline[point]
          .contributions
          .singleWhere((c) => c.accountId == account)
          .original;
      expect(owned(1, 'bank'), baht(29500000));
      expect(owned(1, 'fund'), baht(3500000));
      // The valuation target replaces the balance; it is not added.
      expect(owned(2, 'fund'), baht(4500000));
      expect(owned(2, 'bank'), baht(29500000));
    });

    test('FX-16: B_min for date-only movements of unknown order', () {
      final result = evaluateOk(parts('FX-16').toInput());
      final point = result.timeline.last;
      expect(point.base, baht(35000000));
      expect(point.baseMin, baht(33000000));
      expect(point.classification, Classification.ambiguous);
      expect(point.intradaySequence, isNull);
    });

    test('FX-16 variant: instants give the sequence and no B_min', () {
      final fixture = fixtureById(document, 'FX-16');
      // Variant 0 is the non-dipping order; variant 1 (dipping order) is in
      // domain_review_test.dart and the fixture runner.
      final variant = (fixture['variants']! as List).first as Json;
      final result = evaluateOk(
        variantParts(document, fixture, variant).toInput(),
      );
      final point = result.timeline.last;
      expect(point.intradaySequence, [
        baht(36000000),
        baht(38000000),
        baht(35000000),
      ]);
      expect(point.baseMin, isNull);
      expect(point.classification, Classification.meets);
      expect(result.status, ZakatStatus.hawlRunning);
    });

    test('every timeline matches, independent of input ID order', () {
      final random = Random(20261017);
      for (final fixture in fixturesOf(document)) {
        final id = fixture['id']! as String;
        for (var round = 0; round < 5; round++) {
          final p = partsFromJson(document, fixture);
          p
            ..accounts = _shuffled(p.accounts, random)
            ..movements = _shuffled(p.movements, random)
            ..selections = _shuffled(p.selections, random)
            ..benchmarks = _shuffled(p.benchmarks, random);
          final result = evaluateOk(p.toInput());
          expectTimeline(result, fixture['expectedTimeline']! as List, id);
          expectResult(result, fixture['expected']! as Json, id);
        }
      }
    });
  });

  group('T009 supported starts', () {
    for (final id in ['FX-02', 'FX-04', 'FX-13']) {
      test('$id starts on a supported crossing', () {
        final result = evaluateOk(parts(id).toInput());
        expectResult(result, expectedOf(id), id);
        expect(result.status, ZakatStatus.hawlRunning);
        expect(result.evidence, EvidenceQuality.supportedByRecords);
        expect(result.timeline.last.causeTest!.supported, isTrue);
      });
    }
  });

  group('T009 FX-05 uncertain start', () {
    test('first record above nisab is startUnknown, not the opening', () {
      final result = evaluateOk(parts('FX-05').toInput());
      expectResult(result, expectedOf('FX-05'), 'FX-05');
      expect(result.hawlStart, isNull);
    });

    StartAssertion assertion() => StartAssertion(
      id: 'a1',
      date: date('2025-11-20'),
      source: 'recollection',
      reason: 'user recalls reaching the amount on this date',
    );

    test('a user-attested start runs with userAttested evidence', () {
      final p = parts('FX-05')..assertions = [assertion()];
      final result = evaluateOk(p.toInput());
      expect(result.status, ZakatStatus.hawlRunning);
      expect(result.evidence, EvidenceQuality.userAttested);
      expect(result.hawlStart!.hijri.toIso(), '1447-05-29');
      expect(result.anniversary!.gregorian, date('2026-11-10'));
    });

    test('a later recorded below-nisab point is assertionConflict', () {
      final p = parts('FX-05')
        ..asOf = date('2026-02-01')
        ..assertions = [assertion()]
        ..benchmarks.add(_gram('2026-02-01'))
        ..movements.add(
          _flow('spend', '2026-02-01', MovementKind.expense, 20000000),
        );
      final result = evaluateOk(p.toInput());
      expect(result.status, ZakatStatus.needsReview);
      expect(result.reasons, [ReviewReason.assertionConflict]);
      expect(result.evidence, EvidenceQuality.incomplete);
      // Both remain visible: the attested start is kept on the result.
      expect(result.hawlStart!.gregorian, date('2025-11-20'));
    });
  });

  test('FX-06 interruption, new start and abandoned anniversary', () {
    final result = evaluateOk(parts('FX-06').toInput());
    expectResult(result, expectedOf('FX-06'), 'FX-06');
    expect(result.timeline[2].transition, PointTransition.interrupted);
    expect(result.timeline[2].causeTest!.supported, isTrue);
  });

  for (final (id, reason) in [
    ('FX-10', ReviewReason.benchmarkOnlyCrossing),
    ('FX-14', ReviewReason.declaredInvestment),
    ('FX-15', ReviewReason.scopeChangeOnly),
    ('FX-16', ReviewReason.chronologyUnknown),
  ]) {
    test('$id gives ${reason.name}', () {
      final result = evaluateOk(parts(id).toInput());
      expectResult(result, expectedOf(id), id);
      expect(result.status, ZakatStatus.needsReview);
      expect(result.reasons, [reason]);
      expect(result.interruptedOn, isNull);
    });
  }

  test('review is sticky after a later supported crossing', () {
    final p = parts('FX-10')
      ..asOf = date('2025-08-01')
      ..benchmarks.add(_gram('2025-08-01', 420000))
      ..movements.add(
        _flow('income', '2025-08-01', MovementKind.income, 5000000),
      );
    final result = evaluateOk(p.toInput());
    expect(result.timeline.last.base, baht(40000000));
    expect(result.timeline.last.classification, Classification.meets);
    expect(result.status, ZakatStatus.needsReview);
    expect(result.reasons, [ReviewReason.benchmarkOnlyCrossing]);
  });

  test('reasons follow RES-01 order regardless of input order', () {
    final random = Random(7);
    for (var round = 0; round < 10; round++) {
      final p = parts('FX-15')
        ..benchmarks = [
          _gram('2025-01-05'),
          _gram('2025-02-01'),
          _gram('2025-06-01', 420000),
        ];
      p
        ..selections = _shuffled(p.selections, random)
        ..movements = _shuffled(p.movements, random);
      final result = evaluateOk(p.toInput());
      expect(result.reasons, [
        ReviewReason.scopeChangeOnly,
        ReviewReason.benchmarkOnlyCrossing,
      ]);
    }
  });

  group('transfers between accounts with the same inclusion', () {
    FixtureParts twoAccounts() => FixtureParts(
      asOf: date('2025-06-15'),
      accounts: [_bankAccount('bank'), _bankAccount('savings')],
      movements: [
        _flow('o1', '2025-01-05', MovementKind.opening, 30000000),
        _flow('o2', '2025-01-05', MovementKind.opening, 0, account: 'savings'),
        _flow('i1', '2025-02-01', MovementKind.income, 6000000),
        MovementFact.transfer(
          id: 't1',
          effective: dateOnly(date('2025-06-15')),
          fromAccountId: 'bank',
          toAccountId: 'savings',
          amount: baht(30000000),
        ),
        _flow('i2', '2025-06-15', MovementKind.income, 1000000),
      ],
      selections: [
        _full('s1', 'bank', '2025-01-05'),
        _full('s2', 'savings', '2025-01-05'),
      ],
      benchmarks: [
        _gram('2025-01-05'),
        _gram('2025-02-01'),
        _gram('2025-06-15'),
      ],
      fxRates: [],
      assertions: [],
    );

    test('never change state, even with date-only ordering', () {
      final result = evaluateOk(twoAccounts().toInput());
      final last = result.timeline.last;
      expect(last.base, baht(37000000));
      // The transfer nets to zero; it is not a worst-case decrease.
      expect(last.baseMin, baht(36000000));
      expect(last.classification, Classification.meets);
      expect(last.transition, isNull);
      expect(result.status, ZakatStatus.hawlRunning);
      expect(result.hawlStart!.gregorian, date('2025-02-01'));
    });

    test('an included-to-excluded transfer crossing is scopeChangeOnly', () {
      final p = twoAccounts()
        ..selections.add(
          PolicySelection(
            id: 's3',
            accountId: 'savings',
            effective: date('2025-03-01'),
            mode: SelectionMode.excluded,
          ),
        )
        ..benchmarks.add(_gram('2025-03-01'))
        ..movements.removeWhere((m) => m.id == 'i2');
      final result = evaluateOk(p.toInput());
      expect(result.status, ZakatStatus.needsReview);
      expect(result.reasons, [ReviewReason.scopeChangeOnly]);
      expect(result.interruptedOn, isNull);
    });
  });

  test('an opening of an account added during tracking is startUnknown', () {
    final p = FixtureParts(
      asOf: date('2025-03-01'),
      accounts: [_bankAccount('bank'), _bankAccount('late')],
      movements: [
        _flow('o1', '2025-01-05', MovementKind.opening, 30000000),
        _flow(
          'o2',
          '2025-03-01',
          MovementKind.opening,
          5000000,
          account: 'late',
        ),
      ],
      selections: [
        _full('s1', 'bank', '2025-01-05'),
        _full('s2', 'late', '2025-03-01'),
      ],
      benchmarks: [_gram('2025-01-05'), _gram('2025-03-01')],
      fxRates: [],
      assertions: [],
    );
    final result = evaluateOk(p.toInput());
    expect(result.status, ZakatStatus.needsReview);
    expect(result.reasons, [ReviewReason.startUnknown]);
    expect(result.hawlStart, isNull);
  });

  test('a stale benchmark is missingBenchmark, never extrapolated', () {
    final p = parts('FX-02')
      ..asOf = date('2026-04-01')
      ..movements.add(_flow('x', '2026-04-01', MovementKind.income, 1));
    final result = evaluateOk(p.toInput());
    expect(result.timeline.last.threshold, isNull);
    expect(result.timeline.last.classification, Classification.unknown);
    expect(result.status, ZakatStatus.needsReview);
    expect(result.reasons, [ReviewReason.missingBenchmark]);
    expect(result.threshold, isNull);
  });

  test('a downward reconciliation crossing is adjustmentTiming', () {
    final p = parts('FX-02')
      ..asOf = date('2026-03-20')
      ..movements.add(
        MovementFact.target(
          id: 'r1',
          effective: dateOnly(date('2026-03-20')),
          kind: MovementKind.reconciliation,
          accountId: 'bank',
          target: baht(30000000),
        ),
      );
    final result = evaluateOk(p.toInput());
    expect(result.reasons, [ReviewReason.adjustmentTiming]);
    expect(result.interruptedOn, isNull);
  });

  test('an untracked-transfer crossing is incompleteTransfer', () {
    final p = parts('FX-02')
      ..asOf = date('2026-03-20')
      ..movements.add(
        _flow('u1', '2026-03-20', MovementKind.untrackedTransferOut, 5000000),
      );
    final result = evaluateOk(p.toInput());
    expect(result.reasons, [ReviewReason.incompleteTransfer]);
  });
}
