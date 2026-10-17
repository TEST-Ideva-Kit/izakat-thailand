// T007: selected-base assembly with FX and selection states (SCO-01..03,
// OWN-01..06, FXR-01..02, INV-02).
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/money/money.dart';
import 'package:mobile/core/money/rate_evidence.dart';
import 'package:mobile/core/time/effective_date.dart';
import 'package:mobile/features/ledger/domain/selections.dart';
import 'package:mobile/features/zakat/domain/benchmark.dart';
import 'package:mobile/features/zakat/domain/policy_input.dart';
import 'package:mobile/features/zakat/domain/policy_result.dart';
import 'package:mobile/features/zakat/domain/selected_base.dart';

import 'support/fixture_loader.dart';

final CalendarDate _day = CalendarDate(2026, 3, 1);

Money _usd(int minor) => Money(usd, minorUnits: minor);

AccountPosition _thb(
  String id,
  int owned,
  SelectionMode? mode, {
  int? specified,
  bool stale = false,
  bool investment = false,
  bool flagged = false,
}) => AccountPosition(
  accountId: id,
  currency: thb,
  owned: baht(owned),
  mode: mode,
  specified: specified == null ? null : baht(specified),
  specifiedStale: stale,
  isInvestment: investment,
  restrictedOrDisputed: flagged,
);

RateEvidence _usdRate(CalendarDate on, int numerator, int denominator) =>
    RateEvidence(
      id: 'rate-${on.toIso()}',
      rate: (FxRate.of(
        usd,
        thb,
        Ratio.ints(numerator, denominator),
      ) as MoneyOk<FxRate>).value,
      asOf: on,
      origin: RateOrigin.userSupplied,
      source: 'user-entered',
      recordedAtUtc: DateTime.utc(2026, 10, 17),
    );

SelectedBase _assemble(
  List<AccountPosition> positions, {
  List<RateEvidence> rates = const [],
}) => (assembleSelectedBase(
  positions: positions,
  reporting: thb,
  rates: RateTable(rates),
  rateDates: [_day],
) as MoneyOk<SelectedBase>).value;

KnownBase _known(SelectedBase base) => switch (base) {
  KnownBase() => base,
  UnknownBase() => fail('expected a known base, got ${base.reasons}'),
};

UnknownBase _unknown(SelectedBase base) => switch (base) {
  UnknownBase() => base,
  KnownBase() => fail('expected an unknown base'),
};

void main() {
  test('full, fresh specified and excluded contribute as defined', () {
    final base = _known(
      _assemble([
        _thb('bank', 20000000, SelectionMode.full),
        _thb('savings', 9000000, SelectionMode.specified, specified: 4000000),
        _thb('cash', 7000000, SelectionMode.excluded),
      ]),
    );
    expect(base.total, baht(24000000));
    final byId = {for (final c in base.contributions) c.accountId: c};
    expect(byId['bank']!.converted, baht(20000000));
    expect(byId['savings']!.converted, baht(4000000));
    // Excluded stays visible with an explicit zero.
    expect(byId['cash']!.converted, baht(0));
    expect(byId['cash']!.mode, SelectionMode.excluded);
  });

  test('undecided gives undecidedSelection with a known subtotal', () {
    final base = _unknown(
      _assemble([
        _thb('bank', 30000000, SelectionMode.full),
        _thb('cash', 5000000, SelectionMode.undecided),
      ]),
    );
    expect(base.reasons, [ReviewReason.undecidedSelection]);
    expect(base.knownSubtotal, baht(30000000));
  });

  test('missing selection history is unknown, never zero (SCO-03)', () {
    final base = _unknown(
      _assemble([
        _thb('bank', 30000000, SelectionMode.full),
        _thb('cash', 5000000, null),
      ]),
    );
    expect(base.reasons, [ReviewReason.undecidedSelection]);
    expect(base.knownSubtotal, baht(30000000));
  });

  test('stale specified gives staleSelection', () {
    final base = _unknown(
      _assemble([
        _thb('bank', 30000000, SelectionMode.full),
        _thb(
          'savings',
          9000000,
          SelectionMode.specified,
          specified: 4000000,
          stale: true,
        ),
      ]),
    );
    expect(base.reasons, [ReviewReason.staleSelection]);
    expect(base.knownSubtotal, baht(30000000));
  });

  test('reasons are ordered by RES-01, not by account order', () {
    final base = _unknown(
      _assemble([
        _thb('z', 1, SelectionMode.specified, specified: 1, stale: true),
        _thb('a', 1, SelectionMode.undecided),
        AccountPosition(
          accountId: 'usd',
          currency: usd,
          owned: _usd(100),
          mode: SelectionMode.full,
        ),
      ]),
    );
    expect(base.reasons, [
      ReviewReason.missingFxRate,
      ReviewReason.undecidedSelection,
      ReviewReason.staleSelection,
    ]);
  });

  group('FX-11 foreign currency', () {
    final bank = _thb('bank', 30000000, SelectionMode.full);

    test('a confirmed zero USD contribution needs no rate', () {
      final base = _known(
        _assemble([
          bank,
          AccountPosition(
            accountId: 'usdWallet',
            currency: usd,
            owned: _usd(0),
            mode: SelectionMode.full,
          ),
        ]),
      );
      expect(base.total, baht(30000000));
    });

    test('a missing same-date rate is missingFxRate, never zero', () {
      final wallet = AccountPosition(
        accountId: 'usdWallet',
        currency: usd,
        owned: _usd(150000),
        mode: SelectionMode.full,
      );
      final base = _unknown(
        _assemble(
          [bank, wallet],
          // A rate on another date is never carried forward.
          rates: [_usdRate(CalendarDate(2026, 2, 28), 3500, 100)],
        ),
      );
      expect(base.reasons, [ReviewReason.missingFxRate]);
      expect(base.knownSubtotal, baht(30000000));
      expect(base.unconverted, [_usd(150000)]);
    });

    test('a same-date rate of 3500/100 gives 5,250,000', () {
      final base = _known(
        _assemble(
          [
            bank,
            AccountPosition(
              accountId: 'usdWallet',
              currency: usd,
              owned: _usd(150000),
              mode: SelectionMode.full,
            ),
          ],
          rates: [_usdRate(_day, 3500, 100)],
        ),
      );
      final usdPart = base.contributions.singleWhere(
        (c) => c.accountId == 'usdWallet',
      );
      expect(usdPart.converted, baht(5250000));
      expect(usdPart.wasRounded, isFalse);
      expect(base.total, baht(35250000));
    });

    test('each foreign contribution is rounded once, half-up', () {
      final base = _known(
        _assemble(
          [
            AccountPosition(
              accountId: 'u1',
              currency: usd,
              owned: _usd(1),
              mode: SelectionMode.full,
            ),
            AccountPosition(
              accountId: 'u2',
              currency: usd,
              owned: _usd(1),
              mode: SelectionMode.full,
            ),
          ],
          rates: [_usdRate(_day, 1, 2)],
        ),
      );
      // 0.5 satang each rounds up to 1; summing first would give 1.
      expect(base.total, baht(2));
      expect(base.contributions.every((c) => c.wasRounded), isTrue);
    });
  });

  test('investment and restricted sensitivity (INV-02, OWN-05)', () {
    final base = _known(
      _assemble([
        _thb('bank', 29500000, SelectionMode.full),
        _thb('fund', 5000000, SelectionMode.full, investment: true),
      ]),
    );
    expect(base.total, baht(34500000));
    expect(base.withoutInvestments, baht(29500000));
    expect(base.sensitivityReasons(baht(34000000)), [
      ReviewReason.declaredInvestment,
    ]);
    // Below either way: not sensitive.
    expect(base.sensitivityReasons(baht(35000000)), isEmpty);

    final flagged = _known(
      _assemble([
        _thb('bank', 30000000, SelectionMode.full),
        _thb('locked', 5000000, SelectionMode.full, flagged: true),
      ]),
    );
    expect(flagged.sensitivityReasons(baht(34000000)), [
      ReviewReason.restrictedOrDisputed,
    ]);
    expect(flagged.sensitivityReasons(baht(30000000)), isEmpty);
  });

  test('FX-14 sensitivity follows the fixture timeline', () {
    // 2026-03-01: 29,500,000 bank + 3,500,000 fund = 33,000,000, below.
    final march1 = _known(
      _assemble([
        _thb('bank', 29500000, SelectionMode.full),
        _thb('fund', 3500000, SelectionMode.full, investment: true),
      ]),
    );
    expect(march1.total, baht(33000000));
    expect(march1.sensitivityReasons(baht(34000000)), isEmpty);
    // 2026-03-15: valuation target 4,500,000 replaces the fund balance.
    final march15 = _known(
      _assemble([
        _thb('bank', 29500000, SelectionMode.full),
        _thb('fund', 4500000, SelectionMode.full, investment: true),
      ]),
    );
    // 34,000,000 (fixtures FX-14 corrected 2026-10-17; was 34,500,000).
    expect(march15.total, baht(34000000));
    expect(march15.withoutInvestments, baht(29500000));
    expect(march15.sensitivityReasons(baht(34000000)), [
      ReviewReason.declaredInvestment,
    ]);
  });

  group('evaluator selection states', () {
    BenchmarkPrice gram(String day) => BenchmarkPrice.tryCreate(
      date: date(day),
      price: baht(400000),
      unit: BenchmarkUnit.fineGram,
      source: 'synthetic',
      userSupplied: true,
    )!;
    MovementFact flow(
      String id,
      String day,
      MovementKind kind,
      int minor,
      String account,
    ) => MovementFact.flow(
      id: id,
      effective: dateOnly(date(day)),
      kind: kind,
      accountId: account,
      amount: baht(minor),
    );

    test('a crossing that depends on a flagged account needs review '
        '(OWN-05)', () {
      final parts = FixtureParts(
        asOf: date('2025-02-01'),
        accounts: [
          PolicyAccount(
            id: 'bank',
            type: PolicyAccountType.bank,
            currency: thb,
          ),
          PolicyAccount(
            id: 'locked',
            type: PolicyAccountType.bank,
            currency: thb,
            restrictedOrDisputed: true,
          ),
        ],
        movements: [
          flow('o1', '2025-01-05', MovementKind.opening, 30000000, 'bank'),
          flow('o2', '2025-01-05', MovementKind.opening, 0, 'locked'),
          flow('i1', '2025-02-01', MovementKind.income, 5000000, 'locked'),
        ],
        selections: [
          for (final account in ['bank', 'locked'])
            PolicySelection(
              id: 's-$account',
              accountId: account,
              effective: date('2025-01-05'),
              mode: SelectionMode.full,
            ),
        ],
        benchmarks: [gram('2025-01-05'), gram('2025-02-01')],
        fxRates: [],
        assertions: [],
      );
      final result = evaluateOk(parts.toInput());
      expect(result.status, ZakatStatus.needsReview);
      expect(result.reasons, [ReviewReason.restrictedOrDisputed]);
      expect(result.hawlStart, isNull);
    });

    test('a specified amount goes stale after any later movement, even if '
        'the balance returns to the same number', () {
      final parts = FixtureParts(
        asOf: date('2025-03-01'),
        accounts: [
          PolicyAccount(
            id: 'savings',
            type: PolicyAccountType.bank,
            currency: thb,
          ),
        ],
        movements: [
          flow('o1', '2025-01-05', MovementKind.opening, 50000000, 'savings'),
          flow('i1', '2025-02-01', MovementKind.income, 1000, 'savings'),
          flow('x1', '2025-03-01', MovementKind.expense, 1000, 'savings'),
        ],
        selections: [
          PolicySelection(
            id: 's1',
            accountId: 'savings',
            effective: date('2025-01-05'),
            mode: SelectionMode.specified,
            specifiedAmount: baht(20000000),
          ),
        ],
        benchmarks: [
          gram('2025-01-05'),
          gram('2025-02-01'),
          gram('2025-03-01'),
        ],
        fxRates: [],
        assertions: [],
      );
      final result = evaluateOk(parts.toInput());
      // Fresh on its own date: the specified amount, not the balance.
      expect(result.timeline.first.base, baht(20000000));
      expect(result.timeline[1].base, isNull);
      expect(result.timeline[1].reasons, [ReviewReason.staleSelection]);
      expect(result.timeline.last.base, isNull);
      expect(result.timeline.last.reasons, [ReviewReason.staleSelection]);
      expect(result.status, ZakatStatus.needsReview);
      expect(result.reasons, [ReviewReason.staleSelection]);
    });
  });

  test('a selection before its effective date is not applied (SCO-03)', () {
    final parts = FixtureParts(
      asOf: date('2025-02-01'),
      accounts: [
        PolicyAccount(id: 'bank', type: PolicyAccountType.bank, currency: thb),
        PolicyAccount(id: 'cash', type: PolicyAccountType.cash, currency: thb),
      ],
      movements: [
        MovementFact.flow(
          id: 'm1',
          effective: dateOnly(date('2025-01-05')),
          kind: MovementKind.opening,
          accountId: 'bank',
          amount: baht(20000000),
        ),
        MovementFact.flow(
          id: 'm2',
          effective: dateOnly(date('2025-01-05')),
          kind: MovementKind.opening,
          accountId: 'cash',
          amount: baht(1000000),
        ),
      ],
      selections: [
        PolicySelection(
          id: 's1',
          accountId: 'bank',
          effective: date('2025-01-05'),
          mode: SelectionMode.full,
        ),
        PolicySelection(
          id: 's2',
          accountId: 'cash',
          effective: date('2025-02-01'),
          mode: SelectionMode.full,
        ),
      ],
      benchmarks: [],
      fxRates: [],
      assertions: [],
    );
    final result = evaluateOk(parts.toInput());
    final first = result.timeline.first;
    expect(first.date.gregorian, date('2025-01-05'));
    expect(first.base, isNull);
    expect(first.knownSubtotal, baht(20000000));
    expect(first.reasons, contains(ReviewReason.undecidedSelection));
    expect(result.status, ZakatStatus.needsReview);
  });
}
