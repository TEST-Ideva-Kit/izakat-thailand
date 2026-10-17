// T006: dated benchmark records and the ceiling threshold (NIS-01..06).
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/money/currency_registry.dart';
import 'package:mobile/core/money/money.dart';
import 'package:mobile/core/time/effective_date.dart';
import 'package:mobile/features/zakat/domain/benchmark.dart';
import 'package:mobile/features/zakat/domain/policy_version.dart';

import 'support/fixture_loader.dart';

final PolicyParameters _params = provisional2026_1.parameters;

BenchmarkPrice _price(String day, int minor, {BenchmarkUnit? unit}) =>
    BenchmarkPrice.tryCreate(
      date: date(day),
      price: baht(minor),
      unit: unit ?? BenchmarkUnit.fineGram,
      source: 'synthetic',
      userSupplied: true,
    )!;

NisabThreshold _found(ThresholdLookup lookup) => switch (lookup) {
  ThresholdFound(:final threshold) => threshold,
  ThresholdMissing() => fail('expected a threshold'),
  ThresholdOverflow() => fail('unexpected threshold overflow'),
};

void main() {
  test('4,000.00 and 4,200.00 THB per fine gram', () {
    final t400 = exactNisabThreshold(_price('2026-03-01', 400000), _params);
    expect(t400, Ratio.ints(34000000, 1));
    expect(ceilingOf(t400), BigInt.from(34000000));
    final t420 = exactNisabThreshold(_price('2026-03-01', 420000), _params);
    expect(ceilingOf(t420), BigInt.from(35700000));
  });

  test('Thai 96.5% bar quote: exact ratio and ceiling (FX-13)', () {
    final price = _price('2026-03-01', 5897000, unit: BenchmarkUnit.thaiBar965);
    final exact = exactNisabThreshold(price, _params);
    expect(
      exact,
      Ratio.exact(BigInt.parse('25062250000000'), BigInt.from(735523)),
    );
    expect(ceilingOf(exact), BigInt.from(34074054));
    final threshold = _found(thresholdOn(date('2026-03-01'), [price], _params));
    expect(threshold.ceiling, baht(34074054));
    expect(threshold.exact, exact);
    // NIS-06: B >= ceil(T) is the same as B >= T_exact for integer B.
    expect(meetsNisab(baht(34074053), threshold), isFalse);
    expect(meetsNisab(baht(34074054), threshold), isTrue);
  });

  test('exactly equal meets nisab; one satang less does not', () {
    final threshold = _found(
      thresholdOn(date('2026-03-01'), [_price('2026-03-01', 400000)], _params),
    );
    expect(meetsNisab(baht(34000000), threshold), isTrue);
    expect(meetsNisab(baht(33999999), threshold), isFalse);
  });

  test('ceiling rounds toward +infinity only when inexact', () {
    expect(ceilingOf(Ratio.ints(7, 2)), BigInt.from(4));
    expect(ceilingOf(Ratio.ints(8, 2)), BigInt.from(4));
    expect(ceilingOf(Ratio.ints(1, 3)), BigInt.one);
  });

  group('30-day validity window (NIS-05)', () {
    final prices = [_price('2026-01-01', 400000), _price('2026-02-01', 420000)];

    test('the latest price on or before the date applies', () {
      final t = _found(thresholdOn(date('2026-02-10'), prices, _params));
      expect(t.price.date, date('2026-02-01'));
      expect(t.ageDays, 9);
      expect(t.ceiling, baht(35700000));
      final earlier = _found(thresholdOn(date('2026-01-31'), prices, _params));
      expect(earlier.price.date, date('2026-01-01'));
      expect(earlier.ceiling, baht(34000000));
    });

    test('a price aged 30 days is valid; 31 days is missing', () {
      final at30 = _found(thresholdOn(date('2026-03-03'), prices, _params));
      expect(at30.ageDays, 30);
      expect(
        thresholdOn(date('2026-03-04'), prices, _params),
        isA<ThresholdMissing>(),
      );
    });

    test('no price at all, or only future prices, is missing', () {
      expect(
        thresholdOn(date('2026-01-01'), [], _params),
        isA<ThresholdMissing>(),
      );
      expect(
        thresholdOn(date('2025-12-31'), prices, _params),
        isA<ThresholdMissing>(),
      );
    });

    test('a future-dated price is ignored', () {
      final withFuture = [...prices, _price('2026-02-11', 999999)];
      final t = _found(thresholdOn(date('2026-02-10'), withFuture, _params));
      expect(t.price.date, date('2026-02-01'));
    });
  });

  test('invalid purity, mass, price or currency is rejected', () {
    BenchmarkPrice? make({
      int mass = 1000,
      Ratio? purity,
      int priceMinor = 400000,
      String currency = 'THB',
    }) => BenchmarkPrice.tryCreate(
      date: CalendarDate(2026, 3, 1),
      price: Money(
        CurrencyRegistry.bundled.lookup(currency)!,
        minorUnits: priceMinor,
      ),
      unit: BenchmarkUnit(unitMassMg: mass, purity: purity ?? Ratio.ints(1, 1)),
      source: 'synthetic',
      userSupplied: true,
    );

    expect(make(), isNotNull);
    expect(make(mass: 0), isNull);
    expect(make(mass: -1000), isNull);
    expect(make(purity: Ratio.ints(0, 1)), isNull);
    expect(make(purity: Ratio.ints(-1, 2)), isNull);
    expect(make(purity: Ratio.ints(1001, 1000)), isNull);
    expect(make(purity: Ratio.ints(965, 1000)), isNotNull);
    expect(make(priceMinor: 0), isNull);
    expect(make(priceMinor: -1), isNull);
    expect(make(currency: 'USD'), isNull);
    expect(
      BenchmarkPrice.tryCreate(
        date: CalendarDate(2026, 3, 1),
        price: baht(400000),
        unit: BenchmarkUnit.fineGram,
        source: ' ',
        userSupplied: true,
      ),
      isNull,
    );
  });

  test('benchmark presets match NIS-03', () {
    expect(BenchmarkUnit.fineGram.unitMassMg, 1000);
    expect(BenchmarkUnit.fineGram.purity, Ratio.ints(1, 1));
    expect(BenchmarkUnit.thaiBar965.unitMassMg, 15244);
    expect(BenchmarkUnit.thaiBar965.purity, Ratio.ints(965, 1000));
  });
}
