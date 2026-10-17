/// Exact money: a currency plus signed 64-bit integer minor units.
///
/// Text is parsed digit by digit and never through a binary floating-point
/// value. Multiplication, summation and conversion use arbitrary-precision
/// intermediates and check the signed 64-bit range before producing a value.
library;

import 'currency_registry.dart';

final BigInt _int64Max = BigInt.parse('9223372036854775807');
final BigInt _int64Min = BigInt.parse('-9223372036854775808');

final RegExp _signedAmount = RegExp(
  r'^(-)?(\d{1,3}(?:,\d{3})+|\d+)(?:\.(\d+))?$',
);
final RegExp _decimalRatio = RegExp(r'^(\d+)(?:\.(\d+))?$');

bool _fitsInt64(BigInt value) => value >= _int64Min && value <= _int64Max;

/// Stable, non-financial error codes for money arithmetic and parsing.
enum MoneyErrorCode {
  invalidFormat,
  excessPrecision,
  overflow,
  currencyMismatch,
  nonPositiveRate,
  zeroDenominator,
}

/// Explicit success or failure; arithmetic never wraps or rounds silently.
sealed class MoneyResult<T> {
  const MoneyResult();
}

final class MoneyOk<T> extends MoneyResult<T> {
  const MoneyOk(this.value);

  final T value;
}

final class MoneyFailure<T> extends MoneyResult<T> {
  const MoneyFailure(this.code);

  final MoneyErrorCode code;

  @override
  String toString() => 'MoneyFailure(${code.name})';
}

/// Rounds an exact rational number of minor units half-up (half away from
/// zero), the documented bookkeeping convention for derived amounts.
BigInt roundHalfUp(Ratio exact) {
  final magnitude = exact.numerator.abs();
  var quotient = magnitude ~/ exact.denominator;
  final remainder = magnitude.remainder(exact.denominator);
  if (remainder * BigInt.two >= exact.denominator) {
    quotient += BigInt.one;
  }
  return exact.numerator.isNegative ? -quotient : quotient;
}

/// An exact rational number with a positive denominator, in lowest terms.
final class Ratio implements Comparable<Ratio> {
  Ratio._(this.numerator, this.denominator);

  static Ratio _normalized(BigInt numerator, BigInt denominator) {
    var n = numerator;
    var d = denominator;
    if (d.isNegative) {
      n = -n;
      d = -d;
    }
    final divisor = n.gcd(d);
    if (divisor > BigInt.one) {
      n = n ~/ divisor;
      d = d ~/ divisor;
    }
    return Ratio._(n, d);
  }

  /// Creates a ratio, rejecting a zero denominator.
  static MoneyResult<Ratio> of(BigInt numerator, BigInt denominator) {
    if (denominator == BigInt.zero) {
      return const MoneyFailure(MoneyErrorCode.zeroDenominator);
    }
    return MoneyOk(_normalized(numerator, denominator));
  }

  /// Creates a ratio from integer constants. Throws [ArgumentError] for a zero
  /// denominator because that is a programming error in a constant.
  factory Ratio.ints(int numerator, int denominator) {
    if (denominator == 0) {
      throw ArgumentError.value(denominator, 'denominator', 'must not be zero');
    }
    return _normalized(BigInt.from(numerator), BigInt.from(denominator));
  }

  /// Creates a ratio from wide values known to have a nonzero denominator.
  /// Throws [ArgumentError] otherwise; use [of] for untrusted input.
  factory Ratio.exact(BigInt numerator, BigInt denominator) {
    if (denominator == BigInt.zero) {
      throw ArgumentError.value(denominator, 'denominator', 'must not be zero');
    }
    return _normalized(numerator, denominator);
  }

  /// Parses a nonnegative decimal such as `35.42` exactly.
  static MoneyResult<Ratio> parseDecimal(String text) {
    final match = _decimalRatio.firstMatch(text.trim());
    if (match == null) return const MoneyFailure(MoneyErrorCode.invalidFormat);
    final whole = match.group(1)!;
    final fraction = match.group(2) ?? '';
    return MoneyOk(
      _normalized(
        BigInt.parse('$whole$fraction'),
        BigInt.from(10).pow(fraction.length),
      ),
    );
  }

  final BigInt numerator;
  final BigInt denominator;

  bool get isZero => numerator == BigInt.zero;
  bool get isPositive => numerator > BigInt.zero;
  bool get isNegative => numerator.isNegative;
  bool get isInteger => denominator == BigInt.one;

  Ratio operator *(Ratio other) =>
      _normalized(numerator * other.numerator, denominator * other.denominator);

  /// Reciprocal of a nonzero ratio.
  MoneyResult<Ratio> reciprocal() => of(denominator, numerator);

  @override
  int compareTo(Ratio other) =>
      (numerator * other.denominator).compareTo(other.numerator * denominator);

  @override
  bool operator ==(Object other) =>
      other is Ratio &&
      other.numerator == numerator &&
      other.denominator == denominator;

  @override
  int get hashCode => Object.hash(numerator, denominator);

  @override
  String toString() => '$numerator/$denominator';
}

/// A derived amount with its exact value and rounding disclosure.
final class RoundedMoney {
  const RoundedMoney({
    required this.value,
    required this.exactMinorUnits,
    required this.wasRounded,
  });

  final Money value;

  /// Exact rational minor units before rounding.
  final Ratio exactMinorUnits;

  final bool wasRounded;
}

/// A currency plus signed minor units within the signed 64-bit range.
final class Money implements Comparable<Money> {
  const Money(this.currency, {required this.minorUnits});

  factory Money.zero(Currency currency) => Money(currency, minorUnits: 0);

  /// Creates money from wide minor units, rejecting values outside int64.
  static MoneyResult<Money> fromMinor(Currency currency, BigInt minorUnits) {
    if (!_fitsInt64(minorUnits)) {
      return const MoneyFailure(MoneyErrorCode.overflow);
    }
    return MoneyOk(Money(currency, minorUnits: minorUnits.toInt()));
  }

  /// Parses an optionally negative decimal string with optional thousands
  /// separators (`1,234.50`). Excess fractional digits are rejected.
  static MoneyResult<Money> parse(String text, Currency currency) =>
      _parse(text, currency, allowSign: true);

  /// Parses a positive-direction entry magnitude; any sign is rejected.
  static MoneyResult<Money> parseMagnitude(String text, Currency currency) =>
      _parse(text, currency, allowSign: false);

  static MoneyResult<Money> _parse(
    String text,
    Currency currency, {
    required bool allowSign,
  }) {
    final match = _signedAmount.firstMatch(text.trim());
    if (match == null) return const MoneyFailure(MoneyErrorCode.invalidFormat);
    final negative = match.group(1) != null;
    if (negative && !allowSign) {
      return const MoneyFailure(MoneyErrorCode.invalidFormat);
    }
    final whole = match.group(2)!.replaceAll(',', '');
    final fraction = match.group(3) ?? '';
    if (fraction.length > currency.minorDigits) {
      return const MoneyFailure(MoneyErrorCode.excessPrecision);
    }
    final digits = '$whole${fraction.padRight(currency.minorDigits, '0')}';
    final magnitude = BigInt.parse(digits);
    return fromMinor(currency, negative ? -magnitude : magnitude);
  }

  /// Sums amounts in [currency] with a wide intermediate, checking the int64
  /// boundary once for the aggregate.
  static MoneyResult<Money> sum(Currency currency, Iterable<Money> amounts) {
    var total = BigInt.zero;
    for (final amount in amounts) {
      if (amount.currency != currency) {
        return const MoneyFailure(MoneyErrorCode.currencyMismatch);
      }
      total += BigInt.from(amount.minorUnits);
    }
    return fromMinor(currency, total);
  }

  final Currency currency;
  final int minorUnits;

  BigInt get wideMinorUnits => BigInt.from(minorUnits);

  bool get isZero => minorUnits == 0;
  bool get isNegative => minorUnits < 0;
  bool get isPositive => minorUnits > 0;

  MoneyResult<Money> plus(Money other) {
    if (other.currency != currency) {
      return const MoneyFailure(MoneyErrorCode.currencyMismatch);
    }
    return fromMinor(currency, wideMinorUnits + other.wideMinorUnits);
  }

  MoneyResult<Money> minus(Money other) {
    if (other.currency != currency) {
      return const MoneyFailure(MoneyErrorCode.currencyMismatch);
    }
    return fromMinor(currency, wideMinorUnits - other.wideMinorUnits);
  }

  MoneyResult<Money> negated() => fromMinor(currency, -wideMinorUnits);

  /// Multiplies by an exact ratio and rounds once, half-up, to minor units.
  MoneyResult<RoundedMoney> multiplyByRatio(Ratio ratio) {
    final exact = Ratio._normalized(
      wideMinorUnits * ratio.numerator,
      ratio.denominator,
    );
    final rounded = fromMinor(currency, roundHalfUp(exact));
    return switch (rounded) {
      MoneyOk(:final value) => MoneyOk(
        RoundedMoney(
          value: value,
          exactMinorUnits: exact,
          wasRounded: !exact.isInteger,
        ),
      ),
      MoneyFailure(:final code) => MoneyFailure(code),
    };
  }

  /// Compares amounts of the same currency. Callers validate currency first;
  /// comparing different currencies is a programming error.
  @override
  int compareTo(Money other) {
    if (other.currency != currency) {
      throw ArgumentError.value(other.currency, 'other', 'currency mismatch');
    }
    return minorUnits.compareTo(other.minorUnits);
  }

  /// Canonical, locale-independent decimal text such as `-200.50`.
  String toDecimalString() {
    final wide = wideMinorUnits;
    final digits = wide.abs().toString();
    final sign = wide.isNegative ? '-' : '';
    final scale = currency.minorDigits;
    if (scale == 0) return '$sign$digits';
    final padded = digits.padLeft(scale + 1, '0');
    final split = padded.length - scale;
    return '$sign${padded.substring(0, split)}.${padded.substring(split)}';
  }

  @override
  bool operator ==(Object other) =>
      other is Money &&
      other.currency == currency &&
      other.minorUnits == minorUnits;

  @override
  int get hashCode => Object.hash(currency, minorUnits);

  @override
  String toString() => '${toDecimalString()} ${currency.code}';
}
