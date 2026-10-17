// 004 T005: benchmark price record rules (ACC-02; NIS-03 to NIS-06).
// User-entered, dated, source-labelled prices only; exact minor units.
// Synthetic data; the policy is UNAPPROVED.
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/money/money.dart';
import 'package:mobile/core/time/effective_date.dart';
import 'package:mobile/features/ledger/domain/ledger_models.dart';
import 'package:mobile/features/ledger/domain/selections.dart';
import 'package:mobile/features/zakat/application/benchmark_records.dart';
import 'package:mobile/features/zakat/application/policy_input_assembler.dart';
import 'package:mobile/features/zakat/domain/benchmark.dart';
import 'package:mobile/features/zakat/domain/hawl_evaluator.dart';
import 'package:mobile/features/zakat/domain/policy_result.dart';
import 'package:mobile/features/zakat/domain/policy_version.dart';

import 'support/fixture_loader.dart' as fx;
import 'support/planning_ledger.dart';

final CalendarDate today = d('2026-10-17');

Validated<BenchmarkPriceRecord> record({
  String id = 'p1',
  CalendarDate? date,
  String price = '4,000.00',
  String currency = 'THB',
  BenchmarkUnitCode? unit = BenchmarkUnitCode.fineGram,
  String source = 'Synthetic dealer board',
  List<BenchmarkPriceRecord> existing = const [],
  List<BenchmarkRetirement> retirements = const [],
  String? replaces,
  CalendarDate? on,
}) => validateBenchmarkPrice(
  id: id,
  priceDate: date ?? d('2026-03-01'),
  priceText: price,
  currencyCode: currency,
  unit: unit,
  source: source,
  today: on ?? today,
  existing: existing,
  retirements: retirements,
  replacesId: replaces,
);

BenchmarkPriceRecord ok(Validated<BenchmarkPriceRecord> result) =>
    switch (result) {
      Valid(:final value) => value,
      Invalid(:final errors) => fail('expected valid, got $errors'),
    };

List<FieldError> errors(Validated<BenchmarkPriceRecord> result) =>
    switch (result) {
      Valid() => fail('expected field errors'),
      Invalid(:final errors) => errors,
    };

NisabThreshold threshold(BenchmarkPriceRecord r, CalendarDate on) =>
    switch (thresholdOn(on, [
      r.toPolicyPrice(),
    ], provisional2026_1.parameters)) {
      ThresholdFound(:final threshold) => threshold,
      ThresholdMissing() => fail('missing benchmark'),
      ThresholdOverflow() => fail('threshold overflow'),
    };

void main() {
  group('validation', () {
    test('zero, negative, over-precision, future-dated, empty-source and '
        'non-THB prices are rejected with field errors', () {
      expect(errors(record(price: '0')), [
        const FieldError('price', FieldErrorCode.mustBePositive),
      ]);
      expect(errors(record(price: '-1.00')), [
        const FieldError('price', FieldErrorCode.mustBePositive),
      ]);
      expect(errors(record(price: '4000.001')), [
        const FieldError('price', FieldErrorCode.excessPrecision),
      ]);
      expect(errors(record(price: 'abc')), [
        const FieldError('price', FieldErrorCode.invalidFormat),
      ]);
      expect(errors(record(date: d('2026-10-18'))), [
        const FieldError('priceDate', FieldErrorCode.invalidDate),
      ]);
      expect(errors(record(source: '   ')), [
        const FieldError('source', FieldErrorCode.required),
      ]);
      expect(errors(record(currency: 'USD')), [
        const FieldError('currency', FieldErrorCode.currencyMismatch),
      ]);
      expect(errors(record(currency: 'XYZ')), [
        const FieldError('currency', FieldErrorCode.unsupportedCurrency),
      ]);
      expect(errors(record(unit: null)), [
        const FieldError('unit', FieldErrorCode.required),
      ]);
      expect(errors(record(id: 'bad id')), [
        const FieldError('id', FieldErrorCode.invalidStableId),
      ]);
      expect(errors(record(date: d('1899-12-31'))), [
        const FieldError('priceDate', FieldErrorCode.invalidDate),
      ]);
    });

    test('a price on today is accepted; the source is trimmed and the '
        'record is user supplied', () {
      final r = ok(record(date: today, source: '  Synthetic board  '));
      expect(r.priceDate, today);
      expect(r.source, 'Synthetic board');
      expect(r.userSupplied, isTrue);
      expect(r.price, satang(400000));
    });

    test('a second active price on the same date must be a replacement', () {
      final first = ok(record());
      expect(errors(record(id: 'p2', existing: [first])), [
        const FieldError('priceDate', FieldErrorCode.invalidDate),
      ]);
      expect(
        ok(record(id: 'p2', existing: [first], replaces: 'p1')).replacesId,
        'p1',
      );
    });
  });

  group('thresholds through 003 thresholdOn', () {
    test('fineGram 4,000.00 gives 34,000,000 (FX-01)', () {
      final r = ok(record());
      expect(threshold(r, d('2026-03-01')).ceiling, satang(34000000));
    });

    test('thaiBar965 58,970.00 gives 34,074,054 (FX-13), not 5.66 x '
        'price', () {
      final r = ok(
        record(price: '58970.00', unit: BenchmarkUnitCode.thaiBar965),
      );
      final t = threshold(r, d('2026-03-01'));
      expect(t.ceiling, satang(34074054));
      expect(
        t.exact,
        Ratio.exact(BigInt.from(25062250000000), BigInt.from(735523)),
      );
      expect(t.ceiling, isNot(satang(33377020)));
    });

    test('the unit mass and purity are copied into the record', () {
      final bar = ok(
        record(price: '58970.00', unit: BenchmarkUnitCode.thaiBar965),
      );
      expect(bar.unitMassMg, 15244);
      expect(bar.purity, Ratio.ints(965, 1000));
      final gram = ok(record());
      expect(gram.unitMassMg, 1000);
      expect(gram.purity, Ratio.ints(1, 1));
      // The record keeps its copy even if the unit table were to change.
      expect(gram.toPolicyPrice().unit.unitMassMg, gram.unitMassMg);
    });

    test('a price dated 30 days before a point applies; 31 days gives '
        'missingBenchmark', () {
      final r = ok(record(date: d('2026-03-01')));
      expect(threshold(r, d('2026-03-31')).ageDays, 30);
      expect(
        thresholdOn(d('2026-04-01'), [
          r.toPolicyPrice(),
        ], provisional2026_1.parameters),
        isA<ThresholdMissing>(),
      );

      // The same through the assembler and the evaluator.
      final ledger = LedgerBuilder()..account('bank');
      ledger
        ..opening('o', 'bank', 50000000, dateOnlyOn('2026-03-01'))
        ..income('i', 'bank', 100, dateOnlyOn('2026-03-31'))
        ..income('j', 'bank', 100, dateOnlyOn('2026-04-01'))
        ..select('s', 'bank', '2026-03-01', SelectionMode.full);
      final assembled = assemblePolicyInput(
        ledger.history('2026-04-01'),
        planning: PlanningInputs(
          benchmarks: activeBenchmarkPrices([r], const []),
        ),
      );
      final result = switch (evaluatePolicy(
        (assembled as AssembledPolicyInput).input,
      )) {
        PolicyEvaluated(:final result) => result,
        PolicyEvaluationFailed() => fail('evaluation failed'),
      };
      final points = {
        for (final p in result.timeline) p.date.gregorian.toIso(): p,
      };
      expect(points['2026-03-31']!.threshold!.ageDays, 30);
      expect(
        points['2026-03-31']!.reasons,
        isNot(contains(ReviewReason.missingBenchmark)),
      );
      expect(points['2026-04-01']!.threshold, isNull);
      expect(
        points['2026-04-01']!.reasons,
        contains(ReviewReason.missingBenchmark),
      );
    });
  });

  group('replacement and retirement', () {
    test('keep the old record and exclude it from inputs', () {
      final p1 = ok(record());
      final p2 = ok(
        record(id: 'p2', price: '4,100.00', existing: [p1], replaces: 'p1'),
      );
      final p3 = ok(
        record(id: 'p3', date: d('2026-04-01'), existing: [p1, p2]),
      );
      final retired = ok2(
        validateBenchmarkRetirement(
          priceId: 'p3',
          reason: 'Synthetic: wrong board',
          records: [p1, p2, p3],
          retirements: const [],
        ),
      );
      final records = [p1, p2, p3];
      expect(
        [
          for (final r in records) benchmarkStatus(r, records, [retired]).name,
        ],
        ['replaced', 'active', 'retired'],
      );
      final active = activeBenchmarkPrices(records, [retired]);
      expect(active.map((p) => p.price), [satang(410000)]);
      expect(active.single.date, d('2026-03-01'));
      // History is never removed.
      expect(records, hasLength(3));
    });

    test('a replaced or retired record cannot be replaced or retired '
        'again; retirement needs a reason', () {
      final p1 = ok(record());
      final p2 = ok(record(id: 'p2', existing: [p1], replaces: 'p1'));
      expect(errors(record(id: 'p3', existing: [p1, p2], replaces: 'p1')), [
        const FieldError('replacesId', FieldErrorCode.invalidLink),
      ]);
      expect(
        errs2(
          validateBenchmarkRetirement(
            priceId: 'p1',
            reason: 'x',
            records: [p1, p2],
            retirements: const [],
          ),
        ),
        [const FieldError('priceId', FieldErrorCode.invalidLink)],
      );
      expect(
        errs2(
          validateBenchmarkRetirement(
            priceId: 'p2',
            reason: ' ',
            records: [p1, p2],
            retirements: const [],
          ),
        ),
        [const FieldError('reason', FieldErrorCode.required)],
      );
    });
  });

  group('003 fixtures with prices entered as planning records', () {
    final document = fx.loadFixtureDocument();
    for (final fixture in fx.fixturesOf(document)) {
      final id = fixture['id']! as String;
      test(id, () {
        final records = <BenchmarkPriceRecord>[];
        for (final (i, raw) in (fixture['benchmarks']! as List).indexed) {
          final p = raw as fx.Json;
          final minor = p['priceMinor']! as int;
          records.add(
            ok(
              record(
                id: 'b$i',
                date: d(p['date']! as String),
                price: Money(thb, minorUnits: minor).toDecimalString(),
                unit: BenchmarkUnitCode.values.byName(p['unit']! as String),
                source: p['source']! as String,
                existing: records,
                // Some fixtures are dated after the real today.
                on: d('2027-12-31'),
              ),
            ),
          );
        }
        expect(
          activeBenchmarkPrices(records, const []).map((p) => p.date),
          fixturePrices(document, fixture).map((p) => p.date),
        );
        final asOf = (fixture['asOf']! as fx.Json)['gregorian']! as String;
        final assembled = assemblePolicyInput(
          fixtureLedger(fixture).history(asOf),
          planning: PlanningInputs(
            benchmarks: activeBenchmarkPrices(records, const []),
          ),
        ) as AssembledPolicyInput;
        final result = switch (evaluatePolicy(assembled.input)) {
          PolicyEvaluated(:final result) => result,
          PolicyEvaluationFailed() => fail('evaluation failed'),
        };
        fx.expectResult(result, fixture['expected']! as fx.Json, id);
      });
    }
  });
}

BenchmarkRetirement ok2(Validated<BenchmarkRetirement> result) =>
    switch (result) {
      Valid(:final value) => value,
      Invalid(:final errors) => fail('expected valid, got $errors'),
    };

List<FieldError> errs2(Validated<BenchmarkRetirement> result) =>
    switch (result) {
      Valid() => fail('expected field errors'),
      Invalid(:final errors) => errors,
    };
