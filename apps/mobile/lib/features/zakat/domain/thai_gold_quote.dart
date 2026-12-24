/// Dated Thai 96.5% gold bar quotes, in satang per baht-weight.
///
/// Buy and sell are kept apart and neither is the nisab reference: that
/// choice, the freshness limit and production use of the provider's data are
/// unresolved. Nothing here downloads, estimates or defaults a price.
library;

import '../../../core/time/effective_date.dart';
import 'benchmark.dart';
import 'hijri_calendar.dart';

enum GoldQuoteOrigin {
  /// Announced by the Gold Traders Association of Thailand.
  gtaProvider,

  /// Entered by the user as an offline fallback.
  userSupplied,
}

final class ThaiGoldQuote {
  const ThaiGoldQuote._({
    required this.date,
    required this.buySatang,
    required this.sellSatang,
    required this.origin,
    required this.source,
  });

  static const String currencyCode = 'THB';
  static const String gtaSource = 'goldtraders.or.th';

  /// Returns null when either side is zero or negative.
  static ThaiGoldQuote? gtaProvider({
    required CalendarDate date,
    required int buySatang,
    required int sellSatang,
  }) => _tryCreate(
    date,
    buySatang,
    sellSatang,
    GoldQuoteOrigin.gtaProvider,
    gtaSource,
  );

  /// Returns null when either side is zero or negative, or [source] is blank.
  static ThaiGoldQuote? userSupplied({
    required CalendarDate date,
    required int buySatang,
    required int sellSatang,
    required String source,
  }) => _tryCreate(
    date,
    buySatang,
    sellSatang,
    GoldQuoteOrigin.userSupplied,
    source,
  );

  static ThaiGoldQuote? _tryCreate(
    CalendarDate date,
    int buySatang,
    int sellSatang,
    GoldQuoteOrigin origin,
    String source,
  ) {
    if (buySatang <= 0 || sellSatang <= 0 || source.trim().isEmpty) {
      return null;
    }
    return ThaiGoldQuote._(
      date: date,
      buySatang: buySatang,
      sellSatang: sellSatang,
      origin: origin,
      source: source.trim(),
    );
  }

  /// The date the price applies to, not the download date.
  final CalendarDate date;

  /// The quoted buying price (รับซื้อ) per baht-weight.
  final int buySatang;

  /// The quoted selling price (ขายออก) per baht-weight.
  final int sellSatang;
  final GoldQuoteOrigin origin;
  final String source;

  /// 96.5% bar gold per baht-weight.
  BenchmarkUnit get unit => BenchmarkUnit.thaiBar965;
}

sealed class GoldQuoteLookup {
  const GoldQuoteLookup();
}

/// No quote on or before the requested date.
final class GoldQuoteMissing extends GoldQuoteLookup {
  const GoldQuoteMissing();
}

final class GoldQuoteFresh extends GoldQuoteLookup {
  const GoldQuoteFresh(this.quote, this.ageDays);

  final ThaiGoldQuote quote;
  final int ageDays;
}

/// Older than the limit: for display with its age, not for assessment.
final class GoldQuoteStale extends GoldQuoteLookup {
  const GoldQuoteStale(this.quote, this.ageDays);

  final ThaiGoldQuote quote;
  final int ageDays;
}

/// Different prices share the latest date and origin; none is picked.
final class GoldQuoteConflict extends GoldQuoteLookup {
  const GoldQuoteConflict(this.quotes, this.ageDays);

  final List<ThaiGoldQuote> quotes;
  final int ageDays;
}

final class ThaiGoldHistory {
  ThaiGoldHistory(Iterable<ThaiGoldQuote> quotes)
    : _quotes = List.unmodifiable(quotes);

  final List<ThaiGoldQuote> _quotes;

  /// Uses the latest date on or before [date]. On that date a provider quote
  /// takes precedence over a user-supplied one. [maxAgeDays] is supplied by
  /// the caller because no freshness limit is approved.
  GoldQuoteLookup lookup(CalendarDate date, {required int maxAgeDays}) {
    if (maxAgeDays < 0) {
      throw ArgumentError.value(maxAgeDays, 'maxAgeDays', 'negative');
    }
    CalendarDate? latest;
    for (final quote in _quotes) {
      if (quote.date.isAfter(date)) continue;
      if (latest == null || quote.date.isAfter(latest)) latest = quote.date;
    }
    if (latest == null) return const GoldQuoteMissing();
    var matches = _quotes.where((q) => q.date == latest).toList();
    if (matches.any((q) => q.origin == GoldQuoteOrigin.gtaProvider)) {
      matches = matches
          .where((q) => q.origin == GoldQuoteOrigin.gtaProvider)
          .toList();
    }
    matches.sort((a, b) => a.source.compareTo(b.source));
    final age = daysBetween(latest, date);
    final quote = matches.first;
    final differs = matches.any(
      (q) => q.buySatang != quote.buySatang || q.sellSatang != quote.sellSatang,
    );
    if (differs) return GoldQuoteConflict(List.unmodifiable(matches), age);
    return age > maxAgeDays
        ? GoldQuoteStale(quote, age)
        : GoldQuoteFresh(quote, age);
  }
}
