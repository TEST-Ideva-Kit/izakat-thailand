/// Corrections, voids, audit history and correction previews.
///
/// A correction appends a new revision of the same logical operation with a
/// reason; a void appends a voided revision; an actual reversal is a new
/// dated operation (see entries and transfers). Originals are never
/// modified, so their details, reasons and effective dates stay auditable.
/// Corrections recompute dependent history: observation targets stay fixed
/// while their derived adjustments change, and only selections whose
/// balances change go stale. Pure Dart: no Flutter, database or network.
library;

import '../../../core/money/money.dart';
import '../../../core/time/effective_date.dart';
import 'accounts.dart';
import 'aggregation.dart';
import 'entries.dart';
import 'ledger_command.dart';
import 'ledger_models.dart';
import 'observations.dart';
import 'ownership.dart';
import 'replay.dart';
import 'sales.dart';
import 'selections.dart';
import 'transfers.dart';

/// Replaces the active details of an operation. [replacement] must be the
/// same kind of payload that created it.
final class ReviseOperationPayload extends CommandPayload {
  const ReviseOperationPayload({
    required this.operationId,
    required this.baseRevision,
    required this.reason,
    required this.replacement,
  });

  final OperationId operationId;

  /// The revision the user reviewed; a newer one is a conflict.
  final int baseRevision;
  final String reason;
  final CommandPayload replacement;

  @override
  OperationKind get kind => OperationKind.reviseOperation;

  @override
  List<Object?> get canonicalFields => [
    operationId.value,
    baseRevision,
    reason,
    replacement.kind,
    replacement,
  ];
}

/// Voids an operation with an auditable reason.
final class VoidOperationPayload extends CommandPayload {
  const VoidOperationPayload({
    required this.operationId,
    required this.baseRevision,
    required this.reason,
  });

  final OperationId operationId;
  final int baseRevision;
  final String reason;

  @override
  OperationKind get kind => OperationKind.voidOperation;

  @override
  List<Object?> get canonicalFields => [
    operationId.value,
    baseRevision,
    reason,
  ];
}

/// Every revision of [operationId] in [history], oldest first.
List<OperationRevision> auditTrail(
  OperationId operationId,
  Iterable<OperationRevision> history,
) =>
    history.where((r) => r.operationId == operationId).toList()
      ..sort((a, b) => a.revision.compareTo(b.revision));

enum _Family {
  entry,
  transfer,
  transferReversal,
  observation,
  sale,
  opening,
  ownership,
  other,
}

_Family _familyOf(OperationRevision revision) {
  if (revision.observation != null) {
    return revision.transfer?.sale != null ? _Family.sale : _Family.observation;
  }
  if (revision.transfer != null) {
    return revision.type == EntryType.reversal
        ? _Family.transferReversal
        : _Family.transfer;
  }
  return switch (revision.type) {
    EntryType.income ||
    EntryType.expense ||
    EntryType.refund ||
    EntryType.reversal => _Family.entry,
    EntryType.opening => _Family.opening,
    EntryType.ownershipAdjustment => _Family.ownership,
    _ => _Family.other,
  };
}

/// Validates a correction or void. Callers apply [admit] as for any plan.
CommandPlan planRevision(LedgerCommand command, LedgerContext context) {
  final payload = command.payload;
  final (OperationId id, int base, String reason) = switch (payload) {
    ReviseOperationPayload() => (
      payload.operationId,
      payload.baseRevision,
      payload.reason,
    ),
    VoidOperationPayload() => (
      payload.operationId,
      payload.baseRevision,
      payload.reason,
    ),
    _ => throw ArgumentError.value(payload.kind, 'command', 'not a revision'),
  };
  final tip = context.tipOf(id);
  if (tip == null) {
    return rejectFields([
      const FieldError('operationId', FieldErrorCode.invalidLink),
    ]);
  }
  if (tip.revision != base) {
    return const PlanRejected(Conflict(ConflictReason.staleRevision));
  }
  if (!tip.isActive) {
    return rejectFields([
      const FieldError('operationId', FieldErrorCode.alreadyVoided),
    ]);
  }
  // A switch's posted adjustment belongs to the switch; record a new
  // representation choice instead of editing it alone.
  if (isSwitchAdjustment(id, context.aggregationRevisions)) {
    return rejectFields([
      const FieldError('operationId', FieldErrorCode.notAllowedForMode),
    ]);
  }
  final trimmed = reason.trim();
  if (trimmed.isEmpty) {
    return rejectFields([const FieldError('reason', FieldErrorCode.required)]);
  }
  final dependents = [
    for (final r in context.current)
      if (r.isActive && r.linkedOperationId == id && r.operationId != id) r,
  ];

  if (payload is VoidOperationPayload) {
    if (dependents.isNotEmpty) return _dependentReview(dependents);
    return PlannedRevisions([
      tip.successor(
        commandId: command.id,
        recordedAtUtc: context.recordedAtUtc,
        reason: trimmed,
        state: RecordState.voided,
      ),
    ]);
  }

  final replacement = (payload as ReviseOperationPayload).replacement;
  final target = RevisionTarget(
    operationId: id,
    commandId: command.id,
    revision: tip.revision + 1,
    reason: trimmed,
  );
  final family = _familyOf(tip);
  final CommandPlan plan = switch ((family, replacement)) {
    (_Family.entry, final EntryPayload p) => buildEntryRevision(
      p,
      context,
      target,
    ),
    (_Family.transfer, final TransferPayload p) => buildTransferRevision(
      p,
      context,
      target,
    ),
    (_Family.transferReversal, final TransferReversalPayload p)
        when p.originalOperationId == tip.linkedOperationId =>
      buildTransferReversalRevision(p, context, target),
    (_Family.observation, final ObservationPayload p) =>
      buildObservationRevision(p, context, target),
    (_Family.opening, final OpeningPayload p) => buildOpeningRevision(
      p,
      context,
      target,
    ),
    (_Family.sale, final SalePayload p) => buildSaleRevision(
      p,
      context,
      target,
    ),
    (_Family.ownership, final OwnershipAdjustmentPayload p) =>
      buildOwnershipAdjustmentRevision(p, context, target),
    _ => rejectFields([
      const FieldError('replacement', FieldErrorCode.notAllowedForMode),
    ]),
  };
  if (plan is! PlannedRevisions || dependents.isEmpty) return plan;
  final after = context.withRevisions(plan.revisions);
  final broken = [
    for (final d in dependents)
      if (!_dependentStillFits(d, after)) d,
  ];
  return broken.isEmpty ? plan : _dependentReview(broken);
}

PlanRejected _dependentReview(List<OperationRevision> dependents) =>
    rejectForReview([
      ReviewIssue(
        ReviewIssueCode.dependentRecords,
        dependents.map((d) => d.operationId.value).toList()..sort(),
      ),
    ]);

/// Whether a linked refund/reversal still fits its corrected original: same
/// currency, the direction the original's type implies, the mirrored
/// endpoints of a transfer, a date not before the original, and a total
/// within the original amount.
bool _dependentStillFits(OperationRevision dependent, LedgerContext after) {
  final originalId = dependent.linkedOperationId!;
  final original = after.tipOf(originalId)!;
  if (dependent.effectiveDate.date.isBefore(original.effectiveDate.date)) {
    return false;
  }
  final reversal = dependent.transfer;
  if (reversal != null) {
    final corrected = original.transfer;
    if (corrected == null ||
        reversal.source != corrected.destination ||
        reversal.destination != corrected.source ||
        reversal.sourceAmount.currency !=
            corrected.destinationAmount.currency ||
        reversal.destinationAmount.currency !=
            corrected.sourceAmount.currency) {
      return false;
    }
    final remaining = remainingTransferPrincipal(originalId, after);
    return remaining != null && !remaining.isNegative;
  }
  final movement = offsettableMovement(original);
  if (movement == null) return false;
  final returnsMoney = switch (dependent.type) {
    EntryType.refund => original.type == EntryType.expense ? true : null,
    EntryType.reversal => original.type == EntryType.expense,
    _ => null,
  };
  if (returnsMoney == null) return false;
  for (final m in dependent.movements) {
    if (m.amount.currency != movement.amount.currency ||
        m.amount.isPositive != returnsMoney ||
        (dependent.type == EntryType.reversal &&
            m.accountId != movement.accountId)) {
      return false;
    }
  }
  final remaining = remainingReversible(originalId, after);
  return remaining != null && !remaining.isNegative;
}

/// How one account is affected by a proposed correction.
final class AccountEffect {
  const AccountEffect({
    required this.accountId,
    required this.affectedFrom,
    required this.before,
    required this.after,
    this.affectedUntil,
  });

  final AccountId accountId;

  /// First date whose balance may change.
  final CalendarDate affectedFrom;

  /// A later resolved observation re-anchors balances from this date;
  /// null when every later balance may change.
  final CalendarDate? affectedUntil;

  /// Balances as of the preview date.
  final AccountBalance before;
  final AccountBalance after;
}

/// A derived observation adjustment that the correction changes.
final class AdjustmentChange {
  const AdjustmentChange({
    required this.observationId,
    required this.accountId,
    required this.target,
    required this.beforeResolved,
    required this.afterResolved,
    this.before,
    this.after,
  });

  final OperationId observationId;
  final AccountId accountId;

  /// The confirmed target; unchanged by corrections of covered history.
  final Money target;
  final Money? before;
  final Money? after;
  final bool beforeResolved;
  final bool afterResolved;
}

/// What a correction would change. A preview is not a write; submission
/// must validate again against the then-current ledger revision.
final class CorrectionPreview {
  CorrectionPreview({
    required this.plan,
    required this.basedOn,
    required List<CalendarDate> affectedDates,
    required List<AccountEffect> affectedAccounts,
    required List<AdjustmentChange> adjustmentChanges,
    required List<String> invalidatedSelections,
    required List<ReviewIssue> newIssues,
    required List<ReviewIssue> resolvedIssues,
    List<AbsorbedMovement> newlyAbsorbed = const [],
    List<AbsorbedMovement> released = const [],
    List<SelectionChange> selectionChanges = const [],
    this.aggregateBefore,
    this.aggregateAfter,
  }) : newlyAbsorbed = List.unmodifiable(newlyAbsorbed),
       released = List.unmodifiable(released),
       selectionChanges = List.unmodifiable(selectionChanges),
       affectedDates = List.unmodifiable(affectedDates),
       affectedAccounts = List.unmodifiable(affectedAccounts),
       adjustmentChanges = List.unmodifiable(adjustmentChanges),
       invalidatedSelections = List.unmodifiable(invalidatedSelections),
       newIssues = List.unmodifiable(newIssues),
       resolvedIssues = List.unmodifiable(resolvedIssues);

  /// The admitted plan, or the rejection explaining why it cannot submit.
  final CommandPlan plan;

  /// The ledger revision the preview was computed for.
  final LedgerRevision basedOn;

  /// Original and corrected effective dates.
  final List<CalendarDate> affectedDates;
  final List<AccountEffect> affectedAccounts;
  final List<AdjustmentChange> adjustmentChanges;

  /// Specified selections that would become stale until reconfirmed.
  final List<String> invalidatedSelections;

  /// Review items the correction introduces or clears.
  final List<ReviewIssue> newIssues;
  final List<ReviewIssue> resolvedIssues;

  /// Movements an opening would newly include (no longer counted after it).
  final List<AbsorbedMovement> newlyAbsorbed;

  /// Movements no longer included in an opening (counted again).
  final List<AbsorbedMovement> released;

  /// Accounts whose selection value as of the preview date changes (for
  /// example a specified amount going stale, or a full selection following
  /// a new balance). An explanation only, never a religious conclusion.
  final List<SelectionChange> selectionChanges;

  /// Recorded wealth and the known selected subtotal as of the preview
  /// date, before and after; null when the plan was rejected.
  final AggregateView? aggregateBefore;
  final AggregateView? aggregateAfter;

  bool get canSubmit => plan is PlannedRevisions;
}

/// How one account's selection value changes in a preview.
final class SelectionChange {
  const SelectionChange({
    required this.accountId,
    required this.before,
    required this.after,
  });

  final AccountId accountId;
  final SelectionValue before;
  final SelectionValue after;
}

bool _sameSelectionValue(SelectionValue a, SelectionValue b) => switch ((
  a,
  b,
)) {
  (SelectedAmount a, SelectedAmount b) =>
    a.amount == b.amount && a.mode == b.mode,
  (ExcludedByUser a, ExcludedByUser b) => a.amount == b.amount,
  (StaleSpecified a, StaleSpecified b) => a.lastConfirmed == b.lastConfirmed,
  (SelectionBalanceUnknown a, SelectionBalanceUnknown b) => a.mode == b.mode,
  (ConflictingSelections a, ConflictingSelections b) =>
    a.revisionIds.join(',') == b.revisionIds.join(','),
  (UndecidedSelection(), UndecidedSelection()) ||
  (NoSelection(), NoSelection()) => true,
  _ => false,
};

/// Previews a correction or void as of [asOf] (default: today), without
/// writing anything.
CorrectionPreview previewCorrection({
  required LedgerCommand command,
  required LedgerContext context,
  Map<AccountId, List<SelectionRevision>> selections = const {},
  CalendarDate? asOf,
}) => previewPlannedChange(
  plan: admit(planRevision(command, context), context),
  basedOn: command.expectedRevision,
  context: context,
  selections: selections,
  asOf: asOf,
);

/// Describes what an already admitted [plan] would change as of [asOf]
/// (default: today), without writing anything. [afterLedger] is the ledger with
/// the plan applied (default: [context] plus the planned revisions); pass
/// it when the command also adds accounts, groups or representation
/// choices. [selectionsAfter] defaults to [selections].
CorrectionPreview previewPlannedChange({
  required CommandPlan plan,
  required LedgerRevision basedOn,
  required LedgerContext context,
  LedgerContext? afterLedger,
  Map<AccountId, List<SelectionRevision>> selections = const {},
  Map<AccountId, List<SelectionRevision>>? selectionsAfter,
  CalendarDate? asOf,
}) {
  final date = asOf ?? context.today;
  final selectionsNext = selectionsAfter ?? selections;
  if (plan is! PlannedRevisions) {
    return CorrectionPreview(
      plan: plan,
      basedOn: basedOn,
      affectedDates: const [],
      affectedAccounts: const [],
      adjustmentChanges: const [],
      invalidatedSelections: const [],
      newIssues: const [],
      resolvedIssues: const [],
    );
  }
  final afterContext = afterLedger ?? context.withRevisions(plan.revisions);
  final before = LedgerReplay.of(context);
  final after = LedgerReplay.of(afterContext);

  final dates = <CalendarDate>{};
  final from = <AccountId, CalendarDate>{};
  final latest = <AccountId, CalendarDate>{};
  void touch(AccountId id, CalendarDate d) {
    dates.add(d);
    if (from[id] == null || d.isBefore(from[id]!)) from[id] = d;
    if (latest[id] == null || d.isAfter(latest[id]!)) latest[id] = d;
  }

  for (final revision in plan.revisions) {
    for (final version in [context.tipOf(revision.operationId), revision]) {
      if (version == null) continue;
      final d = version.effectiveDate.date;
      dates.add(d);
      for (final m in version.movements) {
        touch(m.accountId, d);
      }
      final observed = version.observation;
      if (observed != null) touch(observed.accountId, d);
    }
  }

  final corrected = {for (final r in plan.revisions) r.operationId};
  final effects = <AccountEffect>[];
  for (final id
      in from.keys.toList()..sort((a, b) => a.value.compareTo(b.value))) {
    CalendarDate? until;
    for (final r in afterContext.current) {
      final observed = r.observation;
      if (!r.isActive ||
          observed == null ||
          observed.accountId != id ||
          corrected.contains(r.operationId) ||
          !r.effectiveDate.date.isAfter(latest[id]!) ||
          after.adjustmentFor(r.operationId)?.resolved != true) {
        continue;
      }
      final d = r.effectiveDate.date;
      if (until == null || d.isBefore(until)) until = d;
    }
    effects.add(
      AccountEffect(
        accountId: id,
        affectedFrom: from[id]!,
        affectedUntil: until,
        before: before.balanceAt(id, date),
        after: after.balanceAt(id, date),
      ),
    );
  }

  final changes = <AdjustmentChange>[];
  final adjustmentIds = {
    for (final a in before.adjustments) a.observationId,
    for (final a in after.adjustments) a.observationId,
  }.toList()..sort((a, b) => a.value.compareTo(b.value));
  for (final id in adjustmentIds) {
    final b = before.adjustmentFor(id);
    final a = after.adjustmentFor(id);
    if (b?.delta == a?.delta && b?.resolved == a?.resolved) continue;
    final reference = (a ?? b)!;
    changes.add(
      AdjustmentChange(
        observationId: id,
        accountId: reference.accountId,
        target: reference.target,
        before: b?.delta,
        after: a?.delta,
        beforeResolved: b?.resolved ?? false,
        afterResolved: a?.resolved ?? false,
      ),
    );
  }

  final invalidated = <String>[];
  final selectionChanges = <SelectionChange>[];
  final selectionAccounts = {
    ...context.accounts.keys,
    ...afterContext.accounts.keys,
  }.toList()..sort((a, b) => a.value.compareTo(b.value));
  for (final id in selectionAccounts) {
    final history = selections[id] ?? const <SelectionRevision>[];
    final historyNext = selectionsNext[id] ?? const <SelectionRevision>[];
    final was = evaluateSelection(
      history: history,
      balance: before.balanceAt(id, date),
      asOf: date,
    );
    final will = evaluateSelection(
      history: historyNext,
      balance: after.balanceAt(id, date),
      asOf: date,
    );
    if (was is SelectedAmount &&
        was.mode == SelectionMode.specified &&
        will is StaleSpecified) {
      invalidated.add(_governingId(history, date));
    }
    if (!_sameSelectionValue(was, will)) {
      selectionChanges.add(
        SelectionChange(accountId: id, before: was, after: will),
      );
    }
  }
  invalidated.sort();

  AggregateView aggregateOf(
    LedgerContext ledger,
    LedgerReplay replay,
    Map<AccountId, List<SelectionRevision>> history,
  ) => aggregate(
    accounts: ledger.accounts.values.toList()
      ..sort((a, b) => a.id.value.compareTo(b.id.value)),
    revisions: ledger.current,
    selections: history,
    groups: ledger.groups,
    aggregationRevisions: ledger.aggregationRevisions,
    asOf: date,
    balanceOf: replay.balanceOf,
  );

  String absorbedKey(AbsorbedMovement a) =>
      '${a.operationId.value}|${a.accountId.value}|${a.amount.minorUnits}';
  final absorbedBefore = {for (final a in before.absorbed) absorbedKey(a)};
  final absorbedAfter = {for (final a in after.absorbed) absorbedKey(a)};
  final beforeIssues = before.issues.toSet();
  final afterIssues = after.issues.toSet();
  return CorrectionPreview(
    plan: plan,
    basedOn: basedOn,
    affectedDates: dates.toList()..sort(),
    affectedAccounts: effects,
    adjustmentChanges: changes,
    invalidatedSelections: invalidated,
    newIssues: [
      for (final i in after.issues)
        if (!beforeIssues.contains(i)) i,
    ],
    resolvedIssues: [
      for (final i in before.issues)
        if (!afterIssues.contains(i)) i,
    ],
    newlyAbsorbed: [
      for (final a in after.absorbed)
        if (!absorbedBefore.contains(absorbedKey(a))) a,
    ],
    released: [
      for (final a in before.absorbed)
        if (!absorbedAfter.contains(absorbedKey(a))) a,
    ],
    selectionChanges: selectionChanges,
    aggregateBefore: aggregateOf(context, before, selections),
    aggregateAfter: aggregateOf(afterContext, after, selectionsNext),
  );
}

/// The ID of the selection revision governing [date]. Only called for a
/// fresh specified selection, whose same-day revisions form one chain.
String _governingId(List<SelectionRevision> history, CalendarDate date) {
  final applicable = history.where((s) => !s.effectiveDate.date.isAfter(date));
  final latestDate = applicable
      .map((s) => s.effectiveDate.date)
      .reduce((a, b) => a.isAfter(b) ? a : b);
  final sameDay = applicable.where((s) => s.effectiveDate.date == latestDate);
  final superseded = {for (final s in sameDay) s.priorRevisionId};
  return sameDay.firstWhere((s) => !superseded.contains(s.id)).id;
}
