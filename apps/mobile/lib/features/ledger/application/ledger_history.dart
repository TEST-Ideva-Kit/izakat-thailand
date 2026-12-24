/// The read-only ledger history read model (004 T003).
///
/// One immutable export of the confirmed ledger up to an as-of date, read
/// at one ledger revision: accounts, active operation revisions with their
/// revision counts and command kinds, replay-derived observation
/// adjustments, dated selection revisions with fingerprints, dated
/// aggregation representations, active FX evidence and the open review
/// items. It never writes. Drafts are never part of it, and nothing dated
/// after the as-of date is included. Balances are replayed from the
/// included history only, so an unknown balance stays unknown. Pure Dart:
/// no Flutter, database or network.
library;

import '../../../core/money/currency_registry.dart';
import '../../../core/money/money.dart';
import '../../../core/money/rate_evidence.dart';
import '../../../core/time/effective_date.dart';
import '../domain/accounts.dart';
import '../domain/aggregation.dart';
import '../domain/ledger_command.dart';
import '../domain/ledger_models.dart';
import '../domain/replay.dart';
import '../domain/selections.dart';

/// Exact period cash-flow totals in one currency.
final class PeriodTotals {
  const PeriodTotals({required this.income, required this.expense});

  /// Income less income reversals.
  final Money income;

  /// Expenses and fees less refunds and expense reversals.
  final Money expense;
}

/// Income and expense totals of active current revisions dated from [from]
/// to [to], both inclusive. Transfer principal (complete or incomplete),
/// openings, valuation, reconciliation and ownership adjustments are left
/// out; fee movements count as expenses. Operations in
/// [zakatPaymentOperations] (expenses linked to recorded zakat payments) are
/// excluded from both totals. Fails on a currency mismatch or overflow.
MoneyResult<PeriodTotals> periodTotals({
  required Iterable<OperationRevision> revisions,
  required Currency currency,
  required CalendarDate from,
  required CalendarDate to,
  Set<OperationId> zakatPaymentOperations = const {},
}) {
  if (from.isAfter(to)) {
    throw ArgumentError.value(to, 'to', 'before from');
  }
  final tips = currentRevisions(revisions);
  final byId = {for (final r in tips) r.operationId: r};
  var income = BigInt.zero;
  var expense = BigInt.zero;
  for (final r in tips) {
    final date = r.effectiveDate.date;
    if (!r.isActive ||
        date.isBefore(from) ||
        date.isAfter(to) ||
        zakatPaymentOperations.contains(r.operationId)) {
      continue;
    }
    for (final m in r.movements) {
      final counted =
          m.role == MovementRole.fee ||
          r.type == EntryType.income ||
          r.type == EntryType.expense ||
          r.type == EntryType.refund ||
          r.type == EntryType.reversal;
      if (!counted) continue;
      if (m.amount.currency != currency) {
        return const MoneyFailure(MoneyErrorCode.currencyMismatch);
      }
      final abs = m.amount.wideMinorUnits.abs();
      if (m.role == MovementRole.fee) {
        expense += abs;
        continue;
      }
      switch (r.type) {
        case EntryType.income:
          income += abs;
        case EntryType.expense:
          expense += abs;
        case EntryType.refund:
          expense -= abs;
        case EntryType.reversal:
          final linked = r.linkedOperationId;
          final originalType = linked == null ? null : byId[linked]?.type;
          final ofExpense = originalType == null
              ? m.amount.isPositive
              : originalType == EntryType.expense;
          if (ofExpense) {
            expense -= abs;
          } else {
            income -= abs;
          }
        default:
          break;
      }
    }
  }
  final inc = Money.fromMinor(currency, income);
  final exp = Money.fromMinor(currency, expense);
  return switch ((inc, exp)) {
    (MoneyOk(value: final i), MoneyOk(value: final e)) => MoneyOk(
      PeriodTotals(income: i, expense: e),
    ),
    (MoneyFailure(:final code), _) => MoneyFailure(code),
    (_, MoneyFailure(:final code)) => MoneyFailure(code),
  };
}

/// One operation's active revision with its history facts.
final class HistoryOperation {
  const HistoryOperation({
    required this.active,
    required this.revisionCount,
    this.originKind,
    this.activeKind,
    this.adjustment,
    this.isSwitchAdjustment = false,
  });

  /// The current, confirmed revision.
  final OperationRevision active;

  /// Number of stored revisions of the operation (corrections and voids
  /// included). More than one means the operation was corrected.
  final int revisionCount;

  /// The kind of the command that created the operation, or null when the
  /// receipt names a kind this build does not know.
  final OperationKind? originKind;

  /// The kind of the command that wrote [active] (for example
  /// `reviseOperation` or `resolveTransfer`).
  final OperationKind? activeKind;

  /// For an observation or a sale: the adjustment derived from the covered
  /// history, so a target replaces the balance instead of adding to it.
  final DerivedAdjustment? adjustment;

  /// True for the adjustment posted by a representation switch.
  final bool isSwitchAdjustment;

  OperationId get id => active.operationId;

  EffectiveDate get effectiveDate => active.effectiveDate;

  bool get isCorrected => revisionCount > 1;
}

/// Everything the read model is built from, kept so that an earlier as-of
/// date can be derived without another read.
final class _HistorySource {
  const _HistorySource({
    required this.revision,
    required this.context,
    required this.selections,
    required this.suppliedRates,
    required this.rateReplacements,
    required this.rateRetirements,
    required this.commandKinds,
  });

  final LedgerRevision revision;
  final LedgerContext context;
  final Map<AccountId, List<SelectionRevision>> selections;
  final List<RateEvidence> suppliedRates;
  final Map<String, String> rateReplacements;
  final Map<String, String> rateRetirements;
  final Map<CommandId, OperationKind> commandKinds;
}

/// The confirmed ledger history up to [asOf], at [revision].
final class LedgerHistorySnapshot {
  LedgerHistorySnapshot._(
    this._source,
    this._replay, {
    required this.asOf,
    required List<Account> accounts,
    required List<HistoryOperation> operations,
    required Map<AccountId, List<SelectionRevision>> selections,
    required List<AggregationGroup> groups,
    required List<AggregationRevision> representations,
    required List<RateEvidence> fxEvidence,
    required List<ReviewIssue> reviewItems,
  }) : accounts = List.unmodifiable(accounts),
       operations = List.unmodifiable(operations),
       selections = Map.unmodifiable({
         for (final e in selections.entries)
           e.key: List<SelectionRevision>.unmodifiable(e.value),
       }),
       groups = List.unmodifiable(groups),
       representations = List.unmodifiable(representations),
       fxEvidence = List.unmodifiable(fxEvidence),
       reviewItems = List.unmodifiable(reviewItems),
       _byId = {for (final o in operations) o.id: o};

  /// Builds the read model from one consistent ledger read. [context] is
  /// the whole confirmed ledger (every revision); [commandKinds] maps each
  /// receipt's command ID to its kind.
  factory LedgerHistorySnapshot.fromLedger({
    required LedgerRevision revision,
    required CalendarDate asOf,
    required LedgerContext context,
    required Map<AccountId, List<SelectionRevision>> selections,
    required List<RateEvidence> suppliedRates,
    Map<String, String> rateReplacements = const {},
    Map<String, String> rateRetirements = const {},
    Map<CommandId, OperationKind> commandKinds = const {},
  }) => _build(
    _HistorySource(
      revision: revision,
      context: context,
      selections: selections,
      suppliedRates: suppliedRates,
      rateReplacements: rateReplacements,
      rateRetirements: rateRetirements,
      commandKinds: commandKinds,
    ),
    asOf,
  );

  final _HistorySource _source;
  final LedgerReplay _replay;
  final Map<OperationId, HistoryOperation> _byId;

  /// The ledger revision every field was read at.
  LedgerRevision get revision => _source.revision;

  /// Nothing dated after this date is included.
  final CalendarDate asOf;

  /// Accounts (archived included) with an active operation, observation or
  /// selection dated on or before [asOf], ordered by ID.
  final List<Account> accounts;

  /// Active revisions dated on or before [asOf], by effective date then
  /// operation ID. Voided operations are left out.
  final List<HistoryOperation> operations;

  /// Selection revisions dated on or before [asOf], per account.
  final Map<AccountId, List<SelectionRevision>> selections;

  /// Every aggregation group.
  final List<AggregationGroup> groups;

  /// Effective (not superseded) representation choices dated on or before
  /// [asOf], by date then ID.
  final List<AggregationRevision> representations;

  /// User-supplied FX evidence still used for reporting (not replaced, not
  /// retired) dated on or before [asOf], ordered by ID.
  final List<RateEvidence> fxEvidence;

  /// Open review items of the included history as of [asOf]: replay issues
  /// (coverage, negative balances, chronology, basis) then the wealth and
  /// selection issues of the as-of aggregate.
  final List<ReviewIssue> reviewItems;

  HistoryOperation? operation(OperationId id) => _byId[id];

  /// The closing owned balance of [account] on [date] (not after [asOf]),
  /// replayed from the included history. Unknown stays unknown.
  AccountBalance balanceAt(AccountId account, CalendarDate date) {
    if (date.isAfter(asOf)) {
      throw ArgumentError.value(date, 'date', 'after the as-of date');
    }
    return _replay.balanceAt(account, date);
  }

  /// Accounts counted on [date] (not after [asOf]): every account outside
  /// an aggregation group, plus the members of each group's active
  /// representation. Members of a group without a choice, or of a
  /// conflicted group, are not counted (002 FR-006).
  Set<AccountId> countedOn(CalendarDate date) {
    if (date.isAfter(asOf)) {
      throw ArgumentError.value(date, 'date', 'after the as-of date');
    }
    return aggregate(
      accounts: accounts,
      revisions: const [],
      selections: const {},
      groups: groups,
      aggregationRevisions: representations,
      asOf: date,
      balanceOf: (_, _) =>
          const UnknownBalance(UnknownBalanceReason.noOpeningValue),
    ).countedAccounts.toSet();
  }

  /// The same read narrowed to an earlier [date], at the same revision.
  LedgerHistorySnapshot atDate(CalendarDate date) {
    if (date.isAfter(asOf)) {
      throw ArgumentError.value(date, 'date', 'after the as-of date');
    }
    return _build(_source, date);
  }

  static LedgerHistorySnapshot _build(_HistorySource s, CalendarDate asOf) {
    final context = s.context;
    final counts = <OperationId, int>{};
    final originCommand = <OperationId, CommandId>{};
    for (final r in context.revisions) {
      counts[r.operationId] = (counts[r.operationId] ?? 0) + 1;
      if (r.revision == 1) originCommand[r.operationId] = r.commandId;
    }
    final active = [
      for (final r in context.current)
        if (r.isActive && !r.effectiveDate.date.isAfter(asOf)) r,
    ]..sort(_byDateThenId);
    final replay = LedgerReplay.run(
      accounts: context.accounts.values,
      revisions: active,
    );

    final operations = [
      for (final r in active)
        HistoryOperation(
          active: r,
          revisionCount: counts[r.operationId] ?? 1,
          originKind: s.commandKinds[originCommand[r.operationId]],
          activeKind: s.commandKinds[r.commandId],
          adjustment: r.observation == null
              ? null
              : replay.adjustmentFor(r.operationId),
          isSwitchAdjustment: isSwitchAdjustment(
            r.operationId,
            context.aggregationRevisions,
          ),
        ),
    ];

    final selections = <AccountId, List<SelectionRevision>>{};
    for (final id
        in s.selections.keys.toList()
          ..sort((a, b) => a.value.compareTo(b.value))) {
      final dated = [
        for (final r in s.selections[id]!)
          if (!r.effectiveDate.date.isAfter(asOf)) r,
      ];
      if (dated.isNotEmpty) selections[id] = dated;
    }

    final touched = <AccountId>{
      for (final r in active) ...[
        for (final m in r.movements) m.accountId,
        ?r.observation?.accountId,
      ],
      ...selections.keys,
    };
    final accounts = [
      for (final a in context.accounts.values)
        if (touched.contains(a.id)) a,
    ]..sort((a, b) => a.id.value.compareTo(b.id.value));

    final representations =
        [
          for (final r in context.aggregationRevisions)
            if (!r.effectiveDate.isAfter(asOf)) r,
        ]..sort((a, b) {
          final byDate = a.effectiveDate.compareTo(b.effectiveDate);
          return byDate != 0 ? byDate : a.id.compareTo(b.id);
        });

    final fx = [
      for (final r in s.suppliedRates)
        if (!s.rateReplacements.containsKey(r.id) &&
            !s.rateRetirements.containsKey(r.id) &&
            !r.asOf.isAfter(asOf))
          r,
    ]..sort((a, b) => a.id.compareTo(b.id));

    final view = aggregate(
      accounts: accounts,
      revisions: active,
      selections: selections,
      groups: context.groups,
      aggregationRevisions: representations,
      asOf: asOf,
      balanceOf: replay.balanceOf,
    );
    final reviewItems = <ReviewIssue>[];
    for (final issue in [
      ...replay.issues,
      ...view.wealthIssues,
      ...view.selectionIssues,
    ]) {
      if (!reviewItems.contains(issue)) reviewItems.add(issue);
    }

    return LedgerHistorySnapshot._(
      s,
      replay,
      asOf: asOf,
      accounts: accounts,
      operations: operations,
      selections: selections,
      groups: context.groups,
      representations: representations,
      fxEvidence: fx,
      reviewItems: reviewItems,
    );
  }

  static int _byDateThenId(OperationRevision a, OperationRevision b) {
    final byDate = a.effectiveDate.date.compareTo(b.effectiveDate.date);
    return byDate != 0
        ? byDate
        : a.operationId.value.compareTo(b.operationId.value);
  }
}
