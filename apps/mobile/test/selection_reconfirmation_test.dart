import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/money/currency_registry.dart';
import 'package:mobile/core/money/money.dart';
import 'package:mobile/core/time/effective_date.dart';
import 'package:mobile/features/ledger/domain/accounts.dart';
import 'package:mobile/features/ledger/domain/ledger_models.dart';
import 'package:mobile/features/ledger/domain/selections.dart';

const _first = '00000000-0000-4000-8000-000000000001';
const _second = '00000000-0000-4000-8000-000000000002';

final _thb = CurrencyRegistry.bundled.lookup('THB')!;
final _account = Account(
  id: AccountId('00000000-0000-4000-8000-00000000000a'),
  name: 'Synthetic bank',
  type: AccountType.bank,
  currency: _thb,
);

Money _money(int minor) => Money(_thb, minorUnits: minor);

KnownBalance _balance(int minor, List<String> contributors) =>
    KnownBalance(_money(minor), contributors);

EffectiveDate _date(int day) => EffectiveDate.dateOnly(
  date: CalendarDate(2026, 1, day),
  timeZoneId: 'Asia/Bangkok',
  source: DateEvidenceSource.userEntered,
);

SelectionRevision _original({SelectionMode mode = SelectionMode.specified}) {
  final result = confirmSelection(
    id: _first,
    account: _account,
    effectiveDate: _date(2),
    mode: mode,
    balance: _balance(1000, ['open']),
    recordedAtUtc: DateTime.utc(2026, 1, 2),
    specifiedAmount: mode == SelectionMode.specified ? _money(800) : null,
  );
  return (result as Valid<SelectionRevision>).value;
}

Validated<SelectionRevision> _reconfirm({
  required List<SelectionRevision> history,
  required int amount,
  required KnownBalance balance,
  int day = 5,
}) => reconfirmSpecified(
  id: _second,
  account: _account,
  history: history,
  effectiveDate: _date(day),
  specifiedAmount: _money(amount),
  balance: balance,
  recordedAtUtc: DateTime.utc(2026, 1, 5),
);

SelectionValue _evaluate(
  List<SelectionRevision> history,
  KnownBalance balance, [
  int day = 10,
]) => evaluateSelection(
  history: history,
  balance: balance,
  asOf: CalendarDate(2026, 1, day),
);

void main() {
  test('a later transaction or valuation makes the amount stale', () {
    final history = [_original()];
    for (final balance in [
      _balance(1200, ['open', 'income']),
      _balance(500, ['open', 'valuation']),
      _balance(1000, ['open', 'income', 'expense']),
    ]) {
      final value = _evaluate(history, balance);
      expect(value, isA<StaleSpecified>());
      expect((value as StaleSpecified).lastConfirmed, _money(800));
      expect(selectionGap(value), SelectionGap.stale);
    }
  });

  test('dated reconfirmation clears staleness from that date', () {
    final original = _original();
    final balance = _balance(500, ['open', 'expense']);
    final result = _reconfirm(
      history: [original],
      amount: 500,
      balance: balance,
    );
    final revision = (result as Valid<SelectionRevision>).value;
    expect(revision.priorRevisionId, _first);
    expect(revision.effectiveDate, _date(5));
    final history = [original, revision];
    final value = _evaluate(history, balance);
    expect((value as SelectedAmount).amount, _money(500));
    expect(
      governingSelection(history: history, asOf: CalendarDate(2026, 1, 4)),
      same(original),
    );
  });

  test('an amount above the new balance is rejected, not clamped', () {
    final result = _reconfirm(
      history: [_original()],
      amount: 501,
      balance: _balance(500, ['open', 'expense']),
    );
    expect(result, isA<Invalid<SelectionRevision>>());
  });

  test('reconfirmation needs a governing specified selection', () {
    final balance = _balance(1000, ['open']);
    for (final result in [
      _reconfirm(history: [], amount: 100, balance: balance),
      _reconfirm(history: [_original()], amount: 100, balance: balance, day: 1),
      _reconfirm(
        history: [_original(mode: SelectionMode.undecided)],
        amount: 100,
        balance: balance,
      ),
    ]) {
      expect(result, isA<Invalid<SelectionRevision>>());
    }
  });

  test('unresolved accounts make the comparison incomplete', () {
    final other = AccountId('00000000-0000-4000-8000-00000000000b');
    final undecided = _evaluate([
      _original(mode: SelectionMode.undecided),
    ], _balance(1000, ['open']));
    expect(undecided, isA<UndecidedSelection>());
    final report = SelectionCompleteness.of({
      _account.id: undecided,
      other: ExcludedByUser(_money(0)),
    });
    expect(report.isComplete, isFalse);
    expect(report.gaps, {_account.id: SelectionGap.undecided});
  });

  test('selected and excluded accounts are complete', () {
    final report = SelectionCompleteness.of({
      _account.id: _evaluate([_original()], _balance(1000, ['open'])),
    });
    expect(report.isComplete, isTrue);
    expect(report.gaps, isEmpty);
  });
}
