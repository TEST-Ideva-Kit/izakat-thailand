// T011: executes every fixture and variant of the canonical
// specs/003-zakat-policy/policy/fixtures.json under the unapproved policy
// provisional-2026.1. Synthetic data only; nothing here is a ruling.
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/money/money.dart';
import 'package:mobile/features/zakat/domain/benchmark.dart';
import 'package:mobile/features/zakat/domain/hijri_calendar.dart';
import 'package:mobile/features/zakat/domain/policy_version.dart';
import 'package:mobile/features/zakat/domain/zakat_estimate.dart';

import 'support/fixture_loader.dart';

const Set<String> _documentKeys = {
  'schema',
  'policyId',
  'policyStatus',
  'approvedBy',
  'approvalDate',
  'synthetic',
  'notice',
  'calendarConvention',
  'reportingCurrency',
  'currencies',
  'defaultTimeZone',
  'parameters',
  'benchmarkUnits',
  'statusValues',
  'evidenceValues',
  'fixtures',
};

/// Rounds an exact ratio to [places] decimals, half-up, as text.
String _decimal(Ratio value, int places) {
  final scale = BigInt.from(10).pow(places);
  final scaled = roundHalfUp(value * Ratio.exact(scale, BigInt.one))
      .toString()
      .padLeft(places + 1, '0');
  final split = scaled.length - places;
  return '${scaled.substring(0, split)}.${scaled.substring(split)}';
}

void main() {
  final document = loadFixtureDocument();
  final fixtures = fixturesOf(document);

  test('the canonical file is the unapproved provisional-2026.1 set', () {
    checkKeys(document, _documentKeys, 'document');
    expect(document['schema'], 'izakat.policy-fixtures/1');
    expect(document['policyId'], 'provisional-2026.1');
    expect(document['policyStatus'], 'UNAPPROVED');
    expect(document['approvedBy'], isNull);
    expect(document['approvalDate'], isNull);
    expect(document['synthetic'], isTrue);
    expect(document['calendarConvention'], tabularCivilConvention);
    expect(document['reportingCurrency'], 'THB');
    expect(provisional2026_1.id, document['policyId']);
    expect(
      provisional2026_1.status.name.toUpperCase(),
      document['policyStatus'],
    );
    expect(provisional2026_1.calendarConvention, tabularCivilConvention);
  });

  test('fixtures FX-01 to FX-16 are all present, once each, in order', () {
    expect(fixtures.map((f) => f['id']).toList(), [
      for (var i = 1; i <= 16; i++) 'FX-${i.toString().padLeft(2, '0')}',
    ]);
  });

  for (final fixture in fixtures) {
    final id = fixture['id']! as String;
    group(id, () {
      test('expected result and timeline', () {
        final parts = partsFromJson(document, fixture);
        final result = evaluateOk(parts.toInput());
        expect(result.policyId, 'provisional-2026.1');
        expect(result.policyStatus, PolicyStatus.unapproved);
        expect(result.isCertified, isFalse);
        expect(result.asOf.hijri.toIso(), (fixture['asOf']! as Json)['hijri']);
        expectTimeline(result, fixture['expectedTimeline']! as List, id);
        expectResult(result, fixture['expected']! as Json, id);
      });

      final variants = (fixture['variants'] as List?)?.cast<Json>() ?? [];
      for (final (index, variant) in variants.indexed) {
        test('variant $index: ${variant['change']}', () {
          final parts = variantParts(document, fixture, variant);
          final result = evaluateOk(parts.toInput());
          expect(result.isCertified, isFalse);
          expectResult(result, variant['expected']! as Json, '$id v$index');
        });
      }

      final alternatives =
          (fixture['alternatives'] as List?)?.cast<Json>() ?? [];
      if (alternatives.isNotEmpty) {
        test('alternatives are documented but not executed', () {
          final result = evaluateOk(partsFromJson(document, fixture).toInput());
          for (final alternative in alternatives) {
            checkKeys(alternative, {
              'rule',
              'description',
              'expected',
            }, '$id alternative');
            expect(alternative['rule'], isA<String>());
            final expected = alternative['expected'];
            if (expected is List) {
              // RCP-02 schedule: documented data only. Check its arithmetic
              // and dates, and that the provisional result differs.
              for (final raw in expected.cast<Json>()) {
                checkKeys(raw, {'due', 'baseMinor', 'zakatMinor'}, id);
                final due = raw['due']! as Json;
                expect(
                  dual(due['gregorian']! as String).hijri.toIso(),
                  due['hijri'],
                );
                final estimate = (estimateZakat(
                  baht(raw['baseMinor']! as int),
                  provisional2026_1.parameters.zakatRate,
                ) as MoneyOk<ZakatEstimate>).value;
                expect(estimate.amount.minorUnits, raw['zakatMinor']);
              }
              expect(result.assessments.length, isNot(expected.length));
            } else {
              final json = expected! as Json;
              checkKeys(json, expectedKeys, '$id alternative');
              for (final (g, h) in datePairs(json)) {
                expect(dual(g).hijri.toIso(), h, reason: '$id alt $g');
              }
              // Not executed: the provisional result must not equal it.
              var differs = false;
              try {
                expectResult(result, _executableSubset(json), id);
              } on TestFailure {
                differs = true;
              }
              expect(differs, isTrue, reason: '${alternative['rule']}');
            }
          }
        });
      }

      final negativeChecks =
          (fixture['negativeChecks'] as List?)?.cast<Json>() ?? [];
      if (negativeChecks.isNotEmpty) {
        test('negative checks are never produced', () {
          final result = evaluateOk(partsFromJson(document, fixture).toInput());
          final start = result.hawlStart!;
          for (final check in negativeChecks) {
            checkKeys(check, {'wrongMethod', 'wrongAnniversary'}, id);
            final wrong = check['wrongAnniversary']! as Json;
            final wrongDate = wrong['gregorian']! as String;
            expect(dual(wrongDate).hijri.toIso(), wrong['hijri']);
            expect(result.anniversary!.gregorian.toIso(), isNot(wrongDate));
            expect(result.anniversary!.hijri.toIso(), isNot(wrong['hijri']));
            // Reproduce each wrong method to show it really yields this date.
            final method = check['wrongMethod']! as String;
            final startJdn = gregorianToJdn(start.gregorian);
            final reproduced = switch (method) {
              'add one Gregorian year' => date(
                '${start.gregorian.year + 1}'
                '${start.gregorian.toIso().substring(4)}',
              ),
              'add 355 days (length of start year 1447)' => jdnToGregorian(
                startJdn + 355,
              ),
              'map the missing 30 Dhu al-Hijjah 1448 to the next day '
                  '(HWL-07 alternative)' =>
                jdnToGregorian(
                  hijriToJdn(HijriDate.tryCreate(1448, 12, 29)!) + 1,
                ),
              _ => fail('unknown wrong method $method'),
            };
            expect(reproduced.toIso(), wrongDate, reason: method);
          }
        });
      }

      final derivation = fixture['thresholdDerivation'] as Json?;
      if (derivation != null) {
        test('threshold derivation', () {
          checkKeys(derivation, {
            'exact',
            'approxMinor',
            'ceilingMinor',
            'bahtWeightFactorApprox',
            'prdIllustrative566FactorMinor',
            'prdIllustrativeAdopted',
          }, id);
          final parts = partsFromJson(document, fixture);
          final price = parts.benchmarks.first;
          final params = provisional2026_1.parameters;
          final exact = exactNisabThreshold(price, params);
          expectRatio(exact, derivation['exact'], '$id exact');
          expect(_decimal(exact, 4), derivation['approxMinor']);
          expect(ceilingOf(exact).toInt(), derivation['ceilingMinor']);
          final factor =
              Ratio.ints(params.nisabMassMg, 1) *
              params.nisabPurity *
              Ratio.exact(
                price.unit.purity.denominator,
                BigInt.from(price.unit.unitMassMg) *
                    price.unit.purity.numerator,
              );
          expect(_decimal(factor, 4), derivation['bahtWeightFactorApprox']);
          final illustrative = roundHalfUp(
            Ratio.ints(566, 100) * Ratio.ints(price.price.minorUnits, 1),
          ).toInt();
          expect(illustrative, derivation['prdIllustrative566FactorMinor']);
          expect(derivation['prdIllustrativeAdopted'], isFalse);
          expect(ceilingOf(exact).toInt(), isNot(illustrative));
        });
      }
    });
  }
}

/// Alternatives may name only a Hijri date (the sunset alternative); keep
/// the keys that can be compared with a result.
Json _executableSubset(Json expected) => {
  for (final entry in expected.entries)
    if (entry.value is! Map || (entry.value! as Map).containsKey('gregorian'))
      entry.key: entry.value,
};
