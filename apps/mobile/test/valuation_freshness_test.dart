import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/money/currency_registry.dart';
import 'package:mobile/core/money/money.dart';
import 'package:mobile/core/time/effective_date.dart';
import 'package:mobile/features/ledger/domain/accounts.dart';
import 'package:mobile/features/ledger/domain/ledger_models.dart';
import 'package:mobile/features/ledger/domain/valuation_freshness.dart';

final _thb = CurrencyRegistry.bundled.lookup('THB')!;
const _id = AccountId('synthetic-invest');
final _anniversary = CalendarDate(2026, 6, 15);
final _today = CalendarDate(2026, 7, 1);

Account _account(AccountId id, AccountType type, {bool archived = false}) =>
    Account(
      id: id,
      name: 'Synthetic',
      type: type,
      currency: _thb,
      archived: archived,
    );

OperationRevision _observation(
  String operation,
  CalendarDate date, {
  ObservationKind kind = ObservationKind.valuation,
  int revision = 1,
}) {
  final zero = Money.fromMinor(_thb, BigInt.zero) as MoneyOk<Money>;
  return OperationRevision(
    operationId: OperationId(operation),
    revision: revision,
    parentRevision: revision == 1 ? null : revision - 1,
    commandId: CommandId('$operation-$revision'),
    type: kind == ObservationKind.valuation
        ? EntryType.valuation
        : EntryType.reconciliation,
    state: RecordState.confirmed,
    effectiveDate: EffectiveDate.dateOnly(
      date: date,
      timeZoneId: 'Asia/Bangkok',
      source: DateEvidenceSource.userEntered,
    ),
    movements: const [],
    source: EntrySource.manual,
    recordedAtUtc: DateTime.utc(2026),
    observation: ObservationDetails(
      accountId: _id,
      target: zero.value,
      kind: kind,
      coverage: ObservationCoverage(),
    ),
  );
}

InvestmentValuationStatus _status(
  List<OperationRevision> history, {
  CalendarDate? today,
  CalendarDate? anniversary,
}) => investmentValuationStatuses(
  accounts: [_account(_id, AccountType.investment)],
  history: history,
  today: today ?? _today,
  anniversary: anniversary ?? _anniversary,
).single;

void main() {
  test('no valuation stays unknown and is due', () {
    final status = _status([]);
    expect(status.lastValuationDate, isNull);
    expect(status.prompt, ValuationPrompt.due);
    expect(status.provesContinuousNisab, isFalse);
  });

  test('earlier or later snapshots do not cover the anniversary', () {
    for (final date in [CalendarDate(2026, 6, 14), CalendarDate(2026, 6, 16)]) {
      final status = _status([_observation('a', date)]);
      expect(status.lastValuationDate, date);
      expect(status.prompt, ValuationPrompt.due);
    }
  });

  test('a zero valuation on the anniversary is a real observation', () {
    final status = _status([
      _observation('a', _anniversary),
    ], today: _anniversary);
    expect(status.lastValuationDate, _anniversary);
    expect(status.prompt, ValuationPrompt.observedOnAnniversary);
    expect(status.provesContinuousNisab, isFalse);
  });

  test('reconciliation observes the date but is not a valuation', () {
    final status = _status([
      _observation('a', _anniversary, kind: ObservationKind.reconciliation),
    ]);
    expect(status.lastValuationDate, isNull);
    expect(status.prompt, ValuationPrompt.observedOnAnniversary);
  });

  test('not due the day before the anniversary', () {
    final status = _status([], today: CalendarDate(2026, 6, 14));
    expect(status.prompt, ValuationPrompt.notYetDue);
  });

  test('latest date wins and future snapshots are ignored', () {
    final status = _status([
      _observation('b', CalendarDate(2026, 5, 2)),
      _observation('a', CalendarDate(2026, 3, 1)),
      _observation('c', CalendarDate(2026, 8, 1)),
    ]);
    expect(status.lastValuationDate, CalendarDate(2026, 5, 2));
  });

  test('a superseded revision does not count', () {
    final status = _status([
      _observation('a', _anniversary),
      _observation('a', CalendarDate(2026, 6, 1), revision: 2),
    ]);
    expect(status.lastValuationDate, CalendarDate(2026, 6, 1));
    expect(status.prompt, ValuationPrompt.due);
  });

  test('unknown anniversary, archived and non-investment accounts', () {
    final statuses = investmentValuationStatuses(
      accounts: [
        _account(const AccountId('synthetic-cash'), AccountType.cash),
        _account(_id, AccountType.investment, archived: true),
      ],
      history: [],
      today: _today,
      anniversary: null,
    );
    expect(statuses.single.accountId, _id);
    expect(statuses.single.prompt, ValuationPrompt.anniversaryUnknown);
  });
}
