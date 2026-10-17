// 004 T022: seeds the 003 policy fixtures into a fresh encrypted dataset
// only through `LedgerService` commands (accounts, openings, income,
// expenses, transfers, valuations, selections, FX evidence) and the
// planning service (benchmark prices, start assertions), as a user of the
// app would record them. The fixtures are read from the repository by the
// 003 loader and never copied. Synthetic data only; the policy is
// UNAPPROVED and every result is provisional.
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/money/currency_registry.dart';
import 'package:mobile/core/money/money.dart';
import 'package:mobile/core/time/effective_date.dart';
import 'package:mobile/features/ledger/application/ledger_service.dart';
import 'package:mobile/features/ledger/application/ports.dart';
import 'package:mobile/features/ledger/domain/entries.dart';
import 'package:mobile/features/ledger/domain/ledger_command.dart';
import 'package:mobile/features/ledger/domain/ledger_models.dart';
import 'package:mobile/features/ledger/domain/observations.dart';
import 'package:mobile/features/ledger/domain/selections.dart';
import 'package:mobile/features/ledger/domain/transfers.dart';
import 'package:mobile/features/zakat/application/benchmark_records.dart';
import 'package:mobile/features/zakat/application/evaluation_runner.dart';
import 'package:mobile/features/zakat/application/planning_commands.dart';
import 'package:mobile/features/zakat/application/planning_availability.dart';
import 'package:mobile/features/zakat/application/planning_service.dart';
import 'package:mobile/features/zakat/domain/policy_result.dart';

import '../../support/ledger_harness.dart';
import '../../support/service_harness.dart';
import 'fixture_loader.dart' as fx;
import 'planning_ledger.dart' show d, dateOnlyOn, instantOn;
import 'planning_store.dart' show describePlanning;

/// A clock fixed on one synthetic "today".
final class DateClock implements Clock {
  DateClock(this.today_);

  CalendarDate today_;

  @override
  DateTime nowUtc() => DateTime.utc(today_.year, today_.month, today_.day, 9);

  @override
  CalendarDate today() => today_;

  @override
  String get timeZoneId => 'Asia/Bangkok';
}

/// One fresh encrypted dataset with the ledger and planning services.
final class ServiceWorld {
  ServiceWorld._(this._ds, this.store, this.clock) {
    final ids = CounterIds();
    ledger = LedgerService(store: store, clock: clock, ids: ids);
    planning = ZakatPlanningService(
      store: store,
      clock: clock,
      ids: ids,
      build: PlanningBuild.syntheticPrototype,
      executor: isolateExecutor,
    );
  }

  static Future<ServiceWorld> open(CalendarDate today) async {
    final ds = await TempDataset.create('izakat_p004_t022_');
    final store = TestStore(ds);
    await store.open();
    return ServiceWorld._(ds, store, DateClock(today));
  }

  final TempDataset _ds;
  final TestStore store;
  final DateClock clock;
  late final LedgerService ledger;
  late final ZakatPlanningService planning;

  Future<void> dispose() async {
    await store.close();
    await _ds.delete();
  }

  /// Submits a 002 command at the current revision; fails unless it
  /// committed.
  Future<CommandReceipt> ledgerOk(String id, CommandPayload payload) async {
    final result = await ledger.submit(
      LedgerCommand(
        id: CommandId(id),
        expectedRevision: await ledger.currentRevision(),
        payload: payload,
      ),
    );
    expect(result, isA<Committed>(), reason: '$id ${describeResult(result)}');
    return (result as Committed).receipt;
  }

  Future<int> planningRevision() async =>
      switch (await planning.currentPlanningRevision()) {
        PlanningAvailable(:final value) => value,
        final other => fail('$other'),
      };

  /// Submits a planning command at the current revision; fails unless it
  /// committed.
  Future<PlanningReceipt> planOk(
    String id,
    PlanningPayload payload, {
    LedgerRevision? ledgerRevision,
  }) async {
    final result = await planning.submit(
      PlanningCommand(
        id: CommandId(id),
        expectedPlanningRevision: await planningRevision(),
        expectedLedgerRevision: ledgerRevision,
        payload: payload,
      ),
    );
    expect(
      result,
      isA<PlanningCommitted>(),
      reason: '$id ${describePlanning(result)}',
    );
    return (result as PlanningCommitted).receipt;
  }

  Future<T> read<T>(Future<PlanningReadResult<T>> result) async =>
      switch (await result) {
        PlanningAvailable(:final value) => value,
        final other => fail('$other'),
      };

  Future<PlanningTimeline> timeline([CalendarDate? asOf]) =>
      read(planning.readTimeline(asOf: asOf));
}

/// A stable, valid ID token for [fixtureId] and [suffix].
String stableId(String fixtureId, String suffix) =>
    '${fixtureId.replaceAll('-', '').toLowerCase()}_$suffix';

/// The command (and operation) ID of the fixture event [index].
String eventId(String fixtureId, int index) => stableId(fixtureId, 'e$index');

Currency _currency(String code) => CurrencyRegistry.bundled.lookup(code)!;

EffectiveDate fixtureDate(fx.Json e) => switch (e['precision']) {
  'dateOnly' => dateOnlyOn(e['date']! as String),
  'instant' => () {
    final parts = (e['localTime']! as String).split(':');
    final effective = instantOn(
      e['date']! as String,
      int.parse(parts[0]),
      int.parse(parts[1]),
    );
    expect(effective.instantUtc, DateTime.parse(e['utc']! as String));
    return effective;
  }(),
  final other => fail('unknown precision $other'),
};

/// "4000.00" for 400000 satang.
String priceText(int minor) =>
    '${minor ~/ 100}.${(minor % 100).toString().padLeft(2, '0')}';

/// One seeding step: a 002 or planning command.
typedef SeedStep = Future<void> Function(ServiceWorld world);

/// The 002 payload of fixture event [e].
CommandPayload eventPayload(fx.Json e, Map<String, Currency> accounts) {
  final date = fixtureDate(e);
  Money money(String account, int minor) =>
      Money(accounts[account]!, minorUnits: minor);
  return switch (e['kind']) {
    'opening' => OpeningPayload(
      accountId: AccountId(e['account']! as String),
      amount: money(e['account']! as String, e['amountMinor']! as int),
      effectiveDate: date,
    ),
    'income' || 'expense' => EntryPayload(
      type: e['kind'] == 'income'
          ? RoutineEntryType.income
          : RoutineEntryType.expense,
      accountId: AccountId(e['account']! as String),
      amount: Money(
        e['currency'] == null
            ? accounts[e['account']! as String]!
            : _currency(e['currency']! as String),
        minorUnits: e['amountMinor']! as int,
      ),
      effectiveDate: date,
    ),
    'transfer' => TransferPayload(
      source: TrackedEndpoint(AccountId(e['from']! as String)),
      destination: TrackedEndpoint(AccountId(e['to']! as String)),
      sourceAmount: money(e['from']! as String, e['amountMinor']! as int),
      effectiveDate: date,
    ),
    'valuation' => ObservationPayload(
      accountId: AccountId(e['account']! as String),
      target: money(e['account']! as String, e['targetMinor']! as int),
      kind: ObservationKind.valuation,
      effectiveDate: date,
    ),
    final other => fail('no 002 command for fixture event $other'),
  };
}

/// Records the fixture's FX rates as 002 FX evidence steps.
List<SeedStep> rateSteps(String id, List<Object?> json, [String tag = 'fx']) =>
    [
      for (final (index, raw) in json.indexed)
        (w) async {
          final r = raw! as fx.Json;
          await w.ledgerOk(
            stableId(id, '$tag$index'),
            RecordFxEvidencePayload(
              evidenceId: stableId(id, '${tag}ev$index'),
              baseCode: r['base']! as String,
              quoteCode: r['quote']! as String,
              quotePerBase: Ratio.ints(
                r['numerator']! as int,
                r['denominator']! as int,
              ),
              asOf: d(r['date']! as String),
              source: r['source']! as String,
            ),
          );
        },
    ];

/// The fixture's ledger events, in fixture order.
List<SeedStep> eventSteps(fx.Json fixture) {
  final id = fixture['id']! as String;
  final accounts = <String, Currency>{
    for (final raw in fixture['accounts']! as List)
      (raw as fx.Json)['id']! as String: _currency(raw['currency']! as String),
  };
  return [
    for (final (index, raw) in (fixture['events']! as List).indexed)
      (w) async => w.ledgerOk(
        eventId(id, index),
        eventPayload(raw as fx.Json, accounts),
      ),
  ];
}

/// Every other command a fixture describes: selections, FX evidence and
/// benchmark prices. They may be recorded in any order relative to the
/// events and to each other.
List<SeedStep> fixtureSteps(fx.Json fixture) {
  final id = fixture['id']! as String;
  return [
    for (final (index, raw) in (fixture['selections']! as List).indexed)
      (w) async {
        final s = raw as fx.Json;
        await w.ledgerOk(
          stableId(id, 'sc$index'),
          ConfirmSelectionPayload(
            selectionId: stableId(id, 's$index'),
            accountId: AccountId(s['account']! as String),
            effectiveDate: dateOnlyOn(s['effective']! as String),
            mode: SelectionMode.values.byName(s['mode']! as String),
          ),
        );
      },
    ...rateSteps(id, fixture['fxRates']! as List),
    for (final (index, raw) in (fixture['benchmarks']! as List).indexed)
      (w) async {
        final b = raw as fx.Json;
        await w.planOk(
          stableId(id, 'pc$index'),
          RecordBenchmarkPricePayload(
            priceId: stableId(id, 'p$index'),
            priceDate: d(b['date']! as String),
            priceText: priceText(b['priceMinor']! as int),
            unit: BenchmarkUnitCode.values.byName(b['unit']! as String),
            source: b['source']! as String,
          ),
        );
      },
  ];
}

/// Creates the fixture's accounts, then runs its steps in fixture order or
/// shuffled by [seed].
Future<void> seedFixture(ServiceWorld w, fx.Json fixture, {int? seed}) async {
  final id = fixture['id']! as String;
  for (final raw in fixture['accounts']! as List) {
    final a = raw as fx.Json;
    await w.ledgerOk(
      stableId(id, 'acc_${a['id']}'),
      CreateAccountPayload(
        accountId: AccountId(a['id']! as String),
        name: 'Synthetic ${a['id']}',
        typeCode: a['type']! as String,
        currencyCode: a['currency']! as String,
      ),
    );
  }
  final events = eventSteps(fixture);
  final others = fixtureSteps(fixture);
  final List<SeedStep> steps;
  if (seed == null) {
    steps = [...events, ...others];
  } else {
    // Selections, FX evidence and prices are shuffled and interleaved at
    // random points. Events keep their recorded order: the 002 ledger
    // asks for review (not a commit) when an earlier submission would
    // leave a transient negative balance, so reordering them is not a
    // sequence the ledger allows.
    final random = Random(seed);
    others.shuffle(random);
    steps = [...events];
    for (final step in others) {
      steps.insert(random.nextInt(steps.length + 1), step);
    }
  }
  for (final step in steps) {
    await step(w);
  }
}

/// A compact, order-independent description of an evaluation for
/// comparisons between seeding orders.
String describeEvaluation(PolicyResult r) => [
  r.status.name,
  r.evidence.name,
  r.reasons.map((x) => x.name).join(','),
  r.selectedBase?.minorUnits,
  r.knownSubtotal?.minorUnits,
  r.hawlStart?.gregorian,
  r.anniversary?.gregorian,
  r.interruptedOn?.gregorian,
  r.zakat?.amount.minorUnits,
  for (final p in r.timeline)
    '${p.date.gregorian} ${p.base?.minorUnits} ${p.classification.name} '
        '${p.transition?.name} ${p.reasons.map((x) => x.name).join(',')}',
].join('|');
