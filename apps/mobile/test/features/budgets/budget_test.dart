import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/money/currency_registry.dart';
import 'package:mobile/core/money/money.dart';
import 'package:mobile/core/time/effective_date.dart';
import 'package:mobile/features/budgets/domain/budget.dart';
import 'package:mobile/features/ledger/domain/ledger_models.dart';

final thb = CurrencyRegistry.bundled.lookup('THB')!;
final usd = CurrencyRegistry.bundled.lookup('USD')!;
final march = BudgetMonth.of(CalendarDate(2026, 3, 1));
final warn = Ratio.ints(4, 5);
final full = Ratio.ints(1, 1);

Money baht(int minor) => Money(thb, minorUnits: minor);

Budget budget({BudgetScope scope = const CategoryScope('food')}) =>
    Budget.tryCreate(id: 'b1', scope: scope, limit: baht(10000))!;

BudgetEntry entry(Money amount, {int month = 3, int day = 5}) => BudgetEntry(
  amount: amount,
  date: CalendarDate(2026, month, day),
  categoryId: 'food',
  tagIds: {'trip'},
);

BudgetProgress progress(List<BudgetEntry> entries, {Budget? of}) =>
    (computeBudgetProgress(
      of ?? budget(),
      march,
      entries,
    ) as MoneyOk<BudgetProgress>).value;

OperationRevision record(
  String id,
  EntryType type,
  int signed, {
  String? category,
  String? linked,
  EntryType? offsets,
  RecordState state = RecordState.confirmed,
}) => OperationRevision(
  operationId: OperationId(id),
  revision: 1,
  commandId: CommandId('c-$id'),
  type: type,
  state: state,
  effectiveDate: EffectiveDate.dateOnly(
    date: CalendarDate(2026, 3, 10),
    timeZoneId: 'Asia/Bangkok',
    source: DateEvidenceSource.userEntered,
  ),
  movements: [
    Movement(
      accountId: const AccountId('a1'),
      amount: baht(signed),
      role: MovementRole.expense,
    ),
  ],
  source: EntrySource.manual,
  recordedAtUtc: DateTime.utc(2026, 3, 10),
  categoryId: category,
  linkedOperationId: linked == null ? null : OperationId(linked),
  offsetsEntryType: offsets,
);

void main() {
  test('rejects invalid limits, shares and IDs', () {
    Budget? make({int limit = 100, Ratio? share, String id = 'b'}) =>
        Budget.tryCreate(
          id: id,
          scope: const TagScope('trip'),
          limit: baht(limit),
          warnShare: share,
        );
    expect(make(limit: 0), isNull);
    expect(make(limit: -1), isNull);
    expect(make(share: Ratio.ints(0, 1)), isNull);
    expect(make(share: full), isNull);
    expect(make(id: ''), isNull);
    expect(make()!.thresholds, [warn, full]);
    expect(make(share: Ratio.ints(1, 2))!.thresholds.first, Ratio.ints(1, 2));
  });

  test('thresholds are reached exactly, not by rounding', () {
    expect(progress([entry(baht(7999))]).reachedThresholds, isEmpty);
    expect(progress([entry(baht(8000))]).reachedThresholds, [warn]);
    expect(progress([entry(baht(9999))]).reachedThresholds, [warn]);
    final atLimit = progress([entry(baht(10000))]);
    expect(atLimit.reachedThresholds, [warn, full]);
    expect(atLimit.isOverLimit, isFalse);
    final over = progress([entry(baht(10001))]);
    expect(over.isOverLimit, isTrue);
    expect(over.remaining, baht(-1));
  });

  test('counts only the month and scope, including by tag', () {
    final entries = [
      entry(baht(100), day: 1),
      entry(baht(200), day: 31),
      entry(baht(400), month: 2, day: 28),
      entry(baht(800), month: 4, day: 1),
    ];
    expect(progress(entries).spent, baht(300));
    final tagged = budget(scope: const TagScope('trip'));
    expect(progress(entries, of: tagged).spent, baht(300));
    final other = budget(scope: const CategoryScope('fuel'));
    expect(progress(entries, of: other).spent, baht(0));
  });

  test('other currencies are flagged and never converted', () {
    final result = progress([
      entry(baht(100)),
      entry(Money(usd, minorUnits: 9999)),
    ]);
    expect(result.spent, baht(100));
    expect(result.isComplete, isFalse);
    expect(result.otherCurrencyCount, 1);
  });

  test('overflow is reported', () {
    final result = computeBudgetProgress(budget(), march, [
      entry(baht(9223372036854775807)),
      entry(baht(1)),
    ]);
    expect(result, isA<MoneyFailure<BudgetProgress>>());
  });

  test('reports each crossing once until spending drops back', () {
    final low = progress([entry(baht(100))]);
    final warned = progress([entry(baht(8500))]);
    final over = progress([entry(baht(12000))]);
    expect(crossedThresholds(null, low), isEmpty);
    expect(crossedThresholds(low, over), [warn, full]);
    expect(crossedThresholds(low, warned), [warn]);
    expect(crossedThresholds(warned, over), [full]);
    expect(crossedThresholds(over, over), isEmpty);
    expect(crossedThresholds(over, low), isEmpty);
  });

  test('ledger records net refunds and reversals of expenses only', () {
    final result = budgetEntriesFromLedger(
      [
        record('e1', EntryType.expense, -5000, category: 'food'),
        record('r1', EntryType.refund, 1000, linked: 'e1'),
        record('v1', EntryType.reversal, 500, linked: 'e1'),
        record('i1', EntryType.income, 7000, category: 'food'),
        record('v2', EntryType.reversal, -7000, linked: 'i1'),
        record(
          'r2',
          EntryType.refund,
          200,
          category: 'food',
          offsets: EntryType.expense,
        ),
        record('t1', EntryType.transfer, -900, category: 'food'),
        record(
          'x1',
          EntryType.expense,
          -300,
          category: 'food',
          state: RecordState.voided,
        ),
      ],
      tags: {
        const OperationId('e1'): {'trip'},
      },
    );
    final entries = (result as MoneyOk<List<BudgetEntry>>).value;
    expect(progress(entries).spent, baht(3300));
    final tagged = budget(scope: const TagScope('trip'));
    expect(progress(entries, of: tagged).spent, baht(3500));
  });
}
