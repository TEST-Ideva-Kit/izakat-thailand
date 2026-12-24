import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/money/currency_registry.dart';
import 'package:mobile/core/money/money.dart';
import 'package:mobile/core/time/effective_date.dart';
import 'package:mobile/features/ledger/domain/accounts.dart';
import 'package:mobile/features/ledger/domain/ledger_models.dart';
import 'package:mobile/features/ledger/domain/valuation.dart';

final _thb = CurrencyRegistry.bundled.lookup('THB')!;
const _id = AccountId('inv');
final _account = Account(
  id: _id,
  name: 'Synthetic fund',
  type: AccountType.investment,
  currency: _thb,
);

Money _money(int minor) => Money(_thb, minorUnits: minor);

EffectiveDate _date(int month, [int day = 1]) => EffectiveDate.dateOnly(
  date: CalendarDate(2026, month, day),
  timeZoneId: 'Asia/Bangkok',
  source: DateEvidenceSource.userEntered,
);

OperationRevision _record(
  String id,
  EntryType type,
  MovementRole role,
  int minor,
  int month, {
  EntrySource source = EntrySource.manual,
  RecordState state = RecordState.confirmed,
}) => OperationRevision(
  operationId: OperationId(id),
  revision: 1,
  commandId: CommandId('c-$id'),
  type: type,
  state: state,
  effectiveDate: _date(month),
  movements: [Movement(accountId: _id, amount: _money(minor), role: role)],
  source: source,
  recordedAtUtc: DateTime.utc(2026),
);

final _opening = _record(
  'open',
  EntryType.opening,
  MovementRole.opening,
  100000,
  1,
);
final _transfer = _record(
  'move',
  EntryType.transfer,
  MovementRole.principal,
  50001,
  2,
);

Validated<InvestmentValuationPreview> _preview({
  Money? total,
  EffectiveDate? date,
  List<OperationRevision>? history,
  ObservationCoverage? coverage,
  Account? account,
}) => previewInvestmentValuation(
  account: account ?? _account,
  history: history ?? [_opening, _transfer],
  operationId: const OperationId('value'),
  newTotal: total,
  effectiveDate: date,
  today: CalendarDate(2026, 12, 1),
  coverage: coverage,
);

InvestmentValuationPreview _ok(Validated<InvestmentValuationPreview> result) =>
    (result as Valid<InvestmentValuationPreview>).value;

List<FieldError> _errors(Validated<InvestmentValuationPreview> result) =>
    (result as Invalid<InvestmentValuationPreview>).errors;

void main() {
  test('new total replaces the value after posted transfers', () {
    final preview = _ok(_preview(total: _money(180000), date: _date(3)));
    expect(preview.ledgerValue, _money(150001));
    expect(preview.adjustment, _money(29999));
    expect(preview.newTotal, _money(180000));
    expect(preview.toPayload().observationKind, ObservationKind.valuation);
    expect(preview.toPayload().target, _money(180000));
  });

  test('losses and a deliberate zero are exact', () {
    final loss = _ok(_preview(total: _money(150000), date: _date(3)));
    expect(loss.adjustment, _money(-1));
    final zero = _ok(_preview(total: _money(0), date: _date(3)));
    expect(zero.adjustment, _money(-150001));
  });

  test('later and voided transfers are not covered', () {
    final later = _ok(_preview(total: _money(100000), date: _date(1, 15)));
    expect(later.ledgerValue, _money(100000));
    final voided = _record(
      'void',
      EntryType.transfer,
      MovementRole.principal,
      700,
      2,
      state: RecordState.voided,
    );
    final preview = _ok(
      _preview(
        total: _money(100000),
        date: _date(3),
        history: [_opening, voided],
      ),
    );
    expect(preview.adjustment, _money(0));
  });

  test('unknown ledger value is not treated as zero', () {
    final preview = _ok(
      _preview(total: _money(500), date: _date(3), history: [_transfer]),
    );
    expect(preview.resolved, isTrue);
    expect(preview.ledgerValue, isNull);
    expect(preview.adjustment, isNull);
  });

  test('same-day transfer needs explicit coverage', () {
    final unknown = _ok(_preview(total: _money(180000), date: _date(2)));
    expect(unknown.resolved, isFalse);
    expect(unknown.adjustment, isNull);
    expect(unknown.coverageIssues, isNotEmpty);
    final included = _ok(
      _preview(
        total: _money(180000),
        date: _date(2),
        coverage: ObservationCoverage(included: [_transfer.operationId]),
      ),
    );
    expect(included.adjustment, _money(29999));
    final excluded = _ok(
      _preview(
        total: _money(180000),
        date: _date(2),
        coverage: ObservationCoverage(excluded: [_transfer.operationId]),
      ),
    );
    expect(excluded.adjustment, _money(80000));
  });

  test('missing values are rejected', () {
    expect(_errors(_preview()), const [
      FieldError('target', FieldErrorCode.required),
      FieldError('effectiveDate', FieldErrorCode.required),
    ]);
  });

  test('negative, future and non-investment input is rejected', () {
    expect(_errors(_preview(total: _money(-1), date: _date(3))), const [
      FieldError('target', FieldErrorCode.mustBeNonNegative),
    ]);
    expect(_errors(_preview(total: _money(1), date: _date(12, 2))), const [
      FieldError('effectiveDate', FieldErrorCode.invalidDate),
    ]);
    final cash = Account(
      id: _id,
      name: 'Synthetic cash',
      type: AccountType.cash,
      currency: _thb,
    );
    expect(
      _errors(_preview(total: _money(1), date: _date(3), account: cash)),
      const [FieldError('accountId', FieldErrorCode.notAllowedForAccountType)],
    );
  });

  test('adjustments stay distinct from manual entries and imports', () {
    OperationRevision entry(EntryType type, EntrySource source) =>
        _record('r', type, MovementRole.income, 1, 1, source: source);
    expect(
      recordOriginOf(entry(EntryType.income, EntrySource.manual)),
      RecordOrigin.manualEntry,
    );
    expect(
      recordOriginOf(entry(EntryType.income, EntrySource.slip)),
      RecordOrigin.imported,
    );
    expect(
      recordOriginOf(entry(EntryType.valuation, EntrySource.manual)),
      RecordOrigin.valuationAdjustment,
    );
    expect(
      recordOriginOf(entry(EntryType.reconciliation, EntrySource.manual)),
      RecordOrigin.reconciliationAdjustment,
    );
  });
}
