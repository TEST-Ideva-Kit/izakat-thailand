import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/time/effective_date.dart';
import 'package:mobile/features/zakat/domain/benchmark.dart';
import 'package:mobile/features/zakat/domain/thai_gold_quote.dart';

ThaiGoldQuote gta(int day, {int buy = 4000000, int sell = 4010000}) =>
    ThaiGoldQuote.gtaProvider(
      date: CalendarDate(2026, 3, day),
      buySatang: buy,
      sellSatang: sell,
    )!;

ThaiGoldQuote manual(int day, {int buy = 3900000}) =>
    ThaiGoldQuote.userSupplied(
      date: CalendarDate(2026, 3, day),
      buySatang: buy,
      sellSatang: 3910000,
      source: 'synthetic shop board',
    )!;

void main() {
  final date = CalendarDate(2026, 3, 10);

  test('keeps sides, unit and origin', () {
    final quote = gta(10);
    expect(quote.buySatang, 4000000);
    expect(quote.sellSatang, 4010000);
    expect(quote.origin, GoldQuoteOrigin.gtaProvider);
    expect(quote.source, ThaiGoldQuote.gtaSource);
    expect(quote.unit, same(BenchmarkUnit.thaiBar965));
    expect(manual(10).origin, GoldQuoteOrigin.userSupplied);
  });

  test('rejects non-positive prices and blank sources', () {
    for (final bad in [0, -1]) {
      expect(
        ThaiGoldQuote.gtaProvider(date: date, buySatang: bad, sellSatang: 1),
        isNull,
      );
      expect(
        ThaiGoldQuote.gtaProvider(date: date, buySatang: 1, sellSatang: bad),
        isNull,
      );
      expect(
        ThaiGoldQuote.userSupplied(
          date: date,
          buySatang: bad,
          sellSatang: 1,
          source: 'synthetic',
        ),
        isNull,
      );
    }
    expect(
      ThaiGoldQuote.userSupplied(
        date: date,
        buySatang: 1,
        sellSatang: 1,
        source: '  ',
      ),
      isNull,
    );
  });

  test('reports missing, including when only later quotes exist', () {
    for (final history in [
      ThaiGoldHistory(const []),
      ThaiGoldHistory([gta(11)]),
    ]) {
      expect(history.lookup(date, maxAgeDays: 3), isA<GoldQuoteMissing>());
    }
  });

  test('reports age and turns stale past the limit', () {
    final history = ThaiGoldHistory([gta(11), gta(7), gta(2)]);
    final fresh = history.lookup(date, maxAgeDays: 3) as GoldQuoteFresh;
    expect(fresh.ageDays, 3);
    expect(fresh.quote.date, CalendarDate(2026, 3, 7));
    final stale = history.lookup(date, maxAgeDays: 2) as GoldQuoteStale;
    expect(stale.ageDays, 3);
    expect(() => history.lookup(date, maxAgeDays: -1), throwsArgumentError);
  });

  test('provider wins on the same date; a newer manual price fills in', () {
    final same = ThaiGoldHistory([manual(10), gta(10)]);
    final found = same.lookup(date, maxAgeDays: 0) as GoldQuoteFresh;
    expect(found.quote.origin, GoldQuoteOrigin.gtaProvider);
    final newer = ThaiGoldHistory([gta(8), manual(10)]);
    final fallback = newer.lookup(date, maxAgeDays: 0) as GoldQuoteFresh;
    expect(fallback.quote.origin, GoldQuoteOrigin.userSupplied);
  });

  test('differing prices conflict while duplicates do not', () {
    final duplicate = ThaiGoldHistory([gta(10), gta(10)]);
    expect(duplicate.lookup(date, maxAgeDays: 0), isA<GoldQuoteFresh>());
    for (final other in [gta(10, buy: 1), gta(10, sell: 1)]) {
      final result = ThaiGoldHistory([gta(10), other])
          .lookup(date, maxAgeDays: 0);
      expect((result as GoldQuoteConflict).quotes, hasLength(2));
    }
  });
}
