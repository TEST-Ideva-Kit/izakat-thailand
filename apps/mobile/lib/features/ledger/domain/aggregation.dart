/// Dated portfolio counting representations, overview totals and cash flow.
///
/// A portfolio total account and its holding accounts are user-declared
/// alternative views of the same money. Exactly one representation counts on
/// a date, for both recorded wealth and selected totals. Grouping is never
/// inferred from a ticker. A switch needs a dated reconciliation showing
/// equal value, or an explained adjustment; entries are never copied.
library;

import '../../../core/money/money.dart';
import '../../../core/time/effective_date.dart';
import 'accounts.dart';
import 'ledger_models.dart';
import 'selections.dart';

enum Representation { total, holdings }

/// Required label code for selected amounts: the user's choice, not a ruling.
enum SelectionLabel { userSelected }

final class AggregationGroup {
  AggregationGroup({
    required this.id,
    required this.totalAccountId,
    required List<AccountId> holdingAccountIds,
  }) : holdingAccountIds = List.unmodifiable(holdingAccountIds);

  final String id;
  final AccountId totalAccountId;
  final List<AccountId> holdingAccountIds;

  Iterable<AccountId> get members => [totalAccountId, ...holdingAccountIds];

  List<AccountId> accountsFor(Representation representation) =>
      switch (representation) {
        Representation.total => [totalAccountId],
        Representation.holdings => holdingAccountIds,
      };
}

/// Validates an explicit, user-declared group. A member cannot belong to
/// another group.
Validated<AggregationGroup> defineAggregationGroup({
  required String id,
  required AccountId totalAccountId,
  required List<AccountId> holdingAccountIds,
  required List<AggregationGroup> existingGroups,
}) {
  const invalid = Invalid<AggregationGroup>([
    FieldError('holdingAccountIds', FieldErrorCode.invalidGroup),
  ]);
  if (!isValidStableId(id)) {
    return const Invalid([FieldError('id', FieldErrorCode.invalidStableId)]);
  }
  final members = [totalAccountId, ...holdingAccountIds];
  if (holdingAccountIds.isEmpty || members.toSet().length != members.length) {
    return invalid;
  }
  final taken = {for (final g in existingGroups) ...g.members};
  if (members.any(taken.contains)) return invalid;
  return Valid(
    AggregationGroup(
      id: id,
      totalAccountId: totalAccountId,
      holdingAccountIds: holdingAccountIds,
    ),
  );
}

/// A user's explanation for a value difference found at a switch.
final class ExplainedAdjustment {
  const ExplainedAdjustment({
    required this.accountId,
    required this.amount,
    required this.reason,
  });

  final AccountId accountId;
  final Money amount;
  final String reason;

  @override
  bool operator ==(Object other) =>
      other is ExplainedAdjustment &&
      other.accountId == accountId &&
      other.amount == amount &&
      other.reason == reason;

  @override
  int get hashCode => Object.hash(accountId, amount, reason);
}

/// Evidence that both representations held [reconciledValue] at the close
/// of the day before the switch date, after any explained adjustment.
final class SwitchReconciliation {
  const SwitchReconciliation({required this.reconciledValue, this.adjustment});

  final Money reconciledValue;
  final ExplainedAdjustment? adjustment;
}

/// A dated choice of counting representation; it governs dates on or after
/// [effectiveDate].
final class AggregationRevision {
  const AggregationRevision({
    required this.id,
    required this.groupId,
    required this.effectiveDate,
    required this.representation,
    this.reason,
    this.reconciliation,
    this.adjustmentOperationId,
    this.supersedesRevisionId,
  });

  final String id;
  final String groupId;
  final CalendarDate effectiveDate;
  final Representation representation;
  final String? reason;

  /// Required when this revision changes the representation.
  final SwitchReconciliation? reconciliation;

  /// The operation posting the explained adjustment on the switch date,
  /// when the adjustment names an account of the newly active
  /// representation (so it counts at the reconciled value). It belongs to
  /// the switch: it cannot be corrected or voided on its own.
  final OperationId? adjustmentOperationId;

  /// The earlier choice this one corrects (same group, date and
  /// representation). A superseded choice is kept for audit and no longer
  /// governs any date.
  final String? supersedesRevisionId;
}

/// The choices that govern dates: [history] without superseded ones.
List<AggregationRevision> effectiveAggregationRevisions(
  Iterable<AggregationRevision> history,
) {
  final superseded = {for (final r in history) ?r.supersedesRevisionId};
  return [
    for (final r in history)
      if (!superseded.contains(r.id)) r,
  ];
}

/// Whether [operationId] is the adjustment posted by a representation
/// switch (see [AggregationRevision.adjustmentOperationId]).
bool isSwitchAdjustment(
  OperationId operationId,
  Iterable<AggregationRevision> revisions,
) => revisions.any((r) => r.adjustmentOperationId == operationId);

sealed class SwitchEvaluation {
  const SwitchEvaluation();
}

final class SwitchReconciled extends SwitchEvaluation {
  const SwitchReconciled(this.reconciliation);

  final SwitchReconciliation reconciliation;
}

/// Values differ; the switch is blocked until an adjustment explains it.
final class SwitchNeedsExplanation extends SwitchEvaluation {
  const SwitchNeedsExplanation({
    required this.totalValue,
    required this.holdingsValue,
    required this.difference,
  });

  final Money totalValue;
  final Money holdingsValue;

  /// Total minus holdings.
  final Money difference;
}

/// Comparison impossible: unknown balance, unlike currencies or overflow.
final class SwitchBlocked extends SwitchEvaluation {
  const SwitchBlocked(this.issues);

  final List<ReviewIssue> issues;
}

/// Compares both representations using owned [balances] at the switch date.
/// An [adjustment] must name a group account, carry a reason and make the
/// two values equal.
SwitchEvaluation evaluateSwitch({
  required AggregationGroup group,
  required Map<AccountId, AccountBalance> balances,
  ExplainedAdjustment? adjustment,
}) {
  final known = <AccountId, Money>{};
  final unknown = <String>[];
  for (final id in group.members) {
    final balance = balances[id];
    if (balance is KnownBalance) {
      known[id] = balance.amount;
    } else {
      unknown.add(id.value);
    }
  }
  if (unknown.isNotEmpty) {
    return SwitchBlocked([
      ReviewIssue(ReviewIssueCode.unknownBalance, unknown),
    ]);
  }
  final currency = known[group.totalAccountId]!.currency;
  if (known.values.any((m) => m.currency != currency) ||
      (adjustment != null && adjustment.amount.currency != currency)) {
    return SwitchBlocked([
      ReviewIssue(ReviewIssueCode.representationCurrencyMismatch, [group.id]),
    ]);
  }
  final total = known[group.totalAccountId]!;
  final holdings = Money.sum(
    currency,
    group.holdingAccountIds.map((id) => known[id]!),
  );
  if (holdings is! MoneyOk<Money>) {
    return SwitchBlocked([
      ReviewIssue(ReviewIssueCode.amountOverflow, [group.id]),
    ]);
  }
  final holdingsValue = holdings.value;
  var adjustedTotal = total;
  var adjustedHoldings = holdingsValue;
  final usable =
      adjustment != null &&
      adjustment.reason.trim().isNotEmpty &&
      !adjustment.amount.isZero &&
      group.members.contains(adjustment.accountId);
  if (usable) {
    final target = adjustment.accountId == group.totalAccountId
        ? total.plus(adjustment.amount)
        : holdingsValue.plus(adjustment.amount);
    if (target is! MoneyOk<Money>) {
      return SwitchBlocked([
        ReviewIssue(ReviewIssueCode.amountOverflow, [group.id]),
      ]);
    }
    if (adjustment.accountId == group.totalAccountId) {
      adjustedTotal = target.value;
    } else {
      adjustedHoldings = target.value;
    }
  }
  if (adjustedTotal == adjustedHoldings) {
    return SwitchReconciled(
      SwitchReconciliation(
        reconciledValue: adjustedTotal,
        adjustment: usable ? adjustment : null,
      ),
    );
  }
  final difference = total.minus(holdingsValue);
  if (difference is! MoneyOk<Money>) {
    return SwitchBlocked([
      ReviewIssue(ReviewIssueCode.amountOverflow, [group.id]),
    ]);
  }
  return SwitchNeedsExplanation(
    totalValue: total,
    holdingsValue: holdingsValue,
    difference: difference.value,
  );
}

/// Whether a movement dated [effectiveDate] may target an account.
sealed class PostingTarget {
  const PostingTarget();
}

final class PostingAllowed extends PostingTarget {
  const PostingAllowed();
}

/// The user must switch/reconcile or use the active representation.
final class PostingBlocked extends PostingTarget {
  const PostingBlocked(this.issue);

  final ReviewIssue issue;
}

/// Only the representation active on the movement's effective date accepts
/// it, so corrections in earlier periods stay possible. Before any choice
/// exists, entry access is preserved (aggregates stay incomplete instead).
PostingTarget checkPostingTarget({
  required AccountId accountId,
  required CalendarDate effectiveDate,
  required List<AggregationGroup> groups,
  required List<AggregationRevision> aggregationRevisions,
}) {
  final membership = _Membership(groups, aggregationRevisions);
  return switch (membership.decide(accountId, effectiveDate)) {
    _Counted() || _NotChosen() => const PostingAllowed(),
    _Conflicted(:final issue) => PostingBlocked(issue),
    _Alternative(:final group, :final active) => PostingBlocked(
      ReviewIssue(ReviewIssueCode.inactiveRepresentation, [
        group.id,
        active.name,
      ]),
    ),
  };
}

sealed class _Decision {
  const _Decision();
}

final class _Counted extends _Decision {
  const _Counted();
}

final class _Alternative extends _Decision {
  const _Alternative(this.group, this.active);

  final AggregationGroup group;
  final Representation active;
}

final class _NotChosen extends _Decision {
  const _NotChosen(this.group);

  final AggregationGroup group;
}

final class _Conflicted extends _Decision {
  const _Conflicted(this.issue);

  final ReviewIssue issue;
}

/// The representation revision governing [date] for [groupId], or null
/// before any choice.
AggregationRevision? activeAggregationRevision(
  String groupId,
  List<AggregationRevision> revisions,
  CalendarDate date,
) => _activeRevision(groupId, revisions, date);

/// The representation revision governing [date] for [groupId].
AggregationRevision? _activeRevision(
  String groupId,
  List<AggregationRevision> revisions,
  CalendarDate date,
) {
  AggregationRevision? active;
  for (final revision in revisions) {
    if (revision.groupId != groupId || revision.effectiveDate.isAfter(date)) {
      continue;
    }
    if (active == null ||
        revision.effectiveDate.isAfter(active.effectiveDate)) {
      active = revision;
    }
  }
  return active;
}

/// Group membership plus representation history. A member in several groups,
/// or two representation revisions of one group on the same date, makes the
/// group conflicted rather than resolved by input order.
final class _Membership {
  _Membership(this.groups, this.revisions) {
    for (final group in groups) {
      for (final id in group.members) {
        _groupsOf.putIfAbsent(id, () => []).add(group);
      }
    }
    for (final entry in _groupsOf.entries) {
      if (entry.value.length < 2) continue;
      final issue = ReviewIssue(ReviewIssueCode.conflictingMembership, [
        entry.key.value,
        ...entry.value.map((g) => g.id),
      ]);
      issues.add(issue);
      for (final group in entry.value) {
        _conflicted[group.id] = issue;
      }
    }
    for (final group in groups) {
      if (_conflicted.containsKey(group.id)) continue;
      final dates = <CalendarDate>{};
      final duplicated = revisions
          .where((r) => r.groupId == group.id)
          .any((r) => !dates.add(r.effectiveDate));
      if (!duplicated) continue;
      final issue = ReviewIssue(ReviewIssueCode.conflictingRepresentation, [
        group.id,
      ]);
      issues.add(issue);
      _conflicted[group.id] = issue;
    }
  }

  final List<AggregationGroup> groups;
  final List<AggregationRevision> revisions;
  final Map<AccountId, List<AggregationGroup>> _groupsOf = {};
  final Map<String, ReviewIssue> _conflicted = {};
  final List<ReviewIssue> issues = [];

  bool isConflicted(AggregationGroup group) =>
      _conflicted.containsKey(group.id);

  _Decision decide(AccountId accountId, CalendarDate date) {
    final owners = _groupsOf[accountId];
    if (owners == null) return const _Counted();
    final group = owners.first;
    final conflict = _conflicted[group.id];
    if (conflict != null) return _Conflicted(conflict);
    final active = _activeRevision(group.id, revisions, date);
    if (active == null) return _NotChosen(group);
    if (group.accountsFor(active.representation).contains(accountId)) {
      return const _Counted();
    }
    return _Alternative(group, active.representation);
  }
}

/// The calendar day before [date], or null before year 1.
CalendarDate? previousDay(CalendarDate date) {
  final before = DateTime.utc(
    date.year,
    date.month,
    date.day,
  ).subtract(const Duration(days: 1));
  return CalendarDate.tryCreate(before.year, before.month, before.day);
}

/// Rechecks the active revision of a group when it is a switch: both
/// representations at the close of the day before the switch, plus the
/// recorded explained adjustment (posted on the switch day into the newly
/// active representation), must still equal the recorded value. Other posts
/// dated on the switch day therefore cannot unreconcile it.
bool _switchStillReconciled(
  AggregationGroup group,
  AggregationRevision active,
  List<AggregationRevision> revisions,
  Map<AccountId, Account> accounts,
  AccountBalance Function(Account account, CalendarDate date) balanceAt,
) {
  final previous = revisions
      .where(
        (r) =>
            r.groupId == group.id &&
            r.effectiveDate.isBefore(active.effectiveDate),
      )
      .fold<AggregationRevision?>(
        null,
        (latest, r) =>
            latest == null || r.effectiveDate.isAfter(latest.effectiveDate)
            ? r
            : latest,
      );
  if (previous == null || previous.representation == active.representation) {
    return true;
  }
  final recorded = active.reconciliation;
  final dayBefore = previousDay(active.effectiveDate);
  if (recorded == null || dayBefore == null) return false;
  final balances = <AccountId, AccountBalance>{
    for (final id in group.members)
      id: accounts[id] == null
          ? const UnknownBalance(UnknownBalanceReason.noOpeningValue)
          : balanceAt(accounts[id]!, dayBefore),
  };
  final evaluation = evaluateSwitch(
    group: group,
    balances: balances,
    adjustment: recorded.adjustment,
  );
  return evaluation is SwitchReconciled &&
      evaluation.reconciliation.reconciledValue == recorded.reconciledValue;
}

/// Overview totals as of a date. Unlike currencies are kept separate.
final class AggregateView {
  AggregateView({
    required Map<String, Money> recordedWealth,
    required Map<String, Money> selectedKnownSubtotal,
    required List<AccountId> countedAccounts,
    required List<AccountId> alternativeAccounts,
    required List<AccountId> excludedAccounts,
    required List<ReviewIssue> wealthIssues,
    required List<ReviewIssue> selectionIssues,
  }) : recordedWealth = Map.unmodifiable(recordedWealth),
       selectedKnownSubtotal = Map.unmodifiable(selectedKnownSubtotal),
       countedAccounts = List.unmodifiable(countedAccounts),
       alternativeAccounts = List.unmodifiable(alternativeAccounts),
       excludedAccounts = List.unmodifiable(excludedAccounts),
       wealthIssues = List.unmodifiable(wealthIssues),
       selectionIssues = List.unmodifiable(selectionIssues);

  /// Known recorded wealth per currency code.
  final Map<String, Money> recordedWealth;

  /// Known selected amounts per currency code; incomplete unless
  /// [selectionComplete].
  final Map<String, Money> selectedKnownSubtotal;
  final List<AccountId> countedAccounts;

  /// Inactive alternative representations: visible, contributing nothing.
  final List<AccountId> alternativeAccounts;

  /// Explicitly excluded by the user (an explicit zero).
  final List<AccountId> excludedAccounts;
  final List<ReviewIssue> wealthIssues;
  final List<ReviewIssue> selectionIssues;

  SelectionLabel get selectionLabel => SelectionLabel.userSelected;

  bool get wealthComplete => wealthIssues.isEmpty;
  bool get selectionComplete => wealthComplete && selectionIssues.isEmpty;
}

ReviewIssue? _selectionIssue(AccountId id, SelectionValue value) {
  ReviewIssue issue(ReviewIssueCode code) => ReviewIssue(code, [id.value]);
  return switch (value) {
    SelectedAmount() || ExcludedByUser() => null,
    UndecidedSelection() => issue(ReviewIssueCode.undecidedSelection),
    StaleSpecified() => issue(ReviewIssueCode.staleSelection),
    SelectionBalanceUnknown() => issue(ReviewIssueCode.unknownBalance),
    NoSelection() => issue(ReviewIssueCode.missingSelection),
    ConflictingSelections() => issue(ReviewIssueCode.conflictingSelection),
  };
}

void _addTo(Map<String, BigInt> totals, Money amount) {
  final code = amount.currency.code;
  totals[code] = (totals[code] ?? BigInt.zero) + amount.wideMinorUnits;
}

Map<String, Money> _checkedTotals(
  Map<String, BigInt> totals,
  Map<String, Money> samples,
  List<ReviewIssue> issues,
) {
  final result = <String, Money>{};
  for (final code in totals.keys.toList()..sort()) {
    switch (Money.fromMinor(samples[code]!.currency, totals[code]!)) {
      case MoneyOk(:final value):
        result[code] = value;
      case MoneyFailure():
        issues.add(ReviewIssue(ReviewIssueCode.amountOverflow, [code]));
    }
  }
  return result;
}

/// Computes recorded wealth and the selected known subtotal as of [asOf],
/// counting each group's active representation once. Archived accounts
/// still count. [revisions] are the current revisions; [balanceOf] supplies
/// observation-anchored balances (see `LedgerReplay.balanceOf`) and defaults
/// to opening-plus-movements.
AggregateView aggregate({
  required List<Account> accounts,
  required List<OperationRevision> revisions,
  required Map<AccountId, List<SelectionRevision>> selections,
  required List<AggregationGroup> groups,
  required List<AggregationRevision> aggregationRevisions,
  required CalendarDate asOf,
  AccountBalance Function(Account account, CalendarDate date)? balanceOf,
}) {
  final balanceAt =
      balanceOf ??
      (Account account, CalendarDate date) =>
          ownedBalanceAt(account, revisions, date);
  final byId = {for (final a in accounts) a.id: a};
  final membership = _Membership(groups, aggregationRevisions);
  final wealthIssues = <ReviewIssue>[...membership.issues];
  final selectionIssues = <ReviewIssue>[...membership.issues];

  for (final group in groups) {
    if (membership.isConflicted(group)) continue;
    final active = _activeRevision(group.id, aggregationRevisions, asOf);
    final ReviewIssue? issue;
    if (active == null) {
      issue = ReviewIssue(ReviewIssueCode.representationNotChosen, [group.id]);
    } else if (!_switchStillReconciled(
      group,
      active,
      aggregationRevisions,
      byId,
      balanceAt,
    )) {
      issue = ReviewIssue(ReviewIssueCode.representationSwitchUnreconciled, [
        group.id,
        active.id,
      ]);
    } else {
      issue = null;
    }
    if (issue != null) {
      wealthIssues.add(issue);
      selectionIssues.add(issue);
    }
  }

  // An untracked owned endpoint means whole wealth is not fully recorded.
  for (final revision in revisions) {
    final transfer = revision.transfer;
    if (revision.isActive &&
        transfer != null &&
        !transfer.isComplete &&
        !revision.effectiveDate.date.isAfter(asOf)) {
      wealthIssues.add(
        ReviewIssue(ReviewIssueCode.incompleteTransfer, [
          revision.operationId.value,
        ]),
      );
    }
  }

  final wealth = <String, BigInt>{};
  final selected = <String, BigInt>{};
  final samples = <String, Money>{};
  final counted = <AccountId>[];
  final alternatives = <AccountId>[];
  final excluded = <AccountId>[];

  for (final account in accounts) {
    final decision = membership.decide(account.id, asOf);
    if (decision is _Alternative) alternatives.add(account.id);
    if (decision is! _Counted) continue;
    counted.add(account.id);
    final balance = balanceAt(account, asOf);
    switch (balance) {
      case KnownBalance(:final amount):
        _addTo(wealth, amount);
        samples[amount.currency.code] = amount;
      case UnknownBalance(:final reason):
        wealthIssues.add(
          ReviewIssue(
            switch (reason) {
              UnknownBalanceReason.unresolvedCoverage =>
                ReviewIssueCode.unresolvedCoverage,
              UnknownBalanceReason.conflictingOpening =>
                ReviewIssueCode.conflictingOpening,
              _ => ReviewIssueCode.unknownBalance,
            },
            [account.id.value],
          ),
        );
    }
    final value = evaluateSelection(
      history: selections[account.id] ?? const [],
      balance: balance,
      asOf: asOf,
    );
    if (value is SelectedAmount) {
      _addTo(selected, value.amount);
      samples[value.amount.currency.code] = value.amount;
    } else if (value is ExcludedByUser) {
      excluded.add(account.id);
    }
    final issue = _selectionIssue(account.id, value);
    if (issue != null) selectionIssues.add(issue);
  }

  int byValue(AccountId a, AccountId b) => a.value.compareTo(b.value);
  return AggregateView(
    recordedWealth: _checkedTotals(wealth, samples, wealthIssues),
    selectedKnownSubtotal: _checkedTotals(selected, samples, selectionIssues),
    countedAccounts: counted..sort(byValue),
    alternativeAccounts: alternatives..sort(byValue),
    excludedAccounts: excluded..sort(byValue),
    wealthIssues: wealthIssues,
    selectionIssues: selectionIssues,
  );
}

/// Period cash flow per currency, with refunds and reversals shown
/// separately and labelled net totals.
final class CashFlowSummary {
  CashFlowSummary({
    required Map<String, Money> income,
    required Map<String, Money> expense,
    required Map<String, Money> refunds,
    required List<ReviewIssue> issues,
    Map<String, Money> incomeReversals = const {},
    Map<String, Money> expenseReversals = const {},
    Map<String, Money> netIncome = const {},
    Map<String, Money> netExpense = const {},
  }) : income = Map.unmodifiable(income),
       expense = Map.unmodifiable(expense),
       refunds = Map.unmodifiable(refunds),
       incomeReversals = Map.unmodifiable(incomeReversals),
       expenseReversals = Map.unmodifiable(expenseReversals),
       netIncome = Map.unmodifiable(netIncome),
       netExpense = Map.unmodifiable(netExpense),
       issues = List.unmodifiable(issues);

  final Map<String, Money> income;

  /// Expenses, including fees recorded with transfers.
  final Map<String, Money> expense;

  /// Refunds offsetting expenses, linked or explicitly classified.
  final Map<String, Money> refunds;

  /// Actual reversals of income entries.
  final Map<String, Money> incomeReversals;

  /// Actual reversals of expense entries.
  final Map<String, Money> expenseReversals;

  /// Income minus income reversals.
  final Map<String, Money> netIncome;

  /// Expense minus refunds and expense reversals; each refund offsets once.
  final Map<String, Money> netExpense;
  final List<ReviewIssue> issues;

  bool get complete => issues.isEmpty;
}

enum _Flow {
  income,
  expense,
  refund,
  incomeReversal,
  expenseReversal,
  pending,
  excluded,
}

/// What an offsetting entry offsets: its active linked original's type, or
/// the user's explicit classification of an unlinked refund.
EntryType? _offsetType(
  OperationRevision revision,
  Map<OperationId, OperationRevision> byId,
) {
  final linked = revision.linkedOperationId;
  if (linked == null) return revision.offsetsEntryType;
  final original = byId[linked];
  if (original == null || !original.isActive) return null;
  return original.type;
}

_Flow _flowOf(
  MovementRole role,
  OperationRevision revision,
  Map<OperationId, OperationRevision> byId,
) => switch (role) {
  MovementRole.income => _Flow.income,
  MovementRole.expense || MovementRole.fee => _Flow.expense,
  MovementRole.refund =>
    _offsetType(revision, byId) == EntryType.expense
        ? _Flow.refund
        : _Flow.pending,
  MovementRole.reversal => switch (_offsetType(revision, byId)) {
    EntryType.income => _Flow.incomeReversal,
    EntryType.expense => _Flow.expenseReversal,
    _ => _Flow.pending,
  },
  MovementRole.principal ||
  MovementRole.adjustment ||
  MovementRole.opening => _Flow.excluded,
};

/// Sums cash-flow movements dated within [from]..[to] (inclusive) in the
/// representation active on each movement's own date. [revisions] are the
/// current revisions. Opening values, transfer principal and
/// valuation/reconciliation adjustments are excluded. Refunds and reversals
/// are classified by their linked original (or an explicit classification);
/// anything else is reported as pending rather than guessed as income.
CashFlowSummary cashFlow({
  required List<OperationRevision> revisions,
  required List<AggregationGroup> groups,
  required List<AggregationRevision> aggregationRevisions,
  required CalendarDate from,
  required CalendarDate to,
}) {
  final membership = _Membership(groups, aggregationRevisions);
  final issues = <ReviewIssue>[...membership.issues];
  final buckets = {for (final flow in _Flow.values) flow: <String, BigInt>{}};
  final samples = <String, Money>{};
  final byId = {for (final r in revisions) r.operationId: r};

  void addIssue(ReviewIssue issue) {
    if (!issues.contains(issue)) issues.add(issue);
  }

  final ordered = [...revisions]..sort(compareOperationsForDisplay);
  for (final revision in ordered) {
    final date = revision.effectiveDate.date;
    if (!revision.isActive || date.isBefore(from) || date.isAfter(to)) {
      continue;
    }
    for (final movement in revision.movements) {
      final flow = _flowOf(movement.role, revision, byId);
      if (flow == _Flow.excluded) continue;
      switch (membership.decide(movement.accountId, date)) {
        case _Alternative():
          continue;
        case _Conflicted(:final issue):
          addIssue(issue);
          continue;
        case _NotChosen(:final group):
          addIssue(
            ReviewIssue(ReviewIssueCode.representationNotChosen, [group.id]),
          );
          continue;
        case _Counted():
          break;
      }
      if (flow == _Flow.pending) {
        addIssue(
          ReviewIssue(ReviewIssueCode.cashFlowClassificationPending, [
            revision.operationId.value,
          ]),
        );
        continue;
      }
      final bucket = buckets[flow]!;
      final code = movement.amount.currency.code;
      bucket[code] =
          (bucket[code] ?? BigInt.zero) + movement.amount.wideMinorUnits.abs();
      samples[code] = movement.amount;
    }
  }

  Map<String, BigInt> net(_Flow gross, List<_Flow> offsets) {
    final result = <String, BigInt>{};
    for (final flow in [gross, ...offsets]) {
      final sign = flow == gross ? BigInt.one : -BigInt.one;
      buckets[flow]!.forEach((code, value) {
        result[code] = (result[code] ?? BigInt.zero) + sign * value;
      });
    }
    return result;
  }

  Map<String, Money> checked(Map<String, BigInt> totals) =>
      _checkedTotals(totals, samples, issues);

  return CashFlowSummary(
    income: checked(buckets[_Flow.income]!),
    expense: checked(buckets[_Flow.expense]!),
    refunds: checked(buckets[_Flow.refund]!),
    incomeReversals: checked(buckets[_Flow.incomeReversal]!),
    expenseReversals: checked(buckets[_Flow.expenseReversal]!),
    netIncome: checked(net(_Flow.income, [_Flow.incomeReversal])),
    netExpense: checked(
      net(_Flow.expense, [_Flow.refund, _Flow.expenseReversal]),
    ),
    issues: issues,
  );
}
