/// Manual, dated FX evidence and exact conversion.
///
/// Rates are positive rationals in major units (quote per one base). They are
/// user-supplied or implied from actual entered amounts; there is no feed.
/// A rate applies only to its explicit as-of date; nothing is carried forward
/// or substituted from a more recent date. Rounding to the reporting currency
/// happens once per contribution, half-up, and those rounded contributions are
/// summed. This is a bookkeeping display convention, not a Zakat policy.
library;

import '../time/effective_date.dart';
import 'currency_registry.dart';
import 'money.dart';

BigInt _scale(Currency currency) => BigInt.from(10).pow(currency.minorDigits);

/// A positive exchange rate: [quotePerBase] units of [quote] per one [base].
final class FxRate {
  const FxRate._(this.base, this.quote, this.quotePerBase);

  static MoneyResult<FxRate> of(Currency base, Currency quote, Ratio rate) {
    if (base.code == quote.code) {
      return const MoneyFailure(MoneyErrorCode.currencyMismatch);
    }
    if (!rate.isPositive) {
      return const MoneyFailure(MoneyErrorCode.nonPositiveRate);
    }
    return MoneyOk(FxRate._(base, quote, rate));
  }

  /// Derives the exact rate implied by two authoritative entered amounts, for
  /// example 3,500 THB out and 100 USD in implies 35 THB per USD.
  static MoneyResult<FxRate> implied({
    required Money baseAmount,
    required Money quoteAmount,
  }) {
    if (!baseAmount.isPositive || !quoteAmount.isPositive) {
      return const MoneyFailure(MoneyErrorCode.nonPositiveRate);
    }
    final ratio = Ratio.of(
      quoteAmount.wideMinorUnits * _scale(baseAmount.currency),
      baseAmount.wideMinorUnits * _scale(quoteAmount.currency),
    );
    return switch (ratio) {
      MoneyOk(:final value) => of(
        baseAmount.currency,
        quoteAmount.currency,
        value,
      ),
      MoneyFailure(:final code) => MoneyFailure(code),
    };
  }

  final Currency base;
  final Currency quote;
  final Ratio quotePerBase;

  /// The same evidence expressed in the opposite direction, exactly.
  FxRate inverse() => FxRate._(
    quote,
    base,
    Ratio.exact(quotePerBase.denominator, quotePerBase.numerator),
  );

  /// Converts [amount] in [base] to [quote], rounding once half-up.
  MoneyResult<ConvertedAmount> convert(Money amount) {
    if (amount.currency != base) {
      return const MoneyFailure(MoneyErrorCode.currencyMismatch);
    }
    final exact =
        Ratio.exact(amount.wideMinorUnits, BigInt.one) *
        quotePerBase *
        Ratio.exact(_scale(quote), _scale(base));
    final converted = Money.fromMinor(quote, roundHalfUp(exact));
    return switch (converted) {
      MoneyOk(:final value) => MoneyOk(
        ConvertedAmount(
          original: amount,
          converted: value,
          rate: this,
          exactMinorUnits: exact,
          wasRounded: !exact.isInteger,
        ),
      ),
      MoneyFailure(:final code) => MoneyFailure(code),
    };
  }

  @override
  bool operator ==(Object other) =>
      other is FxRate &&
      other.base == base &&
      other.quote == quote &&
      other.quotePerBase == quotePerBase;

  @override
  int get hashCode => Object.hash(base, quote, quotePerBase);

  @override
  String toString() => '$quotePerBase ${quote.code}/${base.code}';
}

/// One converted amount with its rounding provenance.
final class ConvertedAmount {
  const ConvertedAmount({
    required this.original,
    required this.converted,
    required this.rate,
    required this.exactMinorUnits,
    required this.wasRounded,
  });

  final Money original;
  final Money converted;
  final FxRate rate;
  final Ratio exactMinorUnits;
  final bool wasRounded;
}

/// Where a rate came from. Every origin is user-provided in this increment.
enum RateOrigin {
  /// Typed by the user with a stated source.
  userSupplied,

  /// Derived from both authoritative amounts of an actual transfer.
  impliedFromTransfer,
}

/// Dated FX evidence. [recordedAtUtc] is audit metadata only.
final class RateEvidence {
  const RateEvidence({
    required this.id,
    required this.rate,
    required this.asOf,
    required this.origin,
    required this.source,
    required this.recordedAtUtc,
  });

  final String id;
  final FxRate rate;
  final CalendarDate asOf;
  final RateOrigin origin;

  /// The user's description of where the rate came from.
  final String source;
  final DateTime recordedAtUtc;

  /// True for every rate in this increment; no automated feed exists.
  bool get isUserSupplied => true;
}

/// Outcome of looking up a rate for an exact date.
sealed class RateLookup {
  const RateLookup();
}

final class RateFound extends RateLookup {
  const RateFound(this.evidence, this.rate);

  final RateEvidence evidence;

  /// [evidence]'s rate oriented in the requested direction.
  final FxRate rate;
}

final class RateMissing extends RateLookup {
  const RateMissing();
}

/// Several different rates exist for the same pair and date.
final class RateConflict extends RateLookup {
  const RateConflict(this.evidence);

  final List<RateEvidence> evidence;
}

/// Exact-date rate evidence. No nearest-date or most-recent fallback.
final class RateTable {
  RateTable(Iterable<RateEvidence> evidence)
    : _evidence = List.unmodifiable(
        evidence.toList()..sort((a, b) => a.id.compareTo(b.id)),
      );

  final List<RateEvidence> _evidence;

  RateLookup lookup(Currency from, Currency to, CalendarDate on) {
    final matches = <RateEvidence>[];
    final rates = <FxRate>{};
    for (final item in _evidence) {
      if (item.asOf != on) continue;
      final rate = item.rate;
      if (rate.base.code == from.code && rate.quote.code == to.code) {
        matches.add(item);
        rates.add(rate);
      } else if (rate.base.code == to.code && rate.quote.code == from.code) {
        matches.add(item);
        rates.add(rate.inverse());
      }
    }
    if (matches.isEmpty) return const RateMissing();
    if (rates.length > 1) return RateConflict(List.unmodifiable(matches));
    return RateFound(matches.first, rates.single);
  }
}

/// A contribution shown in the reporting currency.
final class ConvertedContribution {
  const ConvertedContribution({
    required this.original,
    required this.converted,
    required this.evidence,
    required this.exactMinorUnits,
    required this.wasRounded,
  });

  final Money original;
  final Money converted;

  /// Null when the contribution was already in the reporting currency.
  final RateEvidence? evidence;
  final Ratio exactMinorUnits;
  final bool wasRounded;
}

/// A reporting-currency total; incomplete when any conversion is unavailable.
sealed class ReportingTotal {
  const ReportingTotal();
}

final class CompleteReportingTotal extends ReportingTotal {
  const CompleteReportingTotal({
    required this.total,
    required this.contributions,
  });

  final Money total;
  final List<ConvertedContribution> contributions;
}

/// Never a zero total: original-currency subtotals plus what could be
/// converted, with the currencies that lack usable dated evidence.
final class IncompleteReportingTotal extends ReportingTotal {
  const IncompleteReportingTotal({
    required this.currencySubtotals,
    required this.convertedKnownSubtotal,
    required this.contributions,
    required this.missingCurrencies,
    required this.conflictingCurrencies,
  });

  /// Keyed by currency code; unlike currencies are never added together.
  final Map<String, Money> currencySubtotals;
  final Money convertedKnownSubtotal;
  final List<ConvertedContribution> contributions;
  final List<String> missingCurrencies;
  final List<String> conflictingCurrencies;
}

/// Converts each contribution to [reporting] using evidence dated exactly
/// [asOf], rounding once per contribution and then summing.
MoneyResult<ReportingTotal> convertForReporting({
  required List<Money> contributions,
  required Currency reporting,
  required RateTable rates,
  required CalendarDate asOf,
}) {
  final byCurrency = <String, List<Money>>{};
  for (final amount in contributions) {
    byCurrency.putIfAbsent(amount.currency.code, () => []).add(amount);
  }
  final subtotals = <String, Money>{};
  for (final code in byCurrency.keys.toList()..sort()) {
    final amounts = byCurrency[code]!;
    final subtotal = Money.sum(amounts.first.currency, amounts);
    switch (subtotal) {
      case MoneyOk(:final value):
        subtotals[code] = value;
      case MoneyFailure(:final code):
        return MoneyFailure(code);
    }
  }

  final converted = <ConvertedContribution>[];
  final missing = <String>{};
  final conflicting = <String>{};
  for (final amount in contributions) {
    if (amount.currency == reporting) {
      converted.add(
        ConvertedContribution(
          original: amount,
          converted: amount,
          evidence: null,
          exactMinorUnits: Ratio.ints(amount.minorUnits, 1),
          wasRounded: false,
        ),
      );
      continue;
    }
    switch (rates.lookup(amount.currency, reporting, asOf)) {
      case RateMissing():
        missing.add(amount.currency.code);
      case RateConflict():
        conflicting.add(amount.currency.code);
      case RateFound(:final evidence, :final rate):
        final result = rate.convert(amount);
        switch (result) {
          case MoneyOk(:final value):
            converted.add(
              ConvertedContribution(
                original: amount,
                converted: value.converted,
                evidence: evidence,
                exactMinorUnits: value.exactMinorUnits,
                wasRounded: value.wasRounded,
              ),
            );
          case MoneyFailure(:final code):
            return MoneyFailure(code);
        }
    }
  }

  final knownTotal = Money.sum(reporting, converted.map((c) => c.converted));
  if (knownTotal is MoneyFailure<Money>) return MoneyFailure(knownTotal.code);
  final total = (knownTotal as MoneyOk<Money>).value;
  if (missing.isEmpty && conflicting.isEmpty) {
    return MoneyOk(
      CompleteReportingTotal(
        total: total,
        contributions: List.unmodifiable(converted),
      ),
    );
  }
  return MoneyOk(
    IncompleteReportingTotal(
      currencySubtotals: Map.unmodifiable(subtotals),
      convertedKnownSubtotal: total,
      contributions: List.unmodifiable(converted),
      missingCurrencies: missing.toList()..sort(),
      conflictingCurrencies: conflicting.toList()..sort(),
    ),
  );
}
