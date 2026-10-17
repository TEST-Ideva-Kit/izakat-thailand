// Synthetic THB/USD/JPY boundary fixtures for exact money and manual FX.
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/money/currency_registry.dart';
import 'package:mobile/core/money/money.dart';
import 'package:mobile/core/money/rate_evidence.dart';
import 'package:mobile/core/time/effective_date.dart';

final Currency thb = CurrencyRegistry.bundled.lookup('THB')!;
final Currency usd = CurrencyRegistry.bundled.lookup('USD')!;
final Currency jpy = CurrencyRegistry.bundled.lookup('JPY')!;

const int int64Max = 9223372036854775807;
const int int64Min = -9223372036854775807 - 1;

T ok<T>(MoneyResult<T> result) => switch (result) {
  MoneyOk<T>(:final value) => value,
  MoneyFailure<T>(:final code) => fail('expected success, got $code'),
};

MoneyErrorCode err<T>(MoneyResult<T> result) => switch (result) {
  MoneyOk<T>(:final value) => fail('expected failure, got $value'),
  MoneyFailure<T>(:final code) => code,
};

Money baht(int minor) => Money(thb, minorUnits: minor);

RateEvidence evidence({
  required String id,
  required FxRate rate,
  required CalendarDate asOf,
  RateOrigin origin = RateOrigin.userSupplied,
}) => RateEvidence(
  id: id,
  rate: rate,
  asOf: asOf,
  origin: origin,
  source: 'synthetic manual entry',
  recordedAtUtc: DateTime.utc(2026, 10, 1, 9),
);

void main() {
  group('currency registry', () {
    test('bundled table is versioned with reviewed precisions', () {
      expect(CurrencyRegistry.bundled.version, 1);
      expect(thb.minorDigits, 2);
      expect(usd.minorDigits, 2);
      expect(jpy.minorDigits, 0);
      expect(thb.registryVersion, 1);
    });

    test('unsupported or malformed codes are not posted', () {
      expect(CurrencyRegistry.bundled.lookup('XYZ'), isNull);
      expect(CurrencyRegistry.bundled.lookup('thb'), isNull);
      expect(CurrencyRegistry.bundled.lookup(''), isNull);
    });

    test('persisted precision is restored as stored, not reinterpreted', () {
      final restored = Currency.fromPersisted('THB', 3, registryVersion: 0);
      expect(restored, isNotNull);
      expect(restored!.minorDigits, 3);
      expect(restored == thb, isFalse);
      expect(Currency.fromPersisted('TH', 2, registryVersion: 1), isNull);
      expect(Currency.fromPersisted('THB', -1, registryVersion: 1), isNull);
    });
  });

  group('parsing digit strings', () {
    test('parses exact minor units without floating point', () {
      expect(ok(Money.parse('169000', thb)).minorUnits, 16900000);
      expect(ok(Money.parse('0.1', thb)).minorUnits, 10);
      expect(ok(Money.parse('0.10', thb)).minorUnits, 10);
      expect(ok(Money.parse('1,234,567.89', thb)).minorUnits, 123456789);
      expect(ok(Money.parse('-200.5', thb)).minorUnits, -20050);
      expect(ok(Money.parse('  300000  ', thb)).minorUnits, 30000000);
      expect(ok(Money.parse('1500', jpy)).minorUnits, 1500);
    });

    test('rejects excess fractional digits instead of rounding', () {
      expect(err(Money.parse('10.005', thb)), MoneyErrorCode.excessPrecision);
      expect(err(Money.parse('10.500', thb)), MoneyErrorCode.excessPrecision);
      expect(err(Money.parse('1.5', jpy)), MoneyErrorCode.excessPrecision);
    });

    test('rejects malformed input', () {
      for (final text in [
        '',
        '.',
        '1.',
        '.5',
        '1e3',
        '1,23',
        '12,3456',
        ',123',
        '1.2.3',
        '--1',
        '+-1',
        '١٢٣',
        '1 000',
        'NaN',
      ]) {
        expect(
          err(Money.parse(text, thb)),
          MoneyErrorCode.invalidFormat,
          reason: text,
        );
      }
    });

    test('magnitude parsing rejects any sign', () {
      expect(ok(Money.parseMagnitude('200', thb)).minorUnits, 20000);
      expect(
        err(Money.parseMagnitude('-200', thb)),
        MoneyErrorCode.invalidFormat,
      );
      expect(
        err(Money.parseMagnitude('+200', thb)),
        MoneyErrorCode.invalidFormat,
      );
    });

    test('int64 boundary is exact and beyond it overflows', () {
      expect(ok(Money.parse('92233720368547758.07', thb)).minorUnits, int64Max);
      expect(
        ok(Money.parse('-92233720368547758.08', thb)).minorUnits,
        int64Min,
      );
      expect(
        err(Money.parse('92233720368547758.08', thb)),
        MoneyErrorCode.overflow,
      );
      expect(
        err(Money.parse('-92233720368547758.09', thb)),
        MoneyErrorCode.overflow,
      );
      expect(
        err(Money.parse('99999999999999999999999', thb)),
        MoneyErrorCode.overflow,
      );
    });

    test('canonical decimal string round-trips', () {
      expect(baht(-20050).toDecimalString(), '-200.50');
      expect(baht(5).toDecimalString(), '0.05');
      expect(Money(jpy, minorUnits: 1500).toDecimalString(), '1500');
      expect(baht(int64Min).toDecimalString(), '-92233720368547758.08');
    });
  });

  group('checked arithmetic', () {
    test('adds and subtracts exact signed minor units', () {
      expect(ok(baht(16900000).plus(baht(30000000))), baht(46900000));
      expect(ok(baht(46900000).minus(baht(20000))), baht(46880000));
    });

    test('never wraps on overflow', () {
      expect(err(baht(int64Max).plus(baht(1))), MoneyErrorCode.overflow);
      expect(err(baht(int64Min).minus(baht(1))), MoneyErrorCode.overflow);
      expect(err(baht(int64Min).negated()), MoneyErrorCode.overflow);
      expect(ok(baht(int64Max).negated()), baht(-int64Max));
    });

    test('never adds different currencies', () {
      expect(
        err(baht(100).plus(Money(usd, minorUnits: 100))),
        MoneyErrorCode.currencyMismatch,
      );
      expect(
        err(Money.sum(thb, [baht(1), Money(usd, minorUnits: 1)])),
        MoneyErrorCode.currencyMismatch,
      );
    });

    test('aggregate uses wide intermediates and checks the boundary', () {
      expect(
        ok(Money.sum(thb, [baht(int64Max), baht(1), baht(-1)])),
        baht(int64Max),
      );
      expect(
        err(Money.sum(thb, [baht(int64Max), baht(int64Max)])),
        MoneyErrorCode.overflow,
      );
      expect(ok(Money.sum(thb, const [])), Money.zero(thb));
    });

    test('ratio multiplication rounds half-up once and discloses it', () {
      final half = Ratio.ints(1, 2);
      final exact = ok(baht(10000000).multiplyByRatio(half));
      expect(exact.value, baht(5000000));
      expect(exact.wasRounded, isFalse);

      final third = ok(baht(100).multiplyByRatio(Ratio.ints(1, 3)));
      expect(third.value, baht(33));
      expect(third.wasRounded, isTrue);
      expect(third.exactMinorUnits, Ratio.ints(100, 3));

      expect(ok(baht(1).multiplyByRatio(half)).value, baht(1));
      expect(ok(baht(-1).multiplyByRatio(half)).value, baht(-1));
      expect(ok(baht(3).multiplyByRatio(Ratio.ints(1, 4))).value, baht(1));
      expect(
        err(baht(int64Max).multiplyByRatio(Ratio.ints(2, 1))),
        MoneyErrorCode.overflow,
      );
    });
  });

  group('ratios', () {
    test('normalize and parse decimal text exactly', () {
      expect(Ratio.ints(50, 100), Ratio.ints(1, 2));
      expect(Ratio.ints(1, -2), Ratio.ints(-1, 2));
      expect(ok(Ratio.parseDecimal('35.42')), Ratio.ints(3542, 100));
      expect(ok(Ratio.parseDecimal('0.000001')), Ratio.ints(1, 1000000));
      expect(err(Ratio.parseDecimal('-1')), MoneyErrorCode.invalidFormat);
      expect(err(Ratio.parseDecimal('1e2')), MoneyErrorCode.invalidFormat);
      expect(
        err(Ratio.of(BigInt.one, BigInt.zero)),
        MoneyErrorCode.zeroDenominator,
      );
    });
  });

  group('manual FX', () {
    final march4 = CalendarDate(2026, 3, 4);

    test('rates are positive rationals between distinct currencies', () {
      expect(
        ok(FxRate.of(usd, thb, Ratio.ints(35, 1))).quotePerBase,
        Ratio.ints(35, 1),
      );
      expect(
        err(FxRate.of(usd, thb, Ratio.ints(0, 1))),
        MoneyErrorCode.nonPositiveRate,
      );
      expect(
        err(FxRate.of(usd, thb, Ratio.ints(-35, 1))),
        MoneyErrorCode.nonPositiveRate,
      );
      expect(
        err(FxRate.of(thb, thb, Ratio.ints(1, 1))),
        MoneyErrorCode.currencyMismatch,
      );
    });

    test('3500 THB out / 100 USD in implies exactly 35 THB per USD', () {
      final rate = ok(
        FxRate.implied(
          baseAmount: ok(Money.parseMagnitude('100', usd)),
          quoteAmount: ok(Money.parseMagnitude('3500', thb)),
        ),
      );
      expect(rate.base, usd);
      expect(rate.quote, thb);
      expect(rate.quotePerBase, Ratio.ints(35, 1));
      expect(rate.inverse().quotePerBase, Ratio.ints(1, 35));
      expect(
        err(
          FxRate.implied(
            baseAmount: Money.zero(usd),
            quoteAmount: baht(350000),
          ),
        ),
        MoneyErrorCode.nonPositiveRate,
      );
    });

    test('converts across precisions exactly', () {
      final usdThb = ok(FxRate.of(usd, thb, Ratio.ints(35, 1)));
      final converted = ok(usdThb.convert(Money(usd, minorUnits: 10000)));
      expect(converted.converted, baht(350000));
      expect(converted.wasRounded, isFalse);

      final usdJpy = ok(FxRate.of(usd, jpy, ok(Ratio.parseDecimal('149.5'))));
      final yen = ok(usdJpy.convert(Money(usd, minorUnits: 101)));
      // 1.01 USD * 149.5 = 150.995 JPY -> 151 JPY half-up.
      expect(yen.converted, Money(jpy, minorUnits: 151));
      expect(yen.wasRounded, isTrue);
      expect(err(usdThb.convert(baht(1))), MoneyErrorCode.currencyMismatch);
    });

    test('THB display rounds half-up once per contribution, then sums', () {
      final rate = ok(FxRate.of(usd, thb, ok(Ratio.parseDecimal('0.5'))));
      final table = RateTable([evidence(id: 'fx-1', rate: rate, asOf: march4)]);
      // Each 0.01 USD is 0.005 THB -> 0.01 THB; two contributions sum to 0.02.
      final total = ok(
        convertForReporting(
          contributions: [Money(usd, minorUnits: 1), Money(usd, minorUnits: 1)],
          reporting: thb,
          rates: table,
          asOf: march4,
        ),
      );
      final complete = total as CompleteReportingTotal;
      expect(complete.total, baht(2));
      expect(complete.contributions.every((c) => c.wasRounded), isTrue);
      expect(complete.contributions.first.evidence!.id, 'fx-1');
    });

    test('same-currency contributions need no rate', () {
      final total = ok(
        convertForReporting(
          contributions: [baht(4000000), baht(12000000), baht(900000)],
          reporting: thb,
          rates: RateTable(const []),
          asOf: march4,
        ),
      );
      expect((total as CompleteReportingTotal).total, baht(16900000));
    });

    test(
      'missing historical rate is incomplete, never zero or carried forward',
      () {
        final rate = ok(FxRate.of(usd, thb, Ratio.ints(35, 1)));
        final table = RateTable([
          evidence(id: 'fx-old', rate: rate, asOf: CalendarDate(2026, 3, 3)),
          evidence(id: 'fx-new', rate: rate, asOf: CalendarDate(2026, 3, 5)),
        ]);
        expect(table.lookup(usd, thb, march4), isA<RateMissing>());

        final total = ok(
          convertForReporting(
            contributions: [baht(100000), Money(usd, minorUnits: 10000)],
            reporting: thb,
            rates: table,
            asOf: march4,
          ),
        );
        final incomplete = total as IncompleteReportingTotal;
        expect(incomplete.currencySubtotals, {
          'THB': baht(100000),
          'USD': Money(usd, minorUnits: 10000),
        });
        expect(incomplete.convertedKnownSubtotal, baht(100000));
        expect(incomplete.missingCurrencies, ['USD']);
      },
    );

    test('exact-date evidence works in either direction and is labelled', () {
      final rate = ok(FxRate.of(usd, thb, Ratio.ints(35, 1)));
      final table = RateTable([evidence(id: 'fx-1', rate: rate, asOf: march4)]);
      final found = table.lookup(thb, usd, march4) as RateFound;
      expect(found.rate.quotePerBase, Ratio.ints(1, 35));
      expect(found.evidence.isUserSupplied, isTrue);
      final converted = ok(found.rate.convert(baht(350000)));
      expect(converted.converted, Money(usd, minorUnits: 10000));
    });

    test('conflicting evidence on one date requires review', () {
      final a = ok(FxRate.of(usd, thb, Ratio.ints(35, 1)));
      final b = ok(FxRate.of(usd, thb, ok(Ratio.parseDecimal('35.1'))));
      final table = RateTable([
        evidence(id: 'fx-a', rate: a, asOf: march4),
        evidence(id: 'fx-b', rate: b, asOf: march4),
      ]);
      expect(table.lookup(usd, thb, march4), isA<RateConflict>());
      final total = ok(
        convertForReporting(
          contributions: [Money(usd, minorUnits: 100)],
          reporting: thb,
          rates: table,
          asOf: march4,
        ),
      );
      expect((total as IncompleteReportingTotal).conflictingCurrencies, [
        'USD',
      ]);
    });

    test('reporting total overflow is an explicit error', () {
      expect(
        err(
          convertForReporting(
            contributions: [baht(int64Max), baht(int64Max)],
            reporting: thb,
            rates: RateTable(const []),
            asOf: march4,
          ),
        ),
        MoneyErrorCode.overflow,
      );
    });
  });
}
