// Synthetic THB fixtures for owned accounts and dated selections.
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/money/currency_registry.dart';
import 'package:mobile/core/money/money.dart';
import 'package:mobile/core/time/effective_date.dart';
import 'package:mobile/features/ledger/domain/accounts.dart';
import 'package:mobile/features/ledger/domain/ledger_models.dart';
import 'package:mobile/features/ledger/domain/selections.dart';

final Currency thb = CurrencyRegistry.bundled.lookup('THB')!;
final Currency usd = CurrencyRegistry.bundled.lookup('USD')!;

Money baht(int whole) => Money(thb, minorUnits: whole * 100);

EffectiveDate on(int m, int d) => EffectiveDate.dateOnly(
  date: CalendarDate(2026, m, d),
  timeZoneId: 'Asia/Bangkok',
  source: DateEvidenceSource.userEntered,
);

T valid<T>(Validated<T> result) => switch (result) {
  Valid<T>(:final value) => value,
  Invalid<T>(:final errors) => fail('expected valid, got $errors'),
};

List<FieldErrorCode> errors<T>(Validated<T> result) => switch (result) {
  Valid<T>(:final value) => fail('expected invalid, got $value'),
  Invalid<T>(:final errors) => errors.map((e) => e.code).toList(),
};

Account account(String id, {String type = 'bank', String currency = 'THB'}) =>
    valid(
      validateNewAccount(
        id: AccountId(id),
        name: 'Synthetic $id',
        typeCode: type,
        currencyCode: currency,
      ),
    );

OperationRevision op(
  String id,
  EffectiveDate date,
  List<Movement> movements, {
  int revision = 1,
  EntryType type = EntryType.expense,
  RecordState state = RecordState.confirmed,
}) => OperationRevision(
  operationId: OperationId(id),
  revision: revision,
  parentRevision: revision > 1 ? revision - 1 : null,
  commandId: CommandId('cmd-$id-$revision'),
  type: type,
  state: state,
  effectiveDate: date,
  movements: movements,
  source: EntrySource.manual,
  recordedAtUtc: DateTime.utc(2026, 10, 1),
);

Movement move(Account a, int whole, MovementRole role) =>
    Movement(accountId: a.id, amount: baht(whole), role: role);

OperationRevision opening(Account a, int whole, {EffectiveDate? date}) => op(
  'open-${a.id.value}',
  date ?? on(1, 1),
  [move(a, whole, MovementRole.opening)],
  type: EntryType.opening,
);

KnownBalance known(AccountBalance balance) => switch (balance) {
  KnownBalance() => balance,
  UnknownBalance(:final reason) => fail('expected known balance, got $reason'),
};

void main() {
  group('supported account types', () {
    test('cash, bank, e-wallet and investment are supported', () {
      for (final code in ['cash', 'bank', 'eWallet', 'investment']) {
        expect(account('a-$code', type: code).type.name, code);
      }
    });

    test('unsupported types cannot enter through a generic category', () {
      for (final code in ['gold', 'crypto', 'other', 'business', 'loan', '']) {
        expect(
          errors(
            validateNewAccount(
              id: const AccountId('x'),
              name: 'Synthetic',
              typeCode: code,
              currencyCode: 'THB',
            ),
          ),
          [FieldErrorCode.unsupportedAccountType],
          reason: code,
        );
      }
    });

    test('investment subtype and ticker are descriptive only', () {
      final fund = valid(
        validateNewAccount(
          id: const AccountId('fund'),
          name: 'Synthetic fund',
          typeCode: 'investment',
          currencyCode: 'THB',
          investmentSubtype: 'mutual fund',
          tickerLabel: 'SYN-FUND',
        ),
      );
      expect(fund.tickerLabel, 'SYN-FUND');
      expect(
        errors(
          validateNewAccount(
            id: const AccountId('cash'),
            name: 'Synthetic cash',
            typeCode: 'cash',
            currencyCode: 'THB',
            tickerLabel: 'SYN',
          ),
        ),
        [FieldErrorCode.notAllowedForAccountType],
      );
    });

    test('name, ID and currency are validated', () {
      expect(
        errors(
          validateNewAccount(
            id: const AccountId('bad id'),
            name: '  ',
            typeCode: 'bank',
            currencyCode: 'XYZ',
          ),
        ),
        [
          FieldErrorCode.invalidStableId,
          FieldErrorCode.required,
          FieldErrorCode.unsupportedCurrency,
        ],
      );
    });

    test('currency is immutable after the first confirmed operation', () {
      final bank = account('bank');
      expect(
        valid(changeAccountCurrency(bank, usd, hasConfirmedOperation: false))
            .currency,
        usd,
      );
      expect(
        errors(changeAccountCurrency(bank, usd, hasConfirmedOperation: true)),
        [FieldErrorCode.currencyImmutable],
      );
    });

    test('archiving keeps identity and currency', () {
      final archived = account('bank').archive();
      expect(archived.archived, isTrue);
      expect(archived.id, const AccountId('bank'));
      expect(archived.currency, thb);
    });
  });

  group('owned balances and ownership evidence', () {
    test('Story 1 openings record wealth of 169,000 THB', () {
      final cash = account('cash', type: 'cash');
      final fund = account('fund', type: 'investment');
      final stocks = account('stocks', type: 'investment');
      final ops = [
        opening(cash, 40000),
        opening(fund, 120000),
        opening(stocks, 9000),
      ];
      final balances = [cash, fund, stocks].map(
        (a) => known(ownedBalanceAt(a, ops, CalendarDate(2026, 1, 1))).amount,
      );
      expect((Money.sum(thb, balances) as MoneyOk<Money>).value, baht(169000));
    });

    test(
      '100,000 at 50% then an owned 5,000 withdrawal is 45,000, not 22,500',
      () {
        final joint = account('joint');
        final evidence = valid(
          deriveOwnedAmount(
            wholeValue: baht(100000),
            share: valid(parseOwnershipPercent('50')),
          ),
        );
        expect(evidence.ownedAmount, baht(50000));
        expect(evidence.wasRounded, isFalse);
        expect(evidence.wholeValue, baht(100000));

        final ops = [
          op('open-joint', on(1, 1), [
            valid(openingMovement(joint, evidence.ownedAmount)),
          ], type: EntryType.opening),
          op('withdraw', on(2, 1), [move(joint, -5000, MovementRole.expense)]),
        ];
        expect(
          known(ownedBalanceAt(joint, ops, CalendarDate(2026, 2, 1))).amount,
          baht(45000),
        );
      },
    );

    test('derived owned value rounds once with disclosure', () {
      final evidence = valid(
        deriveOwnedAmount(
          wholeValue: Money(thb, minorUnits: 100),
          share: valid(parseOwnershipPercent('33.333')),
        ),
      );
      expect(evidence.ownedAmount, Money(thb, minorUnits: 33));
      expect(evidence.wasRounded, isTrue);
    });

    test('invalid shares and negative values are rejected', () {
      for (final text in ['0', '100.01', '-5', 'abc', '']) {
        expect(errors(parseOwnershipPercent(text)), [
          FieldErrorCode.invalidShare,
        ], reason: text);
      }
      expect(valid(parseOwnershipPercent('100')), Ratio.ints(1, 1));
      expect(
        errors(
          deriveOwnedAmount(wholeValue: baht(-1), share: Ratio.ints(1, 2)),
        ),
        [FieldErrorCode.mustBeNonNegative],
      );
      expect(errors(openingMovement(account('bank'), baht(-1))), [
        FieldErrorCode.mustBeNonNegative,
      ]);
      expect(
        errors(openingMovement(account('bank'), Money(usd, minorUnits: 1))),
        [FieldErrorCode.currencyMismatch],
      );
    });

    test('ownership change is an explicit dated adjustment, not a rescale', () {
      final joint = account('joint');
      final ops = [opening(joint, 50000)];
      final current = known(
        ownedBalanceAt(joint, ops, CalendarDate(2026, 3, 1)),
      );
      final adjustment = valid(
        ownershipAdjustment(
          account: joint,
          current: current,
          confirmedOwnedAmount: baht(60000),
        ),
      );
      expect(adjustment.amount, baht(10000));
      expect(adjustment.role, MovementRole.adjustment);

      final history = [
        ...ops,
        op('own-change', on(3, 1), [
          adjustment,
        ], type: EntryType.ownershipAdjustment),
      ];
      expect(
        known(ownedBalanceAt(joint, history, CalendarDate(2026, 2, 28))).amount,
        baht(50000),
      );
      expect(
        known(ownedBalanceAt(joint, history, CalendarDate(2026, 3, 1))).amount,
        baht(60000),
      );
      expect(
        errors(
          ownershipAdjustment(
            account: joint,
            current: current,
            confirmedOwnedAmount: baht(50000),
          ),
        ),
        [FieldErrorCode.noChange],
      );
    });

    test('a missing opening value is unknown, never zero', () {
      final bank = account('bank');
      final balance = ownedBalanceAt(bank, const [], CalendarDate(2026, 3, 1));
      expect(balance, isA<UnknownBalance>());
      expect(
        (balance as UnknownBalance).reason,
        UnknownBalanceReason.noOpeningValue,
      );

      final zero = ownedBalanceAt(bank, [
        opening(bank, 0),
      ], CalendarDate(2026, 3, 1));
      expect(known(zero).amount, baht(0));
    });

    test('voided revisions and later-dated movements do not count', () {
      final bank = account('bank');
      final ops = [
        opening(bank, 1000),
        op(
          'void',
          on(1, 5),
          [move(bank, -200, MovementRole.expense)],
          revision: 2,
          state: RecordState.voided,
        ),
        op('later', on(5, 1), [move(bank, -100, MovementRole.expense)]),
      ];
      expect(
        known(ownedBalanceAt(bank, ops, CalendarDate(2026, 4, 30))).amount,
        baht(1000),
      );
    });

    test('balance overflow is explicit', () {
      final bank = account('bank');
      final ops = [
        op('open-bank', on(1, 1), [
          Movement(
            accountId: bank.id,
            amount: Money(thb, minorUnits: 9223372036854775807),
            role: MovementRole.opening,
          ),
        ], type: EntryType.opening),
        op('more', on(1, 2), [
          move(bank, 1, MovementRole.income),
        ], type: EntryType.income),
      ];
      expect(
        (ownedBalanceAt(
          bank,
          ops,
          CalendarDate(2026, 1, 2),
        ) as UnknownBalance).reason,
        UnknownBalanceReason.overflow,
      );
    });
  });

  group('dated selections', () {
    final bank = account('bank');
    final base = [opening(bank, 100000)];
    AccountBalance balanceAt(List<OperationRevision> ops, int m, int d) =>
        ownedBalanceAt(bank, ops, CalendarDate(2026, m, d));

    SelectionRevision confirm(
      SelectionMode mode, {
      String id = 'sel-1',
      Money? amount,
      EffectiveDate? date,
      String? prior,
      List<OperationRevision>? ops,
    }) {
      final effective = date ?? on(2, 1);
      return valid(
        confirmSelection(
          id: id,
          account: bank,
          effectiveDate: effective,
          mode: mode,
          specifiedAmount: amount,
          priorRevisionId: prior,
          balance: ownedBalanceAt(bank, ops ?? base, effective.date),
          recordedAtUtc: DateTime.utc(2026, 10, 1),
        ),
      );
    }

    test(
      'full, specified, excluded and undecided modes evaluate distinctly',
      () {
        SelectionValue evaluate(SelectionRevision s) => evaluateSelection(
          history: [s],
          balance: balanceAt(base, 3, 1),
          asOf: CalendarDate(2026, 3, 1),
        );

        expect(
          (evaluate(confirm(SelectionMode.full)) as SelectedAmount).amount,
          baht(100000),
        );
        final specified = evaluate(
          confirm(SelectionMode.specified, amount: baht(30000)),
        );
        expect((specified as SelectedAmount).amount, baht(30000));
        expect(specified.mode, SelectionMode.specified);
        final excluded =
            evaluate(confirm(SelectionMode.excluded)) as ExcludedByUser;
        expect(excluded.amount, baht(0));
        expect(
          evaluate(confirm(SelectionMode.undecided)),
          isA<UndecidedSelection>(),
        );
      },
    );

    test('specified above owned or below zero is rejected', () {
      Validated<SelectionRevision> attempt(Money? amount, SelectionMode mode) =>
          confirmSelection(
            id: 'sel-x',
            account: bank,
            effectiveDate: on(2, 1),
            mode: mode,
            specifiedAmount: amount,
            balance: balanceAt(base, 2, 1),
            recordedAtUtc: DateTime.utc(2026, 10, 1),
          );
      expect(errors(attempt(baht(100001), SelectionMode.specified)), [
        FieldErrorCode.exceedsOwnedBalance,
      ]);
      expect(errors(attempt(baht(-1), SelectionMode.specified)), [
        FieldErrorCode.mustBeNonNegative,
      ]);
      expect(errors(attempt(null, SelectionMode.specified)), [
        FieldErrorCode.required,
      ]);
      expect(
        errors(attempt(Money(usd, minorUnits: 1), SelectionMode.specified)),
        [FieldErrorCode.currencyMismatch],
      );
      expect(errors(attempt(baht(10), SelectionMode.full)), [
        FieldErrorCode.notAllowedForMode,
      ]);
      expect(
        valid(attempt(baht(100000), SelectionMode.specified)).specifiedAmount,
        baht(100000),
      );
      expect(
        valid(attempt(baht(0), SelectionMode.specified)).specifiedAmount,
        baht(0),
      );
    });

    test('specified amount needs a known owned balance', () {
      final unknownBank = account('unknown');
      expect(
        errors(
          confirmSelection(
            id: 'sel-u',
            account: unknownBank,
            effectiveDate: on(2, 1),
            mode: SelectionMode.specified,
            specifiedAmount: baht(1),
            balance: ownedBalanceAt(
              unknownBank,
              const [],
              CalendarDate(2026, 2, 1),
            ),
            recordedAtUtc: DateTime.utc(2026, 10, 1),
          ),
        ),
        [FieldErrorCode.unknownBalance],
      );
    });

    test('missing values remain unknown, not zero', () {
      expect(
        evaluateSelection(
          history: const [],
          balance: balanceAt(base, 3, 1),
          asOf: CalendarDate(2026, 3, 1),
        ),
        isA<NoSelection>(),
      );
      final unknownBank = account('unknown');
      final full = valid(
        confirmSelection(
          id: 'sel-u',
          account: unknownBank,
          effectiveDate: on(2, 1),
          mode: SelectionMode.full,
          balance: ownedBalanceAt(
            unknownBank,
            const [],
            CalendarDate(2026, 2, 1),
          ),
          recordedAtUtc: DateTime.utc(2026, 10, 1),
        ),
      );
      expect(
        evaluateSelection(
          history: [full],
          balance: ownedBalanceAt(
            unknownBank,
            const [],
            CalendarDate(2026, 3, 1),
          ),
          asOf: CalendarDate(2026, 3, 1),
        ),
        isA<SelectionBalanceUnknown>(),
      );
      // Before the first dated choice there is no selection history.
      expect(
        evaluateSelection(
          history: [confirm(SelectionMode.full)],
          balance: balanceAt(base, 1, 15),
          asOf: CalendarDate(2026, 1, 15),
        ),
        isA<NoSelection>(),
      );
    });

    test(
      'specified 30,000 on 100,000 stays stale after +1,000 then -1,000',
      () {
        final selection = confirm(SelectionMode.specified, amount: baht(30000));
        final changed = [
          ...base,
          op('in', on(2, 10), [
            move(bank, 1000, MovementRole.income),
          ], type: EntryType.income),
          op('out', on(2, 11), [move(bank, -1000, MovementRole.expense)]),
        ];
        final balance = balanceAt(changed, 3, 1);
        expect(known(balance).amount, baht(100000));
        final value = evaluateSelection(
          history: [selection],
          balance: balance,
          asOf: CalendarDate(2026, 3, 1),
        );
        expect(value, isA<StaleSpecified>());
        expect((value as StaleSpecified).lastConfirmed, baht(30000));

        // Historical inspection before the change still shows the confirmed amount.
        expect(
          evaluateSelection(
            history: [selection],
            balance: balanceAt(changed, 2, 5),
            asOf: CalendarDate(2026, 2, 5),
          ),
          isA<SelectedAmount>(),
        );

        final reconfirmed = confirm(
          SelectionMode.specified,
          id: 'sel-2',
          amount: baht(30000),
          date: on(3, 1),
          prior: 'sel-1',
          ops: changed,
        );
        expect(
          evaluateSelection(
            history: [selection, reconfirmed],
            balance: balance,
            asOf: CalendarDate(2026, 3, 1),
          ),
          isA<SelectedAmount>(),
        );
      },
    );

    test('a backdated correction stales only the affected confirmation', () {
      final other = account('other');
      final ops = [
        ...base,
        opening(other, 5000),
        op('fee', on(1, 20), [move(bank, -100, MovementRole.expense)]),
      ];
      final selBank = confirm(
        SelectionMode.specified,
        amount: baht(20000),
        ops: ops,
      );
      final selOther = valid(
        confirmSelection(
          id: 'sel-other',
          account: other,
          effectiveDate: on(2, 1),
          mode: SelectionMode.specified,
          specifiedAmount: baht(1000),
          balance: ownedBalanceAt(other, ops, CalendarDate(2026, 2, 1)),
          recordedAtUtc: DateTime.utc(2026, 10, 1),
        ),
      );
      final corrected = [
        ...ops.where((o) => o.operationId.value != 'fee'),
        op('fee', on(1, 20), [
          move(bank, -150, MovementRole.expense),
        ], revision: 2),
      ];
      final asOf = CalendarDate(2026, 2, 1);
      expect(
        evaluateSelection(
          history: [selBank],
          balance: ownedBalanceAt(bank, corrected, asOf),
          asOf: asOf,
        ),
        isA<StaleSpecified>(),
      );
      expect(
        evaluateSelection(
          history: [selOther],
          balance: ownedBalanceAt(other, corrected, asOf),
          asOf: asOf,
        ),
        isA<SelectedAmount>(),
      );
    });

    test('earlier choices remain and the dated choice applies', () {
      final first = confirm(SelectionMode.full, id: 'sel-1', date: on(2, 1));
      final second = confirm(
        SelectionMode.excluded,
        id: 'sel-2',
        date: on(4, 1),
        prior: 'sel-1',
      );
      final history = [first, second];
      expect(
        evaluateSelection(
          history: history,
          balance: balanceAt(base, 3, 1),
          asOf: CalendarDate(2026, 3, 1),
        ),
        isA<SelectedAmount>(),
      );
      expect(
        evaluateSelection(
          history: history,
          balance: balanceAt(base, 4, 1),
          asOf: CalendarDate(2026, 4, 1),
        ),
        isA<ExcludedByUser>(),
      );
    });

    test(
      'conflicting same-date choices require review; a revision chain does not',
      () {
        final a = confirm(SelectionMode.full, id: 'sel-a', date: on(2, 1));
        final b = confirm(SelectionMode.excluded, id: 'sel-b', date: on(2, 1));
        final conflict = evaluateSelection(
          history: [a, b],
          balance: balanceAt(base, 2, 1),
          asOf: CalendarDate(2026, 2, 1),
        );
        expect((conflict as ConflictingSelections).revisionIds, [
          'sel-a',
          'sel-b',
        ]);

        final c = confirm(
          SelectionMode.excluded,
          id: 'sel-c',
          date: on(2, 1),
          prior: 'sel-a',
        );
        expect(
          evaluateSelection(
            history: [c, a],
            balance: balanceAt(base, 2, 1),
            asOf: CalendarDate(2026, 2, 1),
          ),
          isA<ExcludedByUser>(),
        );
      },
    );

    test('fingerprints cover account, currency, balance and revisions', () {
      final balance = known(balanceAt(base, 2, 1));
      final fp = BalanceFingerprint.of(bank.id, balance);
      expect(fp, BalanceFingerprint.of(bank.id, balance));
      expect(fp.contributors, ['open-bank@1']);
      expect(
        fp == BalanceFingerprint.of(const AccountId('other'), balance),
        isFalse,
      );
    });
  });
}
