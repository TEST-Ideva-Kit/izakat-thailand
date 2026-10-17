// Pure builders of 002 ledger histories for the 004 planning suites, and
// the conversion of the 003 policy fixtures into 002 ledger records. The
// fixtures are read from the repository by the 003 loader and never copied.
// Every account, amount and date is synthetic.
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/money/currency_registry.dart';
import 'package:mobile/core/money/money.dart';
import 'package:mobile/core/money/rate_evidence.dart';
import 'package:mobile/core/time/effective_date.dart';
import 'package:mobile/features/ledger/application/ledger_history.dart';
import 'package:mobile/features/ledger/domain/accounts.dart';
import 'package:mobile/features/ledger/domain/aggregation.dart';
import 'package:mobile/features/ledger/domain/ledger_command.dart';
import 'package:mobile/features/ledger/domain/ledger_models.dart';
import 'package:mobile/features/ledger/domain/selections.dart';
import 'package:mobile/features/zakat/domain/benchmark.dart';

import 'fixture_loader.dart' as fx;

final Currency thb = CurrencyRegistry.bundled.lookup('THB')!;
final Currency usd = CurrencyRegistry.bundled.lookup('USD')!;

Currency currencyOf(String code) => CurrencyRegistry.bundled.lookup(code)!;

/// THB minor units (satang).
Money satang(int minor) => Money(thb, minorUnits: minor);

CalendarDate d(String iso) => CalendarDate.tryParseIso(iso)!;

EffectiveDate dateOnlyOn(String iso) => EffectiveDate.dateOnly(
  date: d(iso),
  timeZoneId: 'Asia/Bangkok',
  source: DateEvidenceSource.userEntered,
);

/// A Bangkok (+07:00) instant on [iso] at [hour]:[minute].
EffectiveDate instantOn(String iso, int hour, [int minute = 0]) =>
    EffectiveDate.instant(
      date: d(iso),
      time: LocalTime.tryCreate(hour, minute)!,
      utcOffsetMinutes: 7 * 60,
      timeZoneId: 'Asia/Bangkok',
      source: DateEvidenceSource.userEntered,
    )!;

final DateTime _audit = DateTime.utc(2026, 10, 17);

/// Builds a confirmed 002 ledger (accounts, operation revisions with their
/// command kinds, selections, groups, representations and FX evidence)
/// without a database, as `LedgerService` would have stored it.
final class LedgerBuilder {
  final Map<AccountId, Account> accounts = {};
  final List<OperationRevision> revisions = [];
  final Map<CommandId, OperationKind> kinds = {};
  final Map<AccountId, List<SelectionRevision>> selections = {};
  final List<AggregationGroup> groups = [];
  final List<AggregationRevision> representations = [];
  final List<RateEvidence> rates = [];
  final Map<String, String> replacements = {};
  final Map<String, String> retirements = {};

  Account account(
    String id, {
    AccountType type = AccountType.bank,
    String currency = 'THB',
  }) => accounts[AccountId(id)] = Account(
    id: AccountId(id),
    name: 'Synthetic $id',
    type: type,
    currency: currencyOf(currency),
  );

  Money _money(String account, int minor) =>
      Money(accounts[AccountId(account)]!.currency, minorUnits: minor);

  Movement _move(String account, int minor, MovementRole role) => Movement(
    accountId: AccountId(account),
    amount: _money(account, minor),
    role: role,
  );

  OperationRevision _add(
    String id,
    OperationKind kind,
    EntryType type,
    EffectiveDate date,
    List<Movement> movements, {
    TransferDetails? transfer,
    ObservationDetails? observation,
    String? category,
    OperationId? linked,
  }) {
    final revision = OperationRevision(
      operationId: OperationId(id),
      revision: 1,
      commandId: CommandId('c-$id-1'),
      type: type,
      state: RecordState.confirmed,
      effectiveDate: date,
      movements: movements,
      source: EntrySource.manual,
      recordedAtUtc: _audit,
      categoryId: category,
      linkedOperationId: linked,
      transfer: transfer,
      observation: observation,
    );
    revisions.add(revision);
    kinds[revision.commandId] = kind;
    return revision;
  }

  void opening(String id, String account, int minor, EffectiveDate date) =>
      _add(id, OperationKind.recordOpening, EntryType.opening, date, [
        _move(account, minor, MovementRole.opening),
      ]);

  void income(
    String id,
    String account,
    int minor,
    EffectiveDate date, {
    String? category,
  }) => _add(id, OperationKind.postIncome, EntryType.income, date, [
    _move(account, minor, MovementRole.income),
  ], category: category);

  void expense(String id, String account, int minor, EffectiveDate date) =>
      _add(id, OperationKind.postExpense, EntryType.expense, date, [
        _move(account, -minor, MovementRole.expense),
      ]);

  /// [signedMinor] is the refund's signed balance effect.
  void refund(String id, String account, int signedMinor, EffectiveDate date) =>
      _add(id, OperationKind.postRefund, EntryType.refund, date, [
        _move(account, signedMinor, MovementRole.refund),
      ]);

  void reversal(
    String id,
    String account,
    int signedMinor,
    EffectiveDate date, {
    String? of,
  }) => _add(id, OperationKind.postReversal, EntryType.reversal, date, [
    _move(account, signedMinor, MovementRole.reversal),
  ], linked: of == null ? null : OperationId(of));

  void transfer(
    String id,
    String from,
    String to,
    int minor,
    EffectiveDate date, {
    int? toMinor,
    int? fee,
  }) => _add(
    id,
    OperationKind.transfer,
    EntryType.transfer,
    date,
    [
      _move(from, -minor, MovementRole.principal),
      _move(to, toMinor ?? minor, MovementRole.principal),
      if (fee != null) _move(from, -fee, MovementRole.fee),
    ],
    transfer: TransferDetails(
      source: TrackedEndpoint(AccountId(from)),
      destination: TrackedEndpoint(AccountId(to)),
      sourceAmount: _money(from, minor),
      destinationAmount: _money(to, toMinor ?? minor),
      fee: fee == null ? null : _money(from, fee),
      feeAccountId: fee == null ? null : AccountId(from),
    ),
  );

  /// A transfer with one untracked owned endpoint.
  void untrackedTransfer(
    String id,
    EffectiveDate date, {
    String? from,
    String? to,
    required int minor,
  }) {
    final tracked = from ?? to!;
    _add(
      id,
      OperationKind.transfer,
      EntryType.transfer,
      date,
      [_move(tracked, from != null ? -minor : minor, MovementRole.principal)],
      transfer: TransferDetails(
        source: from != null
            ? TrackedEndpoint(AccountId(from))
            : const UntrackedEndpoint('Synthetic elsewhere'),
        destination: to != null
            ? TrackedEndpoint(AccountId(to))
            : const UntrackedEndpoint('Synthetic elsewhere'),
        sourceAmount: _money(tracked, minor),
        destinationAmount: _money(tracked, minor),
      ),
    );
  }

  void observation(
    String id,
    String account,
    int target,
    EffectiveDate date, {
    ObservationKind kind = ObservationKind.valuation,
  }) => _add(
    id,
    OperationKind.confirmObservation,
    kind == ObservationKind.valuation
        ? EntryType.valuation
        : EntryType.reconciliation,
    date,
    const [],
    observation: ObservationDetails(
      accountId: AccountId(account),
      target: _money(account, target),
      kind: kind,
      coverage: ObservationCoverage(),
    ),
  );

  void ownershipAdjustment(
    String id,
    String account,
    int signedMinor,
    EffectiveDate date,
  ) => _add(
    id,
    OperationKind.adjustOwnership,
    EntryType.ownershipAdjustment,
    date,
    [_move(account, signedMinor, MovementRole.adjustment)],
  );

  /// An investment sale: the pre-sale valuation, gross proceeds moved to
  /// [cash] and an optional fee, as `recordSale` stores it.
  void sale(
    String id, {
    required String investment,
    required String cash,
    required int preSaleValue,
    required int gross,
    int? fee,
    required EffectiveDate date,
  }) => _add(
    id,
    OperationKind.recordSale,
    EntryType.transfer,
    date,
    [
      _move(investment, -gross, MovementRole.principal),
      _move(cash, gross, MovementRole.principal),
      if (fee != null) _move(cash, -fee, MovementRole.fee),
    ],
    observation: ObservationDetails(
      accountId: AccountId(investment),
      target: _money(investment, preSaleValue),
      kind: ObservationKind.valuation,
      coverage: ObservationCoverage(),
    ),
    transfer: TransferDetails(
      source: TrackedEndpoint(AccountId(investment)),
      destination: TrackedEndpoint(AccountId(cash)),
      sourceAmount: _money(investment, gross),
      destinationAmount: _money(cash, gross),
      fee: fee == null ? null : _money(cash, fee),
      feeAccountId: fee == null ? null : AccountId(cash),
      sale: SaleEvidence(
        kind: SaleKind.partial,
        recordedPreSaleBalance: _money(investment, preSaleValue),
        removedValue: _money(investment, gross),
        grossProceeds: _money(investment, gross),
        feeConfirmed: fee != null,
      ),
    ),
  );

  /// A correction: a new revision of [id] written by [kind].
  void revise(
    String id,
    OperationRevision Function(OperationRevision prior) change, {
    OperationKind kind = OperationKind.reviseOperation,
  }) {
    final prior = revisions.lastWhere((r) => r.operationId.value == id);
    final next = change(prior);
    revisions.add(next);
    kinds[next.commandId] = kind;
  }

  /// The next revision of [prior] with the given fields replaced.
  OperationRevision successorOf(
    OperationRevision prior, {
    EffectiveDate? date,
    List<Movement>? movements,
    TransferDetails? transfer,
    RecordState? state,
  }) => prior.successor(
    commandId: CommandId('c-${prior.operationId.value}-${prior.revision + 1}'),
    recordedAtUtc: _audit,
    reason: 'Synthetic correction',
    effectiveDate: date,
    movements: movements,
    transfer: transfer,
    state: state,
  );

  void voidOperation(String id) => revise(
    id,
    (prior) => successorOf(prior, state: RecordState.voided),
    kind: OperationKind.voidOperation,
  );

  Movement move(String account, int minor, MovementRole role) =>
      _move(account, minor, role);

  void select(
    String id,
    String account,
    String date,
    SelectionMode mode, {
    int? specified,
    String? prior,
  }) {
    final a = accounts[AccountId(account)]!;
    selections
        .putIfAbsent(a.id, () => [])
        .add(
          SelectionRevision(
            id: id,
            accountId: a.id,
            currency: a.currency,
            effectiveDate: dateOnlyOn(date),
            mode: mode,
            recordedAtUtc: _audit,
            specifiedAmount: specified == null
                ? null
                : Money(a.currency, minorUnits: specified),
            priorRevisionId: prior,
          ),
        );
  }

  void group(String id, String total, List<String> holdings) => groups.add(
    AggregationGroup(
      id: id,
      totalAccountId: AccountId(total),
      holdingAccountIds: [for (final h in holdings) AccountId(h)],
    ),
  );

  void represent(
    String id,
    String group,
    String date,
    Representation representation, {
    int? reconciled,
  }) => representations.add(
    AggregationRevision(
      id: id,
      groupId: group,
      effectiveDate: d(date),
      representation: representation,
      reconciliation: reconciled == null
          ? null
          : SwitchReconciliation(reconciledValue: satang(reconciled)),
    ),
  );

  void rate(
    String id,
    String date,
    String base,
    String quote,
    Ratio quotePerBase, {
    String source = 'Synthetic bank board',
  }) => rates.add(
    RateEvidence(
      id: id,
      rate: (FxRate.of(
        currencyOf(base),
        currencyOf(quote),
        quotePerBase,
      ) as MoneyOk<FxRate>).value,
      asOf: d(date),
      origin: RateOrigin.userSupplied,
      source: source,
      recordedAtUtc: _audit,
    ),
  );

  LedgerHistorySnapshot history(String asOf, {int revision = 1, int? seed}) {
    List<T> order<T>(List<T> items) {
      if (seed == null) return items;
      return items.toList()..shuffle(Random(seed));
    }

    return LedgerHistorySnapshot.fromLedger(
      revision: LedgerRevision(revision),
      asOf: d(asOf),
      context: LedgerContext(
        accounts: order(accounts.values.toList()),
        revisions: order(revisions),
        today: d(asOf),
        recordedAtUtc: _audit,
        groups: order(groups),
        aggregationRevisions: order(representations),
      ),
      selections: {for (final e in selections.entries) e.key: order(e.value)},
      suppliedRates: order(rates),
      rateReplacements: replacements,
      rateRetirements: retirements,
      commandKinds: kinds,
    );
  }
}

/// The 002 ledger a 003 fixture describes: its accounts, events (with the
/// 003 loader's event IDs `FX-nn-ei`), selections and FX rates. Benchmark
/// prices are planning records, returned separately by [fixturePrices].
LedgerBuilder fixtureLedger(fx.Json fixture) {
  final id = fixture['id']! as String;
  final ledger = LedgerBuilder();
  for (final raw in fixture['accounts']! as List) {
    final a = raw as fx.Json;
    ledger.account(
      a['id']! as String,
      type: AccountType.values.byName(a['type']! as String),
      currency: a['currency']! as String,
    );
  }
  for (final (index, raw) in (fixture['events']! as List).indexed) {
    final e = raw as fx.Json;
    final eventId = '$id-e$index';
    final date = switch (e['precision']) {
      'dateOnly' => dateOnlyOn(e['date']! as String),
      'instant' => _fixtureInstant(e),
      final other => fail('unknown precision $other'),
    };
    switch (e['kind']) {
      case 'opening':
        ledger.opening(
          eventId,
          e['account']! as String,
          e['amountMinor']! as int,
          date,
        );
      case 'income':
        ledger.income(
          eventId,
          e['account']! as String,
          e['amountMinor']! as int,
          date,
          category: e['category'] as String?,
        );
      case 'expense':
        ledger.expense(
          eventId,
          e['account']! as String,
          e['amountMinor']! as int,
          date,
        );
      case 'transfer':
        ledger.transfer(
          eventId,
          e['from']! as String,
          e['to']! as String,
          e['amountMinor']! as int,
          date,
        );
      case 'valuation':
        ledger.observation(
          eventId,
          e['account']! as String,
          e['targetMinor']! as int,
          date,
        );
      default:
        fail('$eventId: no 002 operation for ${e['kind']}');
    }
  }
  for (final (index, raw) in (fixture['selections']! as List).indexed) {
    final s = raw as fx.Json;
    ledger.select(
      '$id-s$index',
      s['account']! as String,
      s['effective']! as String,
      SelectionMode.values.byName(s['mode']! as String),
    );
  }
  addFixtureRates(ledger, id, fixture['fxRates']! as List);
  return ledger;
}

/// Records a fixture's FX rates as 002 FX evidence.
void addFixtureRates(LedgerBuilder ledger, String id, List<Object?> json) {
  for (final (index, raw) in json.indexed) {
    final r = raw! as fx.Json;
    ledger.rate(
      '$id-fx$index',
      r['date']! as String,
      r['base']! as String,
      r['quote']! as String,
      Ratio.ints(r['numerator']! as int, r['denominator']! as int),
      source: r['source']! as String,
    );
  }
}

EffectiveDate _fixtureInstant(fx.Json e) {
  final parts = (e['localTime']! as String).split(':');
  final effective = instantOn(
    e['date']! as String,
    int.parse(parts[0]),
    int.parse(parts[1]),
  );
  expect(effective.instantUtc, DateTime.parse(e['utc']! as String));
  return effective;
}

/// The fixture's benchmark prices as 003 values (T004); T005 routes the
/// same prices through planning records instead.
List<BenchmarkPrice> fixturePrices(fx.Json document, fx.Json fixture) => [
  for (final raw in fixture['benchmarks']! as List)
    BenchmarkPrice.tryCreate(
      date: d((raw as fx.Json)['date']! as String),
      price: satang(raw['priceMinor']! as int),
      unit: fx.unitFromJson(document, raw['unit']! as String),
      source: raw['source']! as String,
      userSupplied: true,
    )!,
];
