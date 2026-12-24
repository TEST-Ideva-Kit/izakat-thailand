/// Monthly spending budgets by category or tag.
///
/// Read-only over spending records: nothing here changes balances or Zakat.
/// Pure Dart: no Flutter, database or network dependency.
library;

import '../../../core/money/money.dart';
import '../../../core/time/effective_date.dart';
import '../../ledger/domain/ledger_models.dart';

/// What a budget counts: one category or one tag.
sealed class BudgetScope {
  const BudgetScope(this.id);

  final String id;

  bool covers(BudgetEntry entry);
}

final class CategoryScope extends BudgetScope {
  const CategoryScope(super.id);

  @override
  bool covers(BudgetEntry entry) => entry.categoryId == id;
}

final class TagScope extends BudgetScope {
  const TagScope(super.id);

  @override
  bool covers(BudgetEntry entry) => entry.tagIds.contains(id);
}

/// A calendar month, taken from each record's own effective date.
final class BudgetMonth {
  BudgetMonth.of(CalendarDate date) : year = date.year, month = date.month;

  final int year;
  final int month;

  bool contains(CalendarDate date) => date.year == year && date.month == month;

  @override
  bool operator ==(Object other) =>
      other is BudgetMonth && other.year == year && other.month == month;

  @override
  int get hashCode => Object.hash(year, month);
}

/// A limit that applies to every calendar month, with two alert thresholds:
/// a configurable warning share and 100%.
final class Budget {
  const Budget._(this.id, this.scope, this.limit, this.warnShare);

  /// Returns null for an empty ID, a limit that is not positive, or a warning
  /// share outside the open range 0 to 1. The default warning share is 80%.
  static Budget? tryCreate({
    required String id,
    required BudgetScope scope,
    required Money limit,
    Ratio? warnShare,
  }) {
    final share = warnShare ?? Ratio.ints(4, 5);
    if (id.isEmpty ||
        scope.id.isEmpty ||
        !limit.isPositive ||
        !share.isPositive ||
        share.compareTo(Ratio.ints(1, 1)) >= 0) {
      return null;
    }
    return Budget._(id, scope, limit, share);
  }

  final String id;
  final BudgetScope scope;
  final Money limit;
  final Ratio warnShare;

  /// Ascending shares of [limit] that raise an alert.
  List<Ratio> get thresholds =>
      List.unmodifiable([warnShare, Ratio.ints(1, 1)]);
}

/// One dated effect on spending. A positive [amount] is spending; a negative
/// one is a refund or reversal of spending.
final class BudgetEntry {
  BudgetEntry({
    required this.amount,
    required this.date,
    this.categoryId,
    Set<String> tagIds = const {},
  }) : tagIds = Set.unmodifiable(tagIds);

  final Money amount;
  final CalendarDate date;
  final String? categoryId;
  final Set<String> tagIds;
}

/// Reads spending from the current revisions of ledger [history].
///
/// Counts expenses, refunds of expenses and reversals of expenses, each in
/// the month of its own effective date. A linked refund or reversal without
/// its own category or tags uses those of its original. Income, transfers
/// (including their fees), valuations and voided records are not counted.
MoneyResult<List<BudgetEntry>> budgetEntriesFromLedger(
  Iterable<OperationRevision> history, {
  Map<OperationId, Set<String>> tags = const {},
}) {
  final current = currentRevisions(history);
  final byId = {for (final r in current) r.operationId: r};
  final entries = <BudgetEntry>[];
  for (final revision in current) {
    if (!revision.isActive) continue;
    final linked = revision.linkedOperationId;
    final original = linked == null ? null : byId[linked];
    final counts = switch (revision.type) {
      EntryType.expense => true,
      EntryType.refund =>
        original?.type == EntryType.expense ||
            revision.offsetsEntryType == EntryType.expense,
      EntryType.reversal => original?.type == EntryType.expense,
      _ => false,
    };
    if (!counts) continue;
    for (final movement in revision.movements) {
      // Ledger movements are signed by account effect: spending is negative.
      switch (movement.amount.negated()) {
        case MoneyFailure(:final code):
          return MoneyFailure(code);
        case MoneyOk(:final value):
          entries.add(
            BudgetEntry(
              amount: value,
              date: revision.effectiveDate.date,
              categoryId: revision.categoryId ?? original?.categoryId,
              tagIds: tags[revision.operationId] ?? tags[linked] ?? const {},
            ),
          );
      }
    }
  }
  return MoneyOk(List.unmodifiable(entries));
}

/// Spending against one budget in one month.
final class BudgetProgress {
  const BudgetProgress._({
    required this.budget,
    required this.month,
    required this.spent,
    required this.remaining,
    required this.otherCurrencyCount,
  });

  final Budget budget;
  final BudgetMonth month;

  /// Net spending in the budget currency. Negative when refunds exceed it.
  final Money spent;

  /// Limit minus spent; negative when over budget.
  final Money remaining;

  /// Matching entries in other currencies. They are never converted.
  final int otherCurrencyCount;

  /// False when [spent] is only the budget-currency part of the spending.
  bool get isComplete => otherCurrencyCount == 0;

  /// Exact spent share of the limit.
  Ratio get share =>
      Ratio.exact(spent.wideMinorUnits, budget.limit.wideMinorUnits);

  bool get isOverLimit => spent.compareTo(budget.limit) > 0;

  /// Thresholds that spending is at or above.
  List<Ratio> get reachedThresholds => List.unmodifiable(
    budget.thresholds.where((t) => share.compareTo(t) >= 0),
  );
}

/// Totals the entries [budget] covers in [month].
MoneyResult<BudgetProgress> computeBudgetProgress(
  Budget budget,
  BudgetMonth month,
  Iterable<BudgetEntry> entries,
) {
  final currency = budget.limit.currency;
  final matching = entries
      .where((e) => month.contains(e.date) && budget.scope.covers(e))
      .map((e) => e.amount)
      .toList();
  final counted = matching.where((a) => a.currency == currency);
  final total = Money.sum(currency, counted);
  if (total case MoneyFailure(:final code)) return MoneyFailure(code);
  final spent = (total as MoneyOk<Money>).value;
  final left = budget.limit.minus(spent);
  if (left case MoneyFailure(:final code)) return MoneyFailure(code);
  return MoneyOk(
    BudgetProgress._(
      budget: budget,
      month: month,
      spent: spent,
      remaining: (left as MoneyOk<Money>).value,
      otherCurrencyCount: matching.length - counted.length,
    ),
  );
}

/// Thresholds reached in [after] but not in [before]. A null [before] means
/// nothing had been reached. Spending that falls below a threshold and rises
/// again crosses it again.
List<Ratio> crossedThresholds(BudgetProgress? before, BudgetProgress after) {
  if (before != null &&
      (before.budget.id != after.budget.id || before.month != after.month)) {
    throw ArgumentError.value(before, 'before', 'different budget or month');
  }
  final already = before?.reachedThresholds ?? const <Ratio>[];
  return List.unmodifiable(
    after.reachedThresholds.where((t) => !already.contains(t)),
  );
}
