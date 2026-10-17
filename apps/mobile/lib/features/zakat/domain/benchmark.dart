/// Dated benchmark prices and the nisab threshold (NIS-01 to NIS-06).
///
/// `T_exact = nisabMassMg × nisabPurity × priceMinor / (unitMassMg × purity)`
/// as an exact rational; the threshold is its ceiling in THB minor units.
/// Prices are user-entered or synthetic (NIS-04); none is inferred,
/// interpolated, carried beyond its window or defaulted to zero.
library;

import '../../../core/money/money.dart';
import '../../../core/time/effective_date.dart';
import 'hijri_calendar.dart';
import 'policy_version.dart';

/// The mass and purity a price is quoted for (NIS-03).
final class BenchmarkUnit {
  const BenchmarkUnit({required this.unitMassMg, required this.purity});

  /// One gram of fine gold.
  static final BenchmarkUnit fineGram = BenchmarkUnit(
    unitMassMg: 1000,
    purity: Ratio.ints(1, 1),
  );

  /// One baht-weight (15.244 g) of 96.5% bar gold. Not the ornament weight.
  static final BenchmarkUnit thaiBar965 = BenchmarkUnit(
    unitMassMg: 15244,
    purity: Ratio.ints(965, 1000),
  );

  final int unitMassMg;
  final Ratio purity;

  bool get isValid =>
      unitMassMg > 0 &&
      purity.isPositive &&
      purity.compareTo(Ratio.ints(1, 1)) <= 0;
}

/// One dated, source-labelled price record.
final class BenchmarkPrice {
  const BenchmarkPrice._({
    required this.date,
    required this.price,
    required this.unit,
    required this.source,
    required this.userSupplied,
  });

  /// Returns null for a non-positive or non-THB price, an invalid unit, or
  /// a blank source.
  static BenchmarkPrice? tryCreate({
    required CalendarDate date,
    required Money price,
    required BenchmarkUnit unit,
    required String source,
    required bool userSupplied,
  }) {
    if (!price.isPositive || price.currency.code != 'THB') return null;
    if (!unit.isValid || source.trim().isEmpty) return null;
    return BenchmarkPrice._(
      date: date,
      price: price,
      unit: unit,
      source: source,
      userSupplied: userSupplied,
    );
  }

  final CalendarDate date;
  final Money price;
  final BenchmarkUnit unit;
  final String source;
  final bool userSupplied;
}

/// The exact nisab value in minor units for [price] (NIS-03).
Ratio exactNisabThreshold(BenchmarkPrice price, PolicyParameters params) =>
    Ratio.exact(
      BigInt.from(params.nisabMassMg) * price.price.wideMinorUnits,
      BigInt.from(price.unit.unitMassMg),
    ) *
    params.nisabPurity *
    Ratio.exact(price.unit.purity.denominator, price.unit.purity.numerator);

/// Smallest integer not less than [value].
BigInt ceilingOf(Ratio value) {
  final quotient = value.numerator ~/ value.denominator;
  final hasRemainder =
      value.numerator.remainder(value.denominator) != BigInt.zero;
  return hasRemainder && !value.isNegative ? quotient + BigInt.one : quotient;
}

/// The threshold at an evaluation point.
final class NisabThreshold {
  const NisabThreshold({
    required this.exact,
    required this.ceiling,
    required this.price,
    required this.ageDays,
  });

  final Ratio exact;

  /// `ceil(exact)` (NIS-06), shown and compared.
  final Money ceiling;

  /// The price record used.
  final BenchmarkPrice price;

  /// Days between the price date and the evaluation point.
  final int ageDays;
}

sealed class ThresholdLookup {
  const ThresholdLookup();
}

final class ThresholdFound extends ThresholdLookup {
  const ThresholdFound(this.threshold);

  final NisabThreshold threshold;
}

/// No price within the validity window: the threshold is unknown
/// (`missingBenchmark`), never zero.
final class ThresholdMissing extends ThresholdLookup {
  const ThresholdMissing();
}

/// The threshold exceeds the int64 minor-unit range. This is an arithmetic
/// failure, never `missingBenchmark`.
final class ThresholdOverflow extends ThresholdLookup {
  const ThresholdOverflow();
}

/// NIS-05: the most recent price on or before [date], at most
/// `benchmarkValidityDays` old. Future-dated prices are ignored.
/// `PolicyInput` admits at most one price per date.
ThresholdLookup thresholdOn(
  CalendarDate date,
  Iterable<BenchmarkPrice> prices,
  PolicyParameters params,
) {
  BenchmarkPrice? latest;
  for (final price in prices) {
    if (price.date.isAfter(date)) continue;
    if (latest == null || price.date.isAfter(latest.date)) latest = price;
  }
  if (latest == null) return const ThresholdMissing();
  final age = daysBetween(latest.date, date);
  if (age > params.benchmarkValidityDays) return const ThresholdMissing();
  final exact = exactNisabThreshold(latest, params);
  final ceiling = Money.fromMinor(latest.price.currency, ceilingOf(exact));
  return switch (ceiling) {
    MoneyOk(:final value) => ThresholdFound(
      NisabThreshold(exact: exact, ceiling: value, price: latest, ageDays: age),
    ),
    MoneyFailure() => const ThresholdOverflow(),
  };
}

/// NIS-06: equal meets nisab. For an integer base, `B >= ceil(T)` is the
/// same as `B >= T_exact`.
bool meetsNisab(Money base, NisabThreshold threshold) =>
    base.minorUnits >= threshold.ceiling.minorUnits;
