// T038 deterministic performance fixture: 50 accounts and 10,000 logical
// operations with transfers and fees, dated cross-currency transfers (FX
// implied by both amounts), valuation observations, corrections and voids.
// Synthetic data only; pure Dart (no Flutter or test imports).
//
// The history is valid by construction (large openings, observations only on
// account-days without other movements, every movement after its opening),
// so replay reports no review issue and admission behaves as for a real
// ledger.
import 'package:mobile/core/money/currency_registry.dart';
import 'package:mobile/core/money/money.dart';
import 'package:mobile/core/money/rate_evidence.dart';
import 'package:mobile/core/time/effective_date.dart';
import 'package:mobile/features/ledger/domain/accounts.dart';
import 'package:mobile/features/ledger/domain/ledger_models.dart';

/// Fixed seed committed with the tests.
const int performanceSeedValue = 20261011;

final class PerformanceSeed {
  PerformanceSeed({
    required this.accounts,
    required this.revisions,
    required this.lastDate,
  });

  final List<Account> accounts;

  /// Every revision, in commit order (corrections after their originals).
  final List<OperationRevision> revisions;
  final CalendarDate lastDate;

  int get logicalOperations =>
      {for (final r in revisions) r.operationId}.length;
  int get revisionCount => revisions.length;
  int get movementCount =>
      revisions.fold(0, (total, r) => total + r.movements.length);
  int count(bool Function(OperationRevision r) test) =>
      revisions.where(test).length;
}

final class _Xorshift {
  _Xorshift(int seed) : _state = seed & 0xFFFFFFFF;

  int _state;

  int next(int max) {
    var x = _state;
    x ^= (x << 13) & 0xFFFFFFFF;
    x ^= x >> 17;
    x ^= (x << 5) & 0xFFFFFFFF;
    _state = x & 0xFFFFFFFF;
    return _state % max;
  }

  bool chance(int percent) => next(100) < percent;
}

final Currency _thb = CurrencyRegistry.bundled.lookup('THB')!;
final Currency _usd = CurrencyRegistry.bundled.lookup('USD')!;
final DateTime _recordedAt = DateTime.utc(2026, 4, 1, 9);

EffectiveDate _date(CalendarDate d) => EffectiveDate.dateOnly(
  date: d,
  timeZoneId: 'Asia/Bangkok',
  source: DateEvidenceSource.userEntered,
);

CalendarDate _addDays(CalendarDate start, int days) {
  final t = DateTime.utc(start.year, start.month, start.day + days);
  return CalendarDate(t.year, t.month, t.day);
}

/// Builds the fixture. Same arguments, same history, always.
PerformanceSeed buildPerformanceSeed({
  int seed = performanceSeedValue,
  int accountCount = 50,
  int operations = 10000,
}) {
  final random = _Xorshift(seed);
  final types = [
    AccountType.cash,
    AccountType.bank,
    AccountType.eWallet,
    AccountType.investment,
  ];
  final accounts = [
    for (var i = 0; i < accountCount; i++)
      Account(
        id: AccountId('acct${i.toString().padLeft(3, '0')}'),
        name: 'Synthetic account $i',
        type: i % 5 == 4 ? AccountType.investment : types[i % 4],
        currency: i >= accountCount - 10 ? _usd : _thb,
      ),
  ];
  final thbAccounts = accounts.where((a) => a.currency == _thb).toList();
  final usdAccounts = accounts.where((a) => a.currency == _usd).toList();
  final investments = accounts
      .where((a) => a.type == AccountType.investment)
      .toList();

  final start = CalendarDate(2024, 1, 1);
  const days = 820;
  final revisions = <OperationRevision>[];
  final moved = <String>{}; // account|date with a movement
  final observed = <String>{}; // account|date with an observation
  final expenses = <OperationRevision>[]; // correctable originals
  String key(AccountId a, CalendarDate d) => '${a.value}|${d.toIso()}';

  Money money(Currency c, int minor) => Money(c, minorUnits: minor);

  for (final a in accounts) {
    revisions.add(
      OperationRevision(
        operationId: OperationId('open_${a.id.value}'),
        revision: 1,
        commandId: CommandId('open_${a.id.value}'),
        type: EntryType.opening,
        state: RecordState.confirmed,
        effectiveDate: _date(start),
        movements: [
          Movement(
            accountId: a.id,
            amount: money(
              a.currency,
              a.currency == _thb ? 1000000000 : 100000000,
            ),
            role: MovementRole.opening,
          ),
        ],
        source: EntrySource.manual,
        recordedAtUtc: _recordedAt,
        openingCoverage: ObservationCoverage(),
      ),
    );
    moved.add(key(a.id, start));
  }

  var logical = accounts.length;
  var n = 0;
  while (logical < operations) {
    n++;
    final day = _addDays(
      start,
      1 + (logical - accounts.length) * days ~/ (operations - accounts.length),
    );
    final id = OperationId('op${n.toString().padLeft(6, '0')}');
    final roll = random.next(100);

    bool free(Account a) => !observed.contains(key(a.id, day));

    if (roll < 8 && expenses.isNotEmpty) {
      // Correction of an earlier expense (a new revision, not a new
      // operation), or occasionally a void.
      final original = expenses.removeAt(random.next(expenses.length));
      final account = original.movements.single.accountId;
      if (observed.contains(key(account, original.effectiveDate.date))) {
        continue;
      }
      final voiding = random.chance(15);
      revisions.add(
        original.successor(
          commandId: CommandId('fix_${original.operationId.value}'),
          recordedAtUtc: _recordedAt,
          reason: voiding ? 'Synthetic void' : 'Synthetic correction',
          state: voiding ? RecordState.voided : null,
          movements: voiding
              ? null
              : [
                  Movement(
                    accountId: account,
                    amount: money(
                      original.movements.single.amount.currency,
                      -(100 + random.next(400000)),
                    ),
                    role: MovementRole.expense,
                  ),
                ],
        ),
      );
      continue;
    }

    if (roll < 63) {
      final a = thbAccounts[random.next(thbAccounts.length)];
      if (!free(a)) continue;
      final income = random.chance(20);
      final r = OperationRevision(
        operationId: id,
        revision: 1,
        commandId: CommandId(id.value),
        type: income ? EntryType.income : EntryType.expense,
        state: RecordState.confirmed,
        effectiveDate: _date(day),
        movements: [
          Movement(
            accountId: a.id,
            amount: money(
              _thb,
              income
                  ? 100000 + random.next(5000000)
                  : -(100 + random.next(500000)),
            ),
            role: income ? MovementRole.income : MovementRole.expense,
          ),
        ],
        source: EntrySource.manual,
        recordedAtUtc: _recordedAt,
        categoryId: 'cat${random.next(12)}',
      );
      revisions.add(r);
      if (!income) expenses.add(r);
      moved.add(key(a.id, day));
    } else if (roll < 85) {
      final source = thbAccounts[random.next(thbAccounts.length)];
      final target = thbAccounts[random.next(thbAccounts.length)];
      if (source == target || !free(source) || !free(target)) continue;
      final amount = money(_thb, 10000 + random.next(2000000));
      final fee = random.chance(30)
          ? money(_thb, 1000 + random.next(5000))
          : null;
      revisions.add(
        OperationRevision(
          operationId: id,
          revision: 1,
          commandId: CommandId(id.value),
          type: EntryType.transfer,
          state: RecordState.confirmed,
          effectiveDate: _date(day),
          movements: [
            Movement(
              accountId: source.id,
              amount: money(_thb, -amount.minorUnits),
              role: MovementRole.principal,
            ),
            Movement(
              accountId: target.id,
              amount: amount,
              role: MovementRole.principal,
            ),
            if (fee != null)
              Movement(
                accountId: source.id,
                amount: money(_thb, -fee.minorUnits),
                role: MovementRole.fee,
              ),
          ],
          source: EntrySource.manual,
          recordedAtUtc: _recordedAt,
          transfer: TransferDetails(
            source: TrackedEndpoint(source.id),
            destination: TrackedEndpoint(target.id),
            sourceAmount: amount,
            destinationAmount: amount,
            fee: fee,
            feeAccountId: fee == null ? null : source.id,
          ),
        ),
      );
      moved
        ..add(key(source.id, day))
        ..add(key(target.id, day));
    } else if (roll < 92) {
      final source = thbAccounts[random.next(thbAccounts.length)];
      final target = usdAccounts[random.next(usdAccounts.length)];
      if (!free(source) || !free(target)) continue;
      final dollars = money(_usd, 10000 + random.next(500000));
      // 34.00-36.99 THB per USD, exact.
      final rateHundredths = 3400 + random.next(300);
      final baht = money(_thb, dollars.minorUnits * rateHundredths ~/ 100);
      final implied = FxRate.implied(baseAmount: dollars, quoteAmount: baht);
      revisions.add(
        OperationRevision(
          operationId: id,
          revision: 1,
          commandId: CommandId(id.value),
          type: EntryType.transfer,
          state: RecordState.confirmed,
          effectiveDate: _date(day),
          movements: [
            Movement(
              accountId: source.id,
              amount: money(_thb, -baht.minorUnits),
              role: MovementRole.principal,
            ),
            Movement(
              accountId: target.id,
              amount: dollars,
              role: MovementRole.principal,
            ),
          ],
          source: EntrySource.manual,
          recordedAtUtc: _recordedAt,
          transfer: TransferDetails(
            source: TrackedEndpoint(source.id),
            destination: TrackedEndpoint(target.id),
            sourceAmount: baht,
            destinationAmount: dollars,
            impliedRate: (implied as MoneyOk<FxRate>).value,
          ),
        ),
      );
      moved
        ..add(key(source.id, day))
        ..add(key(target.id, day));
    } else {
      final a = investments[random.next(investments.length)];
      if (moved.contains(key(a.id, day)) || observed.contains(key(a.id, day))) {
        continue;
      }
      revisions.add(
        OperationRevision(
          operationId: id,
          revision: 1,
          commandId: CommandId(id.value),
          type: EntryType.valuation,
          state: RecordState.confirmed,
          effectiveDate: _date(day),
          movements: const [],
          source: EntrySource.manual,
          recordedAtUtc: _recordedAt,
          observation: ObservationDetails(
            accountId: a.id,
            target: money(
              a.currency,
              (a.currency == _thb ? 1000000000 : 100000000) +
                  random.next(50000000),
            ),
            kind: ObservationKind.valuation,
            coverage: ObservationCoverage(),
          ),
        ),
      );
      observed.add(key(a.id, day));
    }
    logical++;
  }
  return PerformanceSeed(
    accounts: accounts,
    revisions: revisions,
    lastDate: _addDays(start, days + 1),
  );
}
