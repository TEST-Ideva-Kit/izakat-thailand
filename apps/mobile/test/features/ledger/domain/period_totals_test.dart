import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/money/currency_registry.dart';
import 'package:mobile/core/money/money.dart';
import 'package:mobile/core/time/effective_date.dart';
import 'package:mobile/features/ledger/application/ledger_history.dart';
import 'package:mobile/features/ledger/domain/ledger_models.dart';

final thb = CurrencyRegistry.bundled.lookup('THB')!;
const a = AccountId('syn-a');
const b = AccountId('syn-b');

Money m(int minor) => Money(thb, minorUnits: minor);

OperationRevision rev(
  String id,
  EntryType type,
  CalendarDate date,
  List<Movement> movements, {
  OperationId? linked,
  TransferDetails? transfer,
}) => OperationRevision(
  operationId: OperationId(id),
  revision: 1,
  commandId: CommandId('cmd-$id'),
  type: type,
  state: RecordState.confirmed,
  effectiveDate: EffectiveDate.dateOnly(
    date: date,
    timeZoneId: 'Asia/Bangkok',
    source: DateEvidenceSource.userEntered,
  ),
  movements: movements,
  source: EntrySource.manual,
  recordedAtUtc: DateTime.utc(2026, 2, 1),
  linkedOperationId: linked,
  transfer: transfer,
);

Movement mv(AccountId id, int minor, MovementRole role) =>
    Movement(accountId: id, amount: m(minor), role: role);

List<OperationRevision> transfers() => [
  rev(
    'tr-1',
    EntryType.transfer,
    CalendarDate(2026, 1, 10),
    [
      mv(a, -500000, MovementRole.principal),
      mv(b, 500000, MovementRole.principal),
      mv(a, -1500, MovementRole.fee),
    ],
    transfer: TransferDetails(
      source: const TrackedEndpoint(a),
      destination: const TrackedEndpoint(b),
      sourceAmount: m(500000),
      destinationAmount: m(500000),
      fee: m(1500),
      feeAccountId: a,
    ),
  ),
  rev(
    'tr-2',
    EntryType.transfer,
    CalendarDate(2026, 1, 11),
    [mv(a, -500000, MovementRole.principal)],
    transfer: TransferDetails(
      source: const TrackedEndpoint(a),
      destination: const UntrackedEndpoint('Other bank'),
      sourceAmount: m(500000),
      destinationAmount: m(500000),
    ),
  ),
];

List<OperationRevision> ledger() => [
  rev('inc-1', EntryType.income, CalendarDate(2026, 1, 1), [
    mv(a, 3000000, MovementRole.income),
  ]),
  rev('inc-out', EntryType.income, CalendarDate(2025, 12, 31), [
    mv(a, 100000, MovementRole.income),
  ]),
  rev('exp-out', EntryType.expense, CalendarDate(2026, 2, 1), [
    mv(a, -100000, MovementRole.expense),
  ]),
  rev('exp-1', EntryType.expense, CalendarDate(2026, 1, 31), [
    mv(a, -123456, MovementRole.expense),
  ]),
  rev('exp-2', EntryType.expense, CalendarDate(2026, 1, 15), [
    mv(a, -50000, MovementRole.expense),
  ]),
  rev('ref-1', EntryType.refund, CalendarDate(2026, 1, 16), [
    mv(a, 20025, MovementRole.refund),
  ], linked: const OperationId('exp-2')),
  rev('rev-1', EntryType.reversal, CalendarDate(2026, 1, 20), [
    mv(a, 10000, MovementRole.reversal),
  ], linked: const OperationId('exp-2')),
  ...transfers(),
  rev('val-1', EntryType.valuation, CalendarDate(2026, 1, 12), [
    mv(b, 70000, MovementRole.adjustment),
  ]),
  rev('rec-1', EntryType.reconciliation, CalendarDate(2026, 1, 13), [
    mv(a, -30000, MovementRole.adjustment),
  ]),
  rev('zakat-1', EntryType.expense, CalendarDate(2026, 1, 14), [
    mv(a, -250000, MovementRole.expense),
  ]),
];

PeriodTotals totals(
  List<OperationRevision> revisions, {
  Set<OperationId> zakat = const {},
}) {
  final result = periodTotals(
    revisions: revisions,
    currency: thb,
    from: CalendarDate(2026, 1, 1),
    to: CalendarDate(2026, 1, 31),
    zakatPaymentOperations: zakat,
  );
  return (result as MoneyOk<PeriodTotals>).value;
}

void main() {
  test('exact totals with inclusive bounds, refunds and fees', () {
    final t = totals(ledger(), zakat: {const OperationId('zakat-1')});
    expect(t.income.minorUnits, 3000000);
    // 1,234.56 + 500 - 200.25 - 100 + 15 fee = 1,449.31
    expect(t.expense.minorUnits, 144931);
    expect(t.expense.currency, thb);
  });

  test('zakat payment is excluded from both totals', () {
    final withZakat = totals(ledger());
    final excluded = totals(ledger(), zakat: {const OperationId('zakat-1')});
    expect(withZakat.expense.minorUnits - excluded.expense.minorUnits, 250000);
    expect(excluded.income.minorUnits, withZakat.income.minorUnits);
    final onlyZakat = totals(
      ledger().where((r) => r.operationId.value == 'zakat-1').toList(),
      zakat: {const OperationId('zakat-1')},
    );
    expect(onlyZakat.income.minorUnits, 0);
    expect(onlyZakat.expense.minorUnits, 0);
  });

  test('5,000 THB transfers, incomplete too, count only the fee', () {
    final t = totals(transfers());
    expect(t.income.minorUnits, 0);
    expect(t.expense.minorUnits, 1500);
    final incomplete = totals([transfers().last]);
    expect(incomplete.income.isZero, isTrue);
    expect(incomplete.expense.isZero, isTrue);
  });

  test('valuation and reconciliation adjustments are excluded', () {
    final t = totals(
      ledger()
          .where(
            (r) =>
                r.type == EntryType.valuation ||
                r.type == EntryType.reconciliation,
          )
          .toList(),
    );
    expect(t.income.minorUnits, 0);
    expect(t.expense.minorUnits, 0);
  });

  test('from and to dates are inclusive', () {
    final t = totals(
      ledger()
          .where((r) => r.operationId.value.startsWith(RegExp('inc|exp-1')))
          .toList(),
    );
    expect(t.income.minorUnits, 3000000);
    expect(t.expense.minorUnits, 123456);
  });

  test('rejects an inverted range', () {
    expect(
      () => periodTotals(
        revisions: const [],
        currency: thb,
        from: CalendarDate(2026, 2, 1),
        to: CalendarDate(2026, 1, 1),
      ),
      throwsArgumentError,
    );
  });
}
