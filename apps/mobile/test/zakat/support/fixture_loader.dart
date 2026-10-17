// Host-only loader for the canonical policy fixtures. The JSON is read from
// the repository (same pattern as release_scope_test.dart) and never copied.
// Every key is known; an unknown key fails the test so that a fixture can
// not silently carry an unasserted expectation.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/money/currency_registry.dart';
import 'package:mobile/core/money/money.dart';
import 'package:mobile/core/money/rate_evidence.dart';
import 'package:mobile/core/time/effective_date.dart';
import 'package:mobile/features/ledger/domain/selections.dart';
import 'package:mobile/features/zakat/domain/benchmark.dart';
import 'package:mobile/features/zakat/domain/hawl_evaluator.dart';
import 'package:mobile/features/zakat/domain/hijri_calendar.dart';
import 'package:mobile/features/zakat/domain/policy_input.dart';
import 'package:mobile/features/zakat/domain/policy_result.dart';

const String fixturesJsonPath =
    '../../specs/003-zakat-policy/policy/fixtures.json';
const String fixturesMdPath = '../../specs/003-zakat-policy/policy/fixtures.md';

final Currency thb = CurrencyRegistry.bundled.lookup('THB')!;
final Currency usd = CurrencyRegistry.bundled.lookup('USD')!;

typedef Json = Map<String, Object?>;

Json loadFixtureDocument() =>
    jsonDecode(File(fixturesJsonPath).readAsStringSync()) as Json;

List<Json> fixturesOf(Json document) =>
    (document['fixtures']! as List).cast<Json>();

Json fixtureById(Json document, String id) =>
    fixturesOf(document).singleWhere((f) => f['id'] == id);

void checkKeys(Json map, Set<String> allowed, String context) {
  for (final key in map.keys) {
    expect(allowed, contains(key), reason: 'unknown key "$key" in $context');
  }
}

const Set<String> fixtureKeys = {
  'id',
  'title',
  'rules',
  'prdTrace',
  'asOf',
  'accounts',
  'selections',
  'benchmarks',
  'fxRates',
  'events',
  'assertions',
  'expectedTimeline',
  'expected',
  'variants',
  'alternatives',
  'negativeChecks',
  'thresholdDerivation',
};

const Set<String> expectedKeys = {
  'status',
  'evidence',
  'reasons',
  'selectedBaseMinor',
  'knownThbSubtotalMinor',
  'nisabThresholdMinor',
  'hawlStart',
  'anniversary',
  'anniversaryDayClamped',
  'interruptedOn',
  'interruptedHawlStart',
  'abandonedAnniversary',
  'nextHawlStart',
  'zakatMinor',
  'zakatRounded',
  'zakatExact',
  'receiptsDuringHawl',
  'assessments',
  'usdContributionThbMinor',
  'intradaySequenceMinor',
};

const Set<String> timelineKeys = {
  'gregorian',
  'hijri',
  'baseMinor',
  'thresholdMinor',
  'classification',
  'transition',
  'causeTest',
  'note',
  'knownThbSubtotalMinor',
  'unconverted',
  'baseWithoutInvestmentsMinor',
  'ownedWealthMinor',
  'baseMinMinor',
  'benchmarkUsed',
  'benchmarkAgeDays',
  'reasons',
};

const Set<String> _eventKeys = {
  'date',
  'precision',
  'kind',
  'account',
  'amountMinor',
  'currency',
  'category',
  'note',
  'from',
  'to',
  'targetMinor',
  'derivedAdjustmentMinor',
  'localTime',
  'timeZone',
  'utc',
};

CalendarDate date(String iso) => CalendarDate.tryParseIso(iso)!;

Money baht(int minor) => Money(thb, minorUnits: minor);

DualDate dual(String gregorian) => switch (dualDateOf(date(gregorian))) {
  CalendarOk(:final value) => value,
  CalendarOutOfRange() => fail('out of range $gregorian'),
};

/// Benchmark units as declared by the JSON, checked against the domain.
BenchmarkUnit unitFromJson(Json document, String name) {
  final units = document['benchmarkUnits']! as Json;
  final unit = units[name]! as Json;
  final purity = unit['purity']! as Json;
  final declared = BenchmarkUnit(
    unitMassMg: unit['unitMassMg']! as int,
    purity: Ratio.ints(
      purity['numerator']! as int,
      purity['denominator']! as int,
    ),
  );
  final domain = switch (name) {
    'fineGram' => BenchmarkUnit.fineGram,
    'thaiBar965' => BenchmarkUnit.thaiBar965,
    _ => fail('unknown benchmark unit $name'),
  };
  expect(declared.unitMassMg, domain.unitMassMg, reason: name);
  expect(declared.purity, domain.purity, reason: name);
  return domain;
}

EffectiveDate _effective(Json event) {
  final day = date(event['date']! as String);
  final zone = (event['timeZone'] as String?) ?? 'Asia/Bangkok';
  switch (event['precision']) {
    case 'dateOnly':
      return EffectiveDate.dateOnly(
        date: day,
        timeZoneId: zone,
        source: DateEvidenceSource.userEntered,
      );
    case 'instant':
      final parts = (event['localTime']! as String).split(':');
      final local = LocalTime.tryCreate(
        int.parse(parts[0]),
        int.parse(parts[1]),
      )!;
      final utc = DateTime.parse(event['utc']! as String);
      final asUtc = DateTime.utc(
        day.year,
        day.month,
        day.day,
        local.hour,
        local.minute,
      );
      final offset = asUtc.difference(utc).inMinutes;
      final effective = EffectiveDate.instant(
        date: day,
        time: local,
        utcOffsetMinutes: offset,
        timeZoneId: zone,
        source: DateEvidenceSource.userEntered,
      )!;
      expect(effective.instantUtc, utc, reason: 'instant ${event['date']}');
      return effective;
    default:
      fail('unknown precision ${event['precision']}');
  }
}

/// Instant on [day] at [hour]:00 Asia/Bangkok (+07:00).
EffectiveDate bangkokInstant(CalendarDate day, int hour) =>
    EffectiveDate.instant(
      date: day,
      time: LocalTime.tryCreate(hour, 0)!,
      utcOffsetMinutes: 7 * 60,
      timeZoneId: 'Asia/Bangkok',
      source: DateEvidenceSource.userEntered,
    )!;

EffectiveDate dateOnly(CalendarDate day) => EffectiveDate.dateOnly(
  date: day,
  timeZoneId: 'Asia/Bangkok',
  source: DateEvidenceSource.userEntered,
);

Currency _currency(String code) => CurrencyRegistry.bundled.lookup(code)!;

/// Raw, unvalidated ingredients of one fixture, so tests can modify them.
final class FixtureParts {
  FixtureParts({
    required this.asOf,
    required this.accounts,
    required this.movements,
    required this.selections,
    required this.benchmarks,
    required this.fxRates,
    required this.assertions,
  });

  CalendarDate asOf;
  List<PolicyAccount> accounts;
  List<MovementFact> movements;
  List<PolicySelection> selections;
  List<BenchmarkPrice> benchmarks;
  List<RateEvidence> fxRates;
  List<StartAssertion> assertions;

  PolicyInput toInput() => switch (PolicyInput.validate(
    asOf: asOf,
    reportingCurrency: thb,
    accounts: accounts,
    movements: movements,
    selections: selections,
    benchmarks: benchmarks,
    fxRates: fxRates,
    assertions: assertions,
  )) {
    PolicyInputOk(:final input) => input,
    PolicyInputRejected(:final errors) => fail('input rejected: $errors'),
  };
}

List<RateEvidence> _rates(String id, List<Object?> json) {
  final rates = <RateEvidence>[];
  for (final (index, raw) in json.indexed) {
    final rate = raw! as Json;
    checkKeys(rate, {
      'date',
      'base',
      'quote',
      'numerator',
      'denominator',
      'source',
    }, '$id fxRates');
    final fx = FxRate.of(
      _currency(rate['base']! as String),
      _currency(rate['quote']! as String),
      Ratio.ints(rate['numerator']! as int, rate['denominator']! as int),
    );
    rates.add(
      RateEvidence(
        id: '$id-fx$index',
        rate: (fx as MoneyOk<FxRate>).value,
        asOf: date(rate['date']! as String),
        origin: RateOrigin.userSupplied,
        source: rate['source']! as String,
        recordedAtUtc: DateTime.utc(2026, 10, 17),
      ),
    );
  }
  return rates;
}

FixtureParts partsFromJson(Json document, Json fixture) {
  checkKeys(fixture, fixtureKeys, '${fixture['id']}');
  final id = fixture['id']! as String;
  final asOf = fixture['asOf']! as Json;
  checkKeys(asOf, {'gregorian', 'hijri'}, '$id asOf');

  final accounts = <PolicyAccount>[];
  for (final raw in fixture['accounts']! as List) {
    final account = raw as Json;
    checkKeys(account, {'id', 'type', 'subtype', 'currency'}, '$id account');
    accounts.add(
      PolicyAccount(
        id: account['id']! as String,
        type: PolicyAccountType.values.byName(account['type']! as String),
        currency: _currency(account['currency']! as String),
      ),
    );
  }
  Currency currencyOf(String account) =>
      accounts.singleWhere((a) => a.id == account).currency;

  final selections = <PolicySelection>[];
  for (final (index, raw) in (fixture['selections']! as List).indexed) {
    final selection = raw as Json;
    checkKeys(selection, {
      'account',
      'effective',
      'mode',
      'reason',
    }, '$id selection');
    selections.add(
      PolicySelection(
        id: '$id-s$index',
        accountId: selection['account']! as String,
        effective: date(selection['effective']! as String),
        mode: SelectionMode.values.byName(selection['mode']! as String),
        reason: selection['reason'] as String?,
      ),
    );
  }

  final benchmarks = <BenchmarkPrice>[];
  for (final raw in fixture['benchmarks']! as List) {
    final price = raw as Json;
    checkKeys(price, {'date', 'priceMinor', 'unit', 'source'}, '$id benchmark');
    final unit = unitFromJson(document, price['unit']! as String);
    benchmarks.add(
      BenchmarkPrice.tryCreate(
        date: date(price['date']! as String),
        price: baht(price['priceMinor']! as int),
        unit: unit,
        source: price['source']! as String,
        userSupplied: true,
      )!,
    );
  }

  final movements = <MovementFact>[];
  final replayed = <String, int>{};
  for (final (index, raw) in (fixture['events']! as List).indexed) {
    final event = raw as Json;
    checkKeys(event, _eventKeys, '$id event $index');
    final eventId = '$id-e$index';
    final effective = _effective(event);
    final kind = event['kind']! as String;
    switch (kind) {
      case 'transfer':
        final from = event['from']! as String;
        final to = event['to']! as String;
        final amount = event['amountMinor']! as int;
        movements.add(
          MovementFact.transfer(
            id: eventId,
            effective: effective,
            fromAccountId: from,
            toAccountId: to,
            amount: Money(currencyOf(from), minorUnits: amount),
          ),
        );
        replayed[from] = (replayed[from] ?? 0) - amount;
        replayed[to] = (replayed[to] ?? 0) + amount;
      case 'valuation':
        final account = event['account']! as String;
        final target = event['targetMinor']! as int;
        // The derived adjustment documents that the target replaces the
        // prior balance; it is never added (T008).
        expect(
          target - (replayed[account] ?? 0),
          event['derivedAdjustmentMinor'],
          reason: '$eventId derived adjustment',
        );
        movements.add(
          MovementFact.target(
            id: eventId,
            effective: effective,
            kind: MovementKind.valuation,
            accountId: account,
            target: Money(currencyOf(account), minorUnits: target),
          ),
        );
        replayed[account] = target;
      default:
        final account = event['account']! as String;
        final currency = currencyOf(account);
        if (event['currency'] != null) {
          expect(event['currency'], currency.code, reason: eventId);
        }
        final amount = event['amountMinor']! as int;
        final movementKind = MovementKind.values.byName(kind);
        movements.add(
          MovementFact.flow(
            id: eventId,
            effective: effective,
            kind: movementKind,
            accountId: account,
            amount: Money(currency, minorUnits: amount),
            category: event['category'] as String?,
          ),
        );
        final sign = movementKind.isDecrease ? -1 : 1;
        replayed[account] = (replayed[account] ?? 0) + sign * amount;
    }
  }

  expect(fixture['assertions'], isEmpty, reason: '$id assertions');
  return FixtureParts(
    asOf: date(asOf['gregorian']! as String),
    accounts: accounts,
    movements: movements,
    selections: selections,
    benchmarks: benchmarks,
    fxRates: _rates(id, fixture['fxRates']! as List),
    assertions: [],
  );
}

/// The prose `change` of each variant, mapped to an explicit input change.
/// A variant whose text is not listed here fails the runner.
final Map<String, void Function(FixtureParts parts, Json variant)>
variantChanges = {
  'FX-02|income on 2026-03-10 is 3999999 instead of 4000000': (parts, _) {
    final index = parts.movements.indexWhere(
      (m) => m.effective.date == date('2026-03-10'),
    );
    final old = parts.movements[index];
    parts.movements[index] = MovementFact.flow(
      id: old.id,
      effective: old.effective,
      kind: MovementKind.income,
      accountId: old.accountId!,
      amount: baht(3999999),
    );
  },
  "FX-05|user asserts start 2025-11-20 with source 'recollection' and a "
      'reason (HWL-09; subject to open decision D-POL-05)': (parts, _) {
    parts.assertions = [
      StartAssertion(
        id: 'FX-05-a0',
        date: date('2025-11-20'),
        source: 'recollection',
        reason: 'user recalls reaching the amount on this date',
      ),
    ];
  },
  "FX-11|user supplies rate 3500 THB per 100 USD dated 2026-03-01, source "
      "'user-entered'": (parts, variant) {
    parts.fxRates = _rates('FX-11v', variant['fxRates']! as List);
  },
  'FX-16|both 2025-06-15 movements have confirmed instants: income 09:00, '
      'expense 18:00 Asia/Bangkok': (parts, _) =>
      _fx16Instants(parts, incomeHour: 9, expenseHour: 18),
  'FX-16|both 2025-06-15 movements have confirmed instants in the dipping '
      'order: expense 09:00, income 18:00 Asia/Bangkok': (parts, _) =>
      _fx16Instants(parts, incomeHour: 18, expenseHour: 9),
};

void _fx16Instants(
  FixtureParts parts, {
  required int incomeHour,
  required int expenseHour,
}) {
  final day = date('2025-06-15');
  parts.movements = [
    for (final m in parts.movements)
      if (m.effective.date != day)
        m
      else
        MovementFact.flow(
          id: m.id,
          effective: bangkokInstant(
            day,
            m.kind == MovementKind.income ? incomeHour : expenseHour,
          ),
          kind: m.kind,
          accountId: m.accountId!,
          amount: m.amount!,
        ),
  ];
}

FixtureParts variantParts(Json document, Json fixture, Json variant) {
  checkKeys(variant, {'change', 'note', 'fxRates', 'expected'}, 'variant');
  final key = '${fixture['id']}|${variant['change']}';
  final change = variantChanges[key];
  expect(change, isNotNull, reason: 'no executable mapping for $key');
  final parts = partsFromJson(document, fixture);
  change!(parts, variant);
  return parts;
}

PolicyResult evaluateOk(PolicyInput input) => switch (evaluatePolicy(input)) {
  PolicyEvaluated(:final result) => result,
  PolicyEvaluationFailed(:final error) => fail('evaluation failed: $error'),
};

Json? _dualJson(DualDate? value) => value == null
    ? null
    : {'gregorian': value.gregorian.toIso(), 'hijri': value.hijri.toIso()};

void expectDual(DualDate? actual, Object? expected, String context) {
  if (expected == null) {
    expect(actual, isNull, reason: context);
    return;
  }
  final json = expected as Json;
  checkKeys(json, {'gregorian', 'hijri'}, context);
  expect(_dualJson(actual), json, reason: context);
}

void expectRatio(Ratio? actual, Object? expected, String context) {
  final json = expected! as Json;
  checkKeys(json, {'numerator', 'denominator'}, context);
  expect(actual, isNotNull, reason: context);
  expect(
    actual,
    Ratio.exact(
      BigInt.from(json['numerator']! as int),
      BigInt.from(json['denominator']! as int),
    ),
    reason: context,
  );
}

/// Asserts itemised receipts (RCP-01) exactly, in order.
void expectReceipts(List<Receipt> actual, Object? expected, String what) {
  final receipts = (expected! as List).cast<Json>();
  expect(actual, hasLength(receipts.length), reason: what);
  for (final (i, receipt) in receipts.indexed) {
    checkKeys(receipt, {'gregorian', 'hijri', 'amountMinor'}, what);
    expect(_dualJson(actual[i].date), {
      'gregorian': receipt['gregorian'],
      'hijri': receipt['hijri'],
    }, reason: '$what[$i]');
    expect(actual[i].amount.minorUnits, receipt['amountMinor'], reason: what);
  }
}

/// Asserts every key of [expected] against [result].
void expectResult(PolicyResult result, Json expected, String context) {
  checkKeys(expected, expectedKeys, '$context expected');
  for (final entry in expected.entries) {
    final what = '$context ${entry.key}';
    final value = entry.value;
    switch (entry.key) {
      case 'status':
        expect(result.status.name, value, reason: what);
      case 'evidence':
        expect(result.evidence.name, value, reason: what);
      case 'reasons':
        expect(result.reasons.map((r) => r.name).toList(), value, reason: what);
      case 'selectedBaseMinor':
        expect(result.selectedBase?.minorUnits, value, reason: what);
      case 'knownThbSubtotalMinor':
        expect(result.knownSubtotal?.minorUnits, value, reason: what);
      case 'nisabThresholdMinor':
        expect(result.threshold?.ceiling.minorUnits, value, reason: what);
      case 'hawlStart':
        expectDual(result.hawlStart, value, what);
      case 'anniversary':
        expectDual(result.anniversary, value, what);
      case 'anniversaryDayClamped':
        expect(result.anniversaryDayClamped, value, reason: what);
      case 'interruptedOn':
        expectDual(result.interruptedOn, value, what);
      case 'interruptedHawlStart':
        expectDual(result.interruptedHawlStart, value, what);
      case 'abandonedAnniversary':
        expectDual(result.abandonedAnniversary, value, what);
      case 'nextHawlStart':
        expectDual(result.nextHawlStart, value, what);
      case 'zakatMinor':
        expect(result.zakat?.amount.minorUnits, value, reason: what);
      case 'zakatRounded':
        expect(result.zakat?.wasRounded, value, reason: what);
      case 'zakatExact':
        expectRatio(result.zakat?.exact, value, what);
      case 'receiptsDuringHawl':
        expectReceipts(result.receiptsDuringHawl, value, what);
      case 'assessments':
        final assessments = (value! as List).cast<Json>();
        expect(result.assessments, hasLength(assessments.length), reason: what);
        for (final (i, json) in assessments.indexed) {
          const keys = {
            'anniversary',
            'hawlStart',
            'evidence',
            'reasons',
            'receipts',
            'status',
            'baseMinor',
            'zakatMinor',
            'outstandingMinor',
          };
          checkKeys(json, keys, what);
          expect(json.keys.toSet(), keys, reason: '$what[$i] keys');
          final actual = result.assessments[i];
          expectDual(actual.anniversary, json['anniversary'], '$what[$i]');
          expectDual(actual.hawlStart, json['hawlStart'], '$what[$i] start');
          expect(actual.evidence.name, json['evidence'], reason: '$what[$i]');
          expect(
            actual.reasons.map((r) => r.name).toList(),
            json['reasons'],
            reason: '$what[$i] reasons',
          );
          expectReceipts(actual.receipts, json['receipts'], '$what[$i]');
          expect(actual.status.name, json['status'], reason: '$what[$i]');
          expect(actual.base.minorUnits, json['baseMinor'], reason: what);
          expect(
            actual.estimate.amount.minorUnits,
            json['zakatMinor'],
            reason: what,
          );
          expect(
            actual.outstanding.minorUnits,
            json['outstandingMinor'],
            reason: what,
          );
          expect(actual.policyId, result.policyId);
        }
      case 'usdContributionThbMinor':
        final usdPart = result.timeline.last.contributions.singleWhere(
          (c) => c.original.currency == usd,
        );
        expect(usdPart.converted.minorUnits, value, reason: what);
      case 'intradaySequenceMinor':
        expect(
          result.timeline.last.intradaySequence?.map((m) => m.minorUnits),
          value,
          reason: what,
        );
      default:
        fail('unhandled expected key ${entry.key}');
    }
  }
}

/// Asserts the per-point timeline exactly: same points, same base,
/// threshold, classification, transition and reasons (absent means none).
void expectTimeline(PolicyResult result, List<Object?> expected, String ctx) {
  expect(
    result.timeline.map((p) => p.date.gregorian.toIso()).toList(),
    expected.map((p) => (p! as Json)['gregorian']).toList(),
    reason: '$ctx timeline dates',
  );
  for (final (i, raw) in expected.indexed) {
    final json = raw! as Json;
    checkKeys(json, timelineKeys, '$ctx timeline[$i]');
    final point = result.timeline[i];
    final what = '$ctx ${json['gregorian']}';
    expect(point.date.hijri.toIso(), json['hijri'], reason: what);
    expect(point.base?.minorUnits, json['baseMinor'], reason: '$what base');
    expect(
      point.threshold?.ceiling.minorUnits,
      json['thresholdMinor'],
      reason: '$what threshold',
    );
    expect(point.classification.name, json['classification'], reason: what);
    expect(point.transition?.name, json['transition'], reason: '$what trans.');
    expect(
      point.reasons.map((r) => r.name).toList(),
      json['reasons'] ?? const <String>[],
      reason: '$what reasons',
    );
    expect(
      point.baseMin?.minorUnits,
      json['baseMinMinor'],
      reason: '$what baseMin',
    );
    if (json.containsKey('knownThbSubtotalMinor')) {
      expect(point.knownSubtotal?.minorUnits, json['knownThbSubtotalMinor']);
    }
    if (json.containsKey('unconverted')) {
      expect(
        point.unconverted
            .map(
              (m) => {'currency': m.currency.code, 'amountMinor': m.minorUnits},
            )
            .toList(),
        json['unconverted'],
        reason: what,
      );
    }
    if (json.containsKey('baseWithoutInvestmentsMinor')) {
      expect(
        point.baseWithoutInvestments?.minorUnits,
        json['baseWithoutInvestmentsMinor'],
        reason: what,
      );
    }
    if (json.containsKey('ownedWealthMinor')) {
      expect(point.ownedWealth?.minorUnits, json['ownedWealthMinor']);
    }
    if (json.containsKey('benchmarkUsed')) {
      expect(point.threshold?.price.date.toIso(), json['benchmarkUsed']);
    }
    if (json.containsKey('benchmarkAgeDays')) {
      expect(point.threshold?.ageDays, json['benchmarkAgeDays']);
    }
    final cause = json['causeTest'] as Json?;
    if (cause != null) {
      checkKeys(cause, {
        'thresholdHeldMinor',
        'baseHeldMinor',
        'classificationHeld',
      }, what);
      final actual = point.causeTest;
      expect(actual, isNotNull, reason: '$what causeTest');
      expect(actual!.heldClassification.name, cause['classificationHeld']);
      if (cause.containsKey('thresholdHeldMinor')) {
        expect(
          actual.heldThreshold.ceiling.minorUnits,
          cause['thresholdHeldMinor'],
        );
      }
      if (cause.containsKey('baseHeldMinor')) {
        expect(actual.heldBase.minorUnits, cause['baseHeldMinor']);
      }
    }
  }
}

/// Every Gregorian/Hijri pair anywhere in [node].
List<(String, String)> datePairs(Object? node) {
  final pairs = <(String, String)>[];
  void walk(Object? value) {
    if (value is Map) {
      final g = value['gregorian'];
      final h = value['hijri'];
      if (g is String && h is String) pairs.add((g, h));
      value.values.forEach(walk);
    } else if (value is List) {
      value.forEach(walk);
    }
  }

  walk(node);
  return pairs;
}
