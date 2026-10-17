/// The ledger service: the single boundary views (and acceptance tests) use.
///
/// Views never execute SQL, read keys or do money arithmetic. Every
/// mutation is a [LedgerCommand] with a stable ID and the ledger revision
/// the user saw; [LedgerService.submit] validates it with the pure domain
/// planners inside one repository transaction and returns an explicit
/// result, never a partial success. While the dataset is locked,
/// backgrounded or unavailable every call reports `storageUnavailable` (or
/// [LedgerStoreUnavailable]) and persisted drafts are left untouched.
///
/// No Flutter import, so the same planner runs in host crash tests.
library;

import '../../../core/money/money.dart';
import '../../../core/money/rate_evidence.dart';
import '../../../core/time/effective_date.dart';
import '../data/draft_repository.dart';
import '../data/ledger_mapping.dart' show revisionKey, sameRateEvidence;
import '../data/ledger_queries.dart';
import '../data/ledger_repository.dart';
import '../data/projection_runner.dart';
import '../domain/accounts.dart';
import '../domain/aggregation.dart';
import '../domain/entries.dart';
import '../domain/ledger_command.dart';
import '../domain/ledger_models.dart';
import '../domain/observations.dart';
import '../domain/ownership.dart';
import '../domain/replay.dart';
import '../domain/revisions.dart';
import '../domain/revisions.dart' as revisions show previewCorrection;
import '../domain/sales.dart';
import '../domain/selections.dart';
import '../domain/templates.dart' as templates;
import '../domain/transfers.dart';
import 'ledger_history.dart';
import 'ledger_views.dart';
import 'ports.dart';

export '../domain/ownership.dart' show OwnershipAdjustmentPayload;
export '../domain/sales.dart' show CoveredBalance;
export 'ledger_views.dart';
export 'ports.dart' show LedgerStoreUnavailable;

// ---------------------------------------------------------------------------
// Application command payloads (account, selection, ownership, aggregation)

/// Creates a supported personal account.
final class CreateAccountPayload extends CommandPayload {
  const CreateAccountPayload({
    required this.accountId,
    required this.name,
    required this.typeCode,
    required this.currencyCode,
    this.investmentSubtype,
    this.tickerLabel,
  });

  final AccountId accountId;
  final String name;
  final String typeCode;
  final String currencyCode;
  final String? investmentSubtype;
  final String? tickerLabel;

  @override
  OperationKind get kind => OperationKind.createAccount;

  @override
  List<Object?> get canonicalFields => [
    accountId.value,
    name,
    typeCode,
    currencyCode,
    investmentSubtype,
    tickerLabel,
  ];
}

/// Renames an account or, before its first operation, changes its currency.
final class UpdateAccountPayload extends CommandPayload {
  const UpdateAccountPayload({
    required this.accountId,
    required this.baseRevision,
    required this.reason,
    this.name,
    this.currencyCode,
  });

  final AccountId accountId;

  /// The account revision the user reviewed.
  final int baseRevision;
  final String reason;
  final String? name;
  final String? currencyCode;

  @override
  OperationKind get kind => OperationKind.updateAccount;

  @override
  List<Object?> get canonicalFields => [
    accountId.value,
    baseRevision,
    reason,
    name,
    currencyCode,
  ];
}

/// Archives (or restores) an account. Balance and history keep counting.
final class ArchiveAccountPayload extends CommandPayload {
  const ArchiveAccountPayload({
    required this.accountId,
    required this.baseRevision,
    required this.reason,
    this.archived = true,
  });

  final AccountId accountId;
  final int baseRevision;
  final String reason;
  final bool archived;

  @override
  OperationKind get kind => OperationKind.archiveAccount;

  @override
  List<Object?> get canonicalFields => [
    accountId.value,
    baseRevision,
    reason,
    archived,
  ];
}

/// Confirms a dated selection choice (the user's choice, not a ruling).
final class ConfirmSelectionPayload extends CommandPayload {
  const ConfirmSelectionPayload({
    required this.selectionId,
    required this.accountId,
    required this.effectiveDate,
    required this.mode,
    this.specifiedAmount,
    this.rationale,
    this.priorRevisionId,
  });

  final String selectionId;
  final AccountId accountId;
  final EffectiveDate effectiveDate;
  final SelectionMode mode;
  final Money? specifiedAmount;
  final String? rationale;
  final String? priorRevisionId;

  @override
  OperationKind get kind => OperationKind.confirmSelection;

  @override
  List<Object?> get canonicalFields => [
    selectionId,
    accountId.value,
    effectiveDate,
    mode,
    specifiedAmount,
    rationale,
    priorRevisionId,
  ];
}

/// An opening value derived once from whole-value evidence and a share.
/// The derived owned amount must equal [opening]'s amount.
final class ConfirmOwnershipPayload extends CommandPayload {
  const ConfirmOwnershipPayload({
    required this.opening,
    required this.wholeValue,
    required this.share,
  });

  final OpeningPayload opening;
  final Money wholeValue;
  final Ratio share;

  @override
  OperationKind get kind => OperationKind.confirmOwnership;

  @override
  List<Object?> get canonicalFields => [opening, wholeValue, share];
}

/// Declares a portfolio total and its holdings as alternatives.
final class ConfigureAggregationPayload extends CommandPayload {
  ConfigureAggregationPayload({
    required this.groupId,
    required this.totalAccountId,
    required List<AccountId> holdingAccountIds,
  }) : holdingAccountIds = List.unmodifiable(holdingAccountIds);

  final String groupId;
  final AccountId totalAccountId;
  final List<AccountId> holdingAccountIds;

  @override
  OperationKind get kind => OperationKind.configureAggregation;

  @override
  List<Object?> get canonicalFields => [
    groupId,
    totalAccountId.value,
    [for (final id in holdingAccountIds) id.value],
  ];
}

/// Chooses (or switches) the counting representation from [effectiveDate].
final class SwitchAggregationPayload extends CommandPayload {
  const SwitchAggregationPayload({
    required this.revisionId,
    required this.groupId,
    required this.effectiveDate,
    required this.representation,
    this.reason,
    this.adjustment,
  });

  final String revisionId;
  final String groupId;
  final CalendarDate effectiveDate;
  final Representation representation;
  final String? reason;
  final ExplainedAdjustment? adjustment;

  @override
  OperationKind get kind => OperationKind.switchAggregation;

  @override
  List<Object?> get canonicalFields => [
    revisionId,
    groupId,
    effectiveDate,
    representation,
    reason,
    adjustment == null
        ? null
        : [adjustment!.accountId.value, adjustment!.amount, adjustment!.reason],
  ];
}

/// Records manually supplied, dated FX evidence without a transfer, so a
/// balance can be shown in the reporting currency on exactly [asOf]. The
/// rate is user-supplied with its stated [source]; it is never carried to
/// another date. [replacesEvidenceId] retires an earlier standalone record
/// (kept for audit) for the same currency pair, e.g. a mistyped rate.
final class RecordFxEvidencePayload extends CommandPayload {
  const RecordFxEvidencePayload({
    required this.evidenceId,
    required this.baseCode,
    required this.quoteCode,
    required this.quotePerBase,
    required this.asOf,
    required this.source,
    this.replacesEvidenceId,
  });

  final String evidenceId;

  /// One unit of [baseCode] is worth [quotePerBase] units of [quoteCode].
  final String baseCode;
  final String quoteCode;
  final Ratio quotePerBase;
  final CalendarDate asOf;
  final String source;
  final String? replacesEvidenceId;

  @override
  OperationKind get kind => OperationKind.recordFxEvidence;

  @override
  List<Object?> get canonicalFields => [
    evidenceId,
    baseCode,
    quoteCode,
    quotePerBase,
    asOf,
    source,
    replacesEvidenceId,
  ];
}

/// Retires a standalone FX evidence record without replacing it (for
/// example a rate recorded for the wrong purpose). It stays for audit and
/// is no longer used for reporting.
final class RetireFxEvidencePayload extends CommandPayload {
  const RetireFxEvidencePayload({
    required this.evidenceId,
    required this.reason,
  });

  final String evidenceId;
  final String reason;

  @override
  OperationKind get kind => OperationKind.retireFxEvidence;

  @override
  List<Object?> get canonicalFields => [evidenceId, reason];
}

/// Corrects a representation switch (same group, date and representation)
/// with a new explained adjustment, or none: the reconciliation is
/// evaluated again against the current ledger, and the switch's posted
/// adjustment is revised, voided or created to match, in one command. Use
/// it to repair a switch a backdated correction left unreconciled.
final class ReviseRepresentationChoicePayload extends CommandPayload {
  const ReviseRepresentationChoicePayload({
    required this.revisionId,
    required this.newRevisionId,
    required this.reason,
    this.adjustment,
  });

  /// The effective choice being corrected; it is kept as superseded.
  final String revisionId;
  final String newRevisionId;
  final String reason;
  final ExplainedAdjustment? adjustment;

  @override
  OperationKind get kind => OperationKind.reviseRepresentation;

  @override
  List<Object?> get canonicalFields => [
    revisionId,
    newRevisionId,
    reason,
    adjustment == null
        ? null
        : [adjustment!.accountId.value, adjustment!.amount, adjustment!.reason],
  ];
}

// ---------------------------------------------------------------------------
// Planning

WriteRejected _fields(List<FieldError> errors) =>
    WriteRejected(ValidationFailed(errors));

WriteRejected _field(String field, FieldErrorCode code) =>
    _fields([FieldError(field, code)]);

WritePlan _fromDomain(CommandPlan plan, LedgerContext context) =>
    switch (admit(plan, context)) {
      PlannedRevisions(:final revisions) => WriteChanges(
        LedgerChanges(revisions: revisions),
      ),
      PlanRejected(:final result) => WriteRejected(result),
    };

/// Validates [command] against [snapshot]. Pure; runs inside the write
/// transaction, so it always sees the confirmed state it will commit on.
///
/// [timeZoneId] is the device time zone captured with a representation
/// switch whose explained adjustment is posted (the switch date carries no
/// zone of its own); such a switch is rejected without it.
WritePlan planLedgerCommand(
  LedgerCommand command,
  LedgerSnapshot snapshot, {
  CurrencyRegistry currencies = CurrencyRegistry.bundled,
  String? timeZoneId,
}) {
  final context = snapshot.context;
  final payload = command.payload;
  final supplied = switch (payload) {
    TransferPayload(:final suppliedRate) => suppliedRate,
    ReviseOperationPayload(replacement: TransferPayload(:final suppliedRate)) =>
      suppliedRate,
    _ => null,
  };
  if (supplied != null) {
    // The same evidence ID must name exactly the same stored fact, including
    // each currency's registry version (Currency equality ignores it).
    for (final known in snapshot.suppliedRates) {
      if (known.id == supplied.id && !sameRateEvidence(known, supplied)) {
        return _field('suppliedRate', FieldErrorCode.invalidLink);
      }
    }
  }
  for (final category in _categoriesOf(payload)) {
    if (!snapshot.categoryIds.contains(category)) {
      return _field('categoryId', FieldErrorCode.invalidLink);
    }
  }
  return switch (payload) {
    EntryPayload() => _fromDomain(planEntry(command, context), context),
    TransferPayload() => _fromDomain(planTransfer(command, context), context),
    TransferReversalPayload() => _fromDomain(
      planTransferReversal(command, context),
      context,
    ),
    ResolveTransferPayload() => _fromDomain(
      planResolveTransfer(command, context),
      context,
    ),
    ObservationPayload() => _fromDomain(
      planObservation(command, context),
      context,
    ),
    OpeningPayload() => _fromDomain(planOpening(command, context), context),
    SalePayload() => _fromDomain(planSale(command, context), context),
    OwnershipAdjustmentPayload p => _withOwnershipEvidence(
      _fromDomain(planOwnershipAdjustment(command, context), context),
      p,
    ),
    ReviseOperationPayload(replacement: final ConfirmOwnershipPayload p) =>
      _planOwnershipRevision(command, p, context),
    ReviseOperationPayload(replacement: final OwnershipAdjustmentPayload p) =>
      _withOwnershipEvidence(
        _fromDomain(planRevision(command, context), context),
        p,
      ),
    ReviseOperationPayload() || VoidOperationPayload() => _fromDomain(
      planRevision(command, context),
      context,
    ),
    RecordFxEvidencePayload p => _planFxEvidence(p, snapshot, currencies),
    RetireFxEvidencePayload p => _planRetireFx(p, snapshot),
    ReviseRepresentationChoicePayload p => _planReviseChoice(
      command,
      p,
      snapshot,
      timeZoneId,
    ),
    CreateAccountPayload p => _planCreateAccount(p, context, currencies),
    UpdateAccountPayload p => _planUpdateAccount(p, snapshot, currencies),
    ArchiveAccountPayload p => _planArchive(p, snapshot),
    ConfirmSelectionPayload p => _planSelection(p, snapshot),
    ConfirmOwnershipPayload p => _planOwnership(command, p, context),
    ConfigureAggregationPayload p => _planGroup(p, context),
    // A superseded choice still owns its ID.
    SwitchAggregationPayload p
        when snapshot.aggregationHistory.any((r) => r.id == p.revisionId) =>
      _field('id', FieldErrorCode.invalidStableId),
    SwitchAggregationPayload p => _planSwitch(command, p, context, timeZoneId),
    _ => _field('payload', FieldErrorCode.notAllowedForMode),
  };
}

/// Category label IDs a payload would reference (they must exist).
Iterable<String> _categoriesOf(CommandPayload payload) sync* {
  switch (payload) {
    case EntryPayload(:final categoryId?):
      yield categoryId;
    case TransferPayload(:final feeCategoryId?):
      yield feeCategoryId;
    case SalePayload(:final feeCategoryId?):
      yield feeCategoryId;
    case ReviseOperationPayload(:final replacement):
      yield* _categoriesOf(replacement);
    default:
      break;
  }
}

/// Adds the ownership evidence of [p] (if any) to an accepted plan.
WritePlan _withOwnershipEvidence(WritePlan plan, OwnershipAdjustmentPayload p) {
  if (plan is! WriteChanges) return plan;
  final evidence = ownershipAdjustmentEvidence(p);
  if (evidence is! Valid<OwnershipEvidence?> || evidence.value == null) {
    return plan;
  }
  final revisions = plan.changes.revisions;
  return WriteChanges(
    LedgerChanges(
      revisions: revisions,
      ownership: [
        OwnershipRecord(revisions.single, p.accountId, evidence.value!),
      ],
    ),
  );
}

/// Corrects an opening with new whole-value/share evidence: the revised
/// opening and its newly derived evidence are written together.
WritePlan _planOwnershipRevision(
  LedgerCommand command,
  ConfirmOwnershipPayload p,
  LedgerContext context,
) {
  final revise = command.payload as ReviseOperationPayload;
  final OwnershipEvidence evidence;
  switch (deriveOwnedAmount(wholeValue: p.wholeValue, share: p.share)) {
    case Valid(:final value):
      evidence = value;
    case Invalid(:final errors):
      return _fields(errors);
  }
  if (evidence.ownedAmount != p.opening.amount) {
    return _field('amount', FieldErrorCode.doesNotMatchLedger);
  }
  final opening = LedgerCommand(
    id: command.id,
    expectedRevision: command.expectedRevision,
    payload: ReviseOperationPayload(
      operationId: revise.operationId,
      baseRevision: revise.baseRevision,
      reason: revise.reason,
      replacement: p.opening,
    ),
  );
  return switch (admit(planRevision(opening, context), context)) {
    PlannedRevisions(:final revisions) => WriteChanges(
      LedgerChanges(
        revisions: revisions,
        ownership: [
          OwnershipRecord(revisions.single, p.opening.accountId, evidence),
        ],
      ),
    ),
    PlanRejected(:final result) => WriteRejected(result),
  };
}

WritePlan _planFxEvidence(
  RecordFxEvidencePayload p,
  LedgerSnapshot snapshot,
  CurrencyRegistry currencies,
) {
  if (!isValidStableId(p.evidenceId)) {
    return _field('id', FieldErrorCode.invalidStableId);
  }
  if (snapshot.suppliedRates.any((r) => r.id == p.evidenceId)) {
    return _field('id', FieldErrorCode.invalidLink);
  }
  final base = currencies.lookup(p.baseCode);
  final quote = currencies.lookup(p.quoteCode);
  if (base == null) return _field('base', FieldErrorCode.unsupportedCurrency);
  if (quote == null) {
    return _field('quote', FieldErrorCode.unsupportedCurrency);
  }
  final FxRate rate;
  switch (FxRate.of(base, quote, p.quotePerBase)) {
    case MoneyOk(:final value):
      rate = value;
    case MoneyFailure(:final code):
      return _field('rate', fieldErrorFromMoney(code));
  }
  final source = p.source.trim();
  if (source.isEmpty) return _field('source', FieldErrorCode.required);
  if (p.asOf.isAfter(snapshot.context.today)) {
    return const WriteRejected(
      NeedsReview([ReviewIssue(ReviewIssueCode.futureDate)]),
    );
  }
  bool samePair(FxRate r) =>
      {r.base.code, r.quote.code}.containsAll([base.code, quote.code]);
  FxRate oriented(FxRate r) => r.base.code == base.code ? r : r.inverse();
  final withTransfer = {
    for (final r in snapshot.context.revisions) ?r.transfer?.suppliedRate?.id,
  };
  final replaced = p.replacesEvidenceId;
  if (replaced != null) {
    final target = snapshot.suppliedRates
        .where((r) => r.id == replaced)
        .firstOrNull;
    if (target == null ||
        withTransfer.contains(replaced) ||
        snapshot.rateReplacements.containsKey(replaced) ||
        snapshot.rateRetirements.containsKey(replaced) ||
        !samePair(target.rate)) {
      return _field('replacesEvidenceId', FieldErrorCode.invalidLink);
    }
  }
  // A different rate for the same pair and date would make reporting
  // conflicted: replace the earlier standalone record instead. At most one
  // standalone record per pair and date is in use, so a correction never
  // needs more than one replacement.
  final sameDay = [
    for (final r in snapshot.reportingRates)
      if (r.id != replaced && r.asOf == p.asOf && samePair(r.rate)) r,
  ];
  final conflicting = [
    for (final r in sameDay)
      if (oriented(r.rate) != rate) r.id,
  ];
  if (conflicting.isEmpty &&
      sameDay.any(
        (r) =>
            !withTransfer.contains(r.id) &&
            snapshot.suppliedRates.any((s) => s.id == r.id),
      )) {
    return _field('rate', FieldErrorCode.noChange);
  }
  if (conflicting.isNotEmpty) {
    return WriteRejected(
      NeedsReview([
        ReviewIssue(ReviewIssueCode.conflictingFx, [
          ...conflicting..sort(),
          p.evidenceId,
        ]),
      ]),
    );
  }
  return WriteChanges(
    LedgerChanges(
      rates: [
        RateRecord(
          RateEvidence(
            id: p.evidenceId,
            rate: rate,
            asOf: p.asOf,
            origin: RateOrigin.userSupplied,
            source: source,
            recordedAtUtc: snapshot.context.recordedAtUtc,
          ),
          replaces: replaced,
        ),
      ],
    ),
  );
}

WritePlan _planRetireFx(RetireFxEvidencePayload p, LedgerSnapshot snapshot) {
  final reason = p.reason.trim();
  if (reason.isEmpty) return _field('reason', FieldErrorCode.required);
  final withTransfer = {
    for (final r in snapshot.context.revisions) ?r.transfer?.suppliedRate?.id,
  };
  final id = p.evidenceId;
  if (!snapshot.suppliedRates.any((r) => r.id == id) ||
      withTransfer.contains(id) ||
      snapshot.rateReplacements.containsKey(id) ||
      snapshot.rateRetirements.containsKey(id)) {
    return _field('evidenceId', FieldErrorCode.invalidLink);
  }
  return WriteChanges(LedgerChanges(retirements: [RateRetirement(id, reason)]));
}

/// The latest choice of [groupId] dated before [date], or null.
AggregationRevision? _choiceBefore(
  String groupId,
  CalendarDate date,
  Iterable<AggregationRevision> revisions,
) {
  AggregationRevision? previous;
  for (final r in revisions) {
    if (r.groupId != groupId || !r.effectiveDate.isBefore(date)) continue;
    if (previous == null || r.effectiveDate.isAfter(previous.effectiveDate)) {
      previous = r;
    }
  }
  return previous;
}

WritePlan _planReviseChoice(
  LedgerCommand command,
  ReviseRepresentationChoicePayload p,
  LedgerSnapshot snapshot,
  String? timeZoneId,
) {
  final context = snapshot.context;
  final old = context.aggregationRevisions
      .where((r) => r.id == p.revisionId)
      .firstOrNull;
  if (old == null) return _field('revisionId', FieldErrorCode.invalidLink);
  if (!isValidStableId(p.newRevisionId) ||
      snapshot.aggregationHistory.any((r) => r.id == p.newRevisionId)) {
    return _field('id', FieldErrorCode.invalidStableId);
  }
  final reason = p.reason.trim();
  if (reason.isEmpty) return _field('reason', FieldErrorCode.required);
  final group = context.groups.firstWhere((g) => g.id == old.groupId);
  final previous = _choiceBefore(
    group.id,
    old.effectiveDate,
    context.aggregationRevisions,
  );
  final dayBefore = previousDay(old.effectiveDate);
  if (previous == null ||
      previous.representation == old.representation ||
      dayBefore == null) {
    // Only a switch has a reconciliation to correct.
    return _field('revisionId', FieldErrorCode.notAllowedForMode);
  }
  final replay = LedgerReplay.of(context);
  final SwitchReconciliation reconciliation;
  switch (evaluateSwitch(
    group: group,
    balances: {
      for (final id in group.members) id: replay.balanceAt(id, dayBefore),
    },
    adjustment: p.adjustment,
  )) {
    case SwitchReconciled(reconciliation: final r):
      reconciliation = r;
    case SwitchNeedsExplanation():
      return WriteRejected(
        NeedsReview([
          ReviewIssue(ReviewIssueCode.representationSwitchUnreconciled, [
            group.id,
            p.newRevisionId,
          ]),
        ]),
      );
    case SwitchBlocked(:final issues):
      return WriteRejected(NeedsReview(issues));
  }
  final adjustment = reconciliation.adjustment;
  if (p.adjustment != null && adjustment == null) {
    return _field('adjustment', FieldErrorCode.notAllowedForMode);
  }
  final posts =
      adjustment != null &&
      group.accountsFor(old.representation).contains(adjustment.accountId);
  final postedId = old.adjustmentOperationId;
  final choice = AggregationRevision(
    id: p.newRevisionId,
    groupId: group.id,
    effectiveDate: old.effectiveDate,
    representation: old.representation,
    reason: reason,
    reconciliation: reconciliation,
    adjustmentOperationId:
        postedId ?? (posts ? OperationId(command.id.value) : null),
    supersedesRevisionId: old.id,
  );
  final switched = LedgerContext(
    accounts: context.accounts.values,
    revisions: context.revisions,
    today: context.today,
    recordedAtUtc: context.recordedAtUtc,
    groups: context.groups,
    aggregationRevisions: [
      for (final r in context.aggregationRevisions)
        if (r.id != old.id) r,
      choice,
    ],
  );
  final tip = postedId == null ? null : context.tipOf(postedId);
  final revisions = <OperationRevision>[];
  if (posts) {
    final movement = Movement(
      accountId: adjustment.accountId,
      amount: adjustment.amount,
      role: MovementRole.adjustment,
    );
    final EffectiveDate effectiveDate;
    if (tip != null) {
      effectiveDate = tip.effectiveDate;
    } else if (timeZoneId == null || timeZoneId.isEmpty) {
      return _field('timeZoneId', FieldErrorCode.required);
    } else {
      effectiveDate = EffectiveDate.dateOnly(
        date: old.effectiveDate,
        timeZoneId: timeZoneId,
        source: DateEvidenceSource.userEntered,
      );
    }
    final operationId = postedId ?? OperationId(command.id.value);
    final order = openingOrderIssues(
      movements: [movement],
      date: effectiveDate,
      context: switched,
      self: operationId,
    );
    if (order.isNotEmpty) return WriteRejected(NeedsReview(order));
    revisions.add(
      OperationRevision(
        operationId: operationId,
        revision: (tip?.revision ?? 0) + 1,
        parentRevision: tip?.revision,
        commandId: command.id,
        type: EntryType.reconciliation,
        state: RecordState.confirmed,
        effectiveDate: effectiveDate,
        movements: [movement],
        source: EntrySource.manual,
        recordedAtUtc: context.recordedAtUtc,
        note: adjustment.reason.trim(),
        reason: tip == null ? null : reason,
      ),
    );
  } else if (tip != null && tip.isActive) {
    revisions.add(
      tip.successor(
        commandId: command.id,
        recordedAtUtc: context.recordedAtUtc,
        reason: reason,
        state: RecordState.voided,
      ),
    );
  }
  return switch (admit(PlannedRevisions(revisions), switched)) {
    PlannedRevisions(:final revisions) => WriteChanges(
      LedgerChanges(revisions: revisions, aggregationRevisions: [choice]),
    ),
    PlanRejected(:final result) => WriteRejected(result),
  };
}

WritePlan _planCreateAccount(
  CreateAccountPayload p,
  LedgerContext context,
  CurrencyRegistry currencies,
) {
  if (context.accounts.containsKey(p.accountId)) {
    return _field('id', FieldErrorCode.invalidLink);
  }
  return switch (validateNewAccount(
    id: p.accountId,
    name: p.name,
    typeCode: p.typeCode,
    currencyCode: p.currencyCode,
    investmentSubtype: p.investmentSubtype,
    tickerLabel: p.tickerLabel,
    registry: currencies,
  )) {
    Valid(:final value) => WriteChanges(
      LedgerChanges(accounts: [AccountChange(value)]),
    ),
    Invalid(:final errors) => _fields(errors),
  };
}

/// Whether any revision (active or not) ever moved money on [id].
bool _hasConfirmedOperation(LedgerContext context, AccountId id) =>
    context.revisions.any(
      (r) =>
          r.movements.any((m) => m.accountId == id) ||
          r.observation?.accountId == id,
    );

WritePlan? _checkAccountBase(
  AccountId id,
  int baseRevision,
  String reason,
  LedgerSnapshot snapshot,
) {
  if (!snapshot.context.accounts.containsKey(id)) {
    return _field('accountId', FieldErrorCode.unknownAccount);
  }
  if (snapshot.accountRevisions[id] != baseRevision) {
    return const WriteRejected(Conflict(ConflictReason.staleRevision));
  }
  if (reason.trim().isEmpty) return _field('reason', FieldErrorCode.required);
  return null;
}

WritePlan _planUpdateAccount(
  UpdateAccountPayload p,
  LedgerSnapshot snapshot,
  CurrencyRegistry currencies,
) {
  final rejected = _checkAccountBase(
    p.accountId,
    p.baseRevision,
    p.reason,
    snapshot,
  );
  if (rejected != null) return rejected;
  final context = snapshot.context;
  var account = context.accounts[p.accountId]!;
  final code = p.currencyCode;
  if (code != null) {
    final currency = currencies.lookup(code);
    if (currency == null) {
      return _field('currency', FieldErrorCode.unsupportedCurrency);
    }
    switch (changeAccountCurrency(
      account,
      currency,
      hasConfirmedOperation: _hasConfirmedOperation(context, account.id),
    )) {
      case Valid(:final value):
        account = value;
      case Invalid(:final errors):
        return _fields(errors);
    }
  }
  final name = p.name?.trim();
  if (name != null && name.isEmpty) {
    return _field('name', FieldErrorCode.required);
  }
  if (name == null && code == null) {
    return _field('name', FieldErrorCode.noChange);
  }
  return WriteChanges(
    LedgerChanges(
      accounts: [
        AccountChange(
          Account(
            id: account.id,
            name: name ?? account.name,
            type: account.type,
            currency: account.currency,
            archived: account.archived,
            investmentSubtype: account.investmentSubtype,
            tickerLabel: account.tickerLabel,
          ),
          reason: p.reason.trim(),
        ),
      ],
    ),
  );
}

WritePlan _planArchive(ArchiveAccountPayload p, LedgerSnapshot snapshot) {
  final rejected = _checkAccountBase(
    p.accountId,
    p.baseRevision,
    p.reason,
    snapshot,
  );
  if (rejected != null) return rejected;
  final a = snapshot.context.accounts[p.accountId]!;
  if (a.archived == p.archived) {
    return _field('archived', FieldErrorCode.noChange);
  }
  return WriteChanges(
    LedgerChanges(
      accounts: [
        AccountChange(
          Account(
            id: a.id,
            name: a.name,
            type: a.type,
            currency: a.currency,
            archived: p.archived,
            investmentSubtype: a.investmentSubtype,
            tickerLabel: a.tickerLabel,
          ),
          reason: p.reason.trim(),
        ),
      ],
    ),
  );
}

WritePlan _planSelection(ConfirmSelectionPayload p, LedgerSnapshot snapshot) {
  final context = snapshot.context;
  final account = context.accounts[p.accountId];
  if (account == null) {
    return _field('accountId', FieldErrorCode.unknownAccount);
  }
  final history = snapshot.selections[p.accountId] ?? const [];
  if (snapshot.allSelections.any((s) => s.id == p.selectionId)) {
    return _field('id', FieldErrorCode.invalidLink);
  }
  final prior = p.priorRevisionId;
  if (prior != null && !history.any((s) => s.id == prior)) {
    return _field('priorRevisionId', FieldErrorCode.invalidLink);
  }
  final date = checkPostingDate(p.effectiveDate, today: context.today);
  if (date is DraftOnlyDate) return WriteRejected(date.toCommandResult());
  final balance = LedgerReplay.of(context)
      .balanceAt(account.id, p.effectiveDate.date);
  return switch (confirmSelection(
    id: p.selectionId,
    account: account,
    effectiveDate: p.effectiveDate,
    mode: p.mode,
    balance: balance,
    recordedAtUtc: context.recordedAtUtc,
    specifiedAmount: p.specifiedAmount,
    rationale: p.rationale,
    priorRevisionId: prior,
  )) {
    Valid(:final value) => WriteChanges(LedgerChanges(selections: [value])),
    Invalid(:final errors) => _fields(errors),
  };
}

WritePlan _planOwnership(
  LedgerCommand command,
  ConfirmOwnershipPayload p,
  LedgerContext context,
) {
  final OwnershipEvidence evidence;
  switch (deriveOwnedAmount(wholeValue: p.wholeValue, share: p.share)) {
    case Valid(:final value):
      evidence = value;
    case Invalid(:final errors):
      return _fields(errors);
  }
  if (evidence.ownedAmount != p.opening.amount) {
    return _field('amount', FieldErrorCode.doesNotMatchLedger);
  }
  final plan = admit(
    buildOpeningRevision(
      p.opening,
      context,
      RevisionTarget.newOperation(command),
    ),
    context,
  );
  return switch (plan) {
    PlannedRevisions(:final revisions) => WriteChanges(
      LedgerChanges(
        revisions: revisions,
        ownership: [
          OwnershipRecord(revisions.single, p.opening.accountId, evidence),
        ],
      ),
    ),
    PlanRejected(:final result) => WriteRejected(result),
  };
}

WritePlan _planGroup(ConfigureAggregationPayload p, LedgerContext context) {
  for (final id in [p.totalAccountId, ...p.holdingAccountIds]) {
    if (!context.accounts.containsKey(id)) {
      return _field('holdingAccountIds', FieldErrorCode.unknownAccount);
    }
  }
  if (context.groups.any((g) => g.id == p.groupId)) {
    return _field('id', FieldErrorCode.invalidLink);
  }
  return switch (defineAggregationGroup(
    id: p.groupId,
    totalAccountId: p.totalAccountId,
    holdingAccountIds: p.holdingAccountIds,
    existingGroups: context.groups,
  )) {
    Valid(:final value) => WriteChanges(LedgerChanges(groups: [value])),
    Invalid(:final errors) => _fields(errors),
  };
}

WritePlan _planSwitch(
  LedgerCommand command,
  SwitchAggregationPayload p,
  LedgerContext context,
  String? timeZoneId,
) {
  final group = context.groups.where((g) => g.id == p.groupId).firstOrNull;
  if (group == null) return _field('groupId', FieldErrorCode.invalidGroup);
  if (!isValidStableId(p.revisionId) ||
      context.aggregationRevisions.any((r) => r.id == p.revisionId)) {
    return _field('id', FieldErrorCode.invalidStableId);
  }
  if (p.effectiveDate.isAfter(context.today)) {
    return const WriteRejected(
      NeedsReview([ReviewIssue(ReviewIssueCode.futureDate)]),
    );
  }
  final ofGroup = context.aggregationRevisions.where(
    (r) => r.groupId == group.id,
  );
  if (ofGroup.any((r) => r.effectiveDate == p.effectiveDate)) {
    return WriteRejected(
      NeedsReview([
        ReviewIssue(ReviewIssueCode.conflictingRepresentation, [group.id]),
      ]),
    );
  }
  AggregationRevision? previous;
  for (final r in ofGroup) {
    if (!r.effectiveDate.isBefore(p.effectiveDate)) continue;
    if (previous == null || r.effectiveDate.isAfter(previous.effectiveDate)) {
      previous = r;
    }
  }
  SwitchReconciliation? reconciliation;
  if (previous != null && previous.representation != p.representation) {
    final dayBefore = previousDay(p.effectiveDate);
    if (dayBefore == null) {
      return _field('effectiveDate', FieldErrorCode.invalidDate);
    }
    final replay = LedgerReplay.of(context);
    switch (evaluateSwitch(
      group: group,
      balances: {
        for (final id in group.members) id: replay.balanceAt(id, dayBefore),
      },
      adjustment: p.adjustment,
    )) {
      case SwitchReconciled(reconciliation: final r):
        reconciliation = r;
      case SwitchNeedsExplanation():
        return WriteRejected(
          NeedsReview([
            ReviewIssue(ReviewIssueCode.representationSwitchUnreconciled, [
              group.id,
              p.revisionId,
            ]),
          ]),
        );
      case SwitchBlocked(:final issues):
        return WriteRejected(NeedsReview(issues));
    }
  }
  // An explanation without a switch would be recorded nowhere.
  if (p.adjustment != null && reconciliation?.adjustment == null) {
    return _field('adjustment', FieldErrorCode.notAllowedForMode);
  }
  final adjustment = reconciliation?.adjustment;
  final posts =
      adjustment != null &&
      group.accountsFor(p.representation).contains(adjustment.accountId);
  final choice = AggregationRevision(
    id: p.revisionId,
    groupId: group.id,
    effectiveDate: p.effectiveDate,
    representation: p.representation,
    reason: p.reason,
    reconciliation: reconciliation,
    adjustmentOperationId: posts ? OperationId(command.id.value) : null,
  );
  if (!posts) {
    return WriteChanges(LedgerChanges(aggregationRevisions: [choice]));
  }
  // The newly active representation counts at the reconciled value only if
  // the explained difference is posted to it, on the switch date, in the
  // same command (never income or spending).
  if (timeZoneId == null || timeZoneId.isEmpty) {
    return _field('timeZoneId', FieldErrorCode.required);
  }
  final target = RevisionTarget.newOperation(command);
  final effectiveDate = EffectiveDate.dateOnly(
    date: p.effectiveDate,
    timeZoneId: timeZoneId,
    source: DateEvidenceSource.userEntered,
  );
  final movement = Movement(
    accountId: adjustment.accountId,
    amount: adjustment.amount,
    role: MovementRole.adjustment,
  );
  final switched = LedgerContext(
    accounts: context.accounts.values,
    revisions: context.revisions,
    today: context.today,
    recordedAtUtc: context.recordedAtUtc,
    groups: context.groups,
    aggregationRevisions: [...context.aggregationRevisions, choice],
  );
  final order = openingOrderIssues(
    movements: [movement],
    date: effectiveDate,
    context: switched,
    self: target.operationId,
  );
  if (order.isNotEmpty) return WriteRejected(NeedsReview(order));
  final posted = OperationRevision(
    operationId: target.operationId,
    revision: 1,
    commandId: command.id,
    type: EntryType.reconciliation,
    state: RecordState.confirmed,
    effectiveDate: effectiveDate,
    movements: [movement],
    source: EntrySource.manual,
    recordedAtUtc: context.recordedAtUtc,
    note: adjustment.reason.trim(),
  );
  return switch (admit(PlannedRevisions([posted]), switched)) {
    PlannedRevisions(:final revisions) => WriteChanges(
      LedgerChanges(revisions: revisions, aggregationRevisions: [choice]),
    ),
    PlanRejected(:final result) => WriteRejected(result),
  };
}

// ---------------------------------------------------------------------------
// Service

/// One operation's active revision plus its full audit trail.
sealed class EntryLookup {
  const EntryLookup();
}

final class EntryFound extends EntryLookup {
  EntryFound({
    required this.revision,
    required this.active,
    required List<OperationRevision> history,
  }) : history = List.unmodifiable(history);

  /// The ledger revision this was read at.
  final LedgerRevision revision;

  /// The current revision (possibly a void).
  final OperationRevision active;

  /// Every revision, oldest first.
  final List<OperationRevision> history;
}

final class EntryNotFound extends EntryLookup {
  const EntryNotFound();
}

final class EntryUnavailable extends EntryLookup {
  const EntryUnavailable();
}

/// Outcome of saving a draft.
enum DraftSaveResult { saved, storageUnavailable }

class LedgerService {
  LedgerService({
    required this._store,
    required this._clock,
    required this._ids,
    this._currencies = CurrencyRegistry.bundled,
  });

  final LedgerStoreAccess _store;
  final Clock _clock;
  final IdGenerator _ids;
  final CurrencyRegistry _currencies;

  LedgerSession? get _session {
    final session = _store.session;
    return session != null && session.isOpen ? session : null;
  }

  CurrencyRegistry get currencies => _currencies;

  /// A fresh random ID for a new account, selection, group or command.
  String newId() => _ids.newId();

  /// Submits [command]. [draftId] names the encrypted draft it came from; it
  /// is removed only in the same transaction that commits the command, and
  /// (with [draftUpdatedAtUtc]) only if it was not saved again meanwhile.
  Future<CommandResult> submit(
    LedgerCommand command, {
    String? draftId,
    DateTime? draftUpdatedAtUtc,
  }) async {
    final session = _session;
    if (session == null) return const StorageUnavailable();
    return session.repository.submit(
      command,
      planner: (s) => planLedgerCommand(
        command,
        s,
        currencies: _currencies,
        timeZoneId: _clock.timeZoneId,
      ),
      today: _clock.today(),
      recordedAtUtc: _clock.nowUtc(),
      clearDraftId: draftId,
      clearDraftUpdatedAtUtc: draftUpdatedAtUtc,
    );
  }

  /// A new quick-entry draft defaulting to today and the recent account.
  /// Nothing is stored until [saveDraft].
  LedgerDraft newEntryDraft(RoutineEntryType type, {AccountId? recentAccount}) {
    final id = _ids.newId();
    final commandId = CommandId(_ids.newId());
    final now = _clock.nowUtc();
    return LedgerDraft(
      id: id,
      commandId: commandId,
      body: EntryDraftBody(
        templates.quickEntryDraft(
          id: id,
          commandId: commandId,
          type: type,
          today: _clock.today(),
          timeZoneId: _clock.timeZoneId,
          recentAccountId: recentAccount,
        ),
      ),
      createdAtUtc: now,
      updatedAtUtc: now,
    );
  }

  /// Persists [draft] in the encrypted database. No ledger revision change.
  Future<DraftSaveResult> saveDraft(LedgerDraft draft) async {
    final session = _session;
    if (session == null) return DraftSaveResult.storageUnavailable;
    try {
      await session.drafts.save(draft);
      return DraftSaveResult.saved;
    } on ArgumentError {
      rethrow;
    } on Object {
      return DraftSaveResult.storageUnavailable;
    }
  }

  /// Runs [read] on the open session; any failure (locked, unavailable,
  /// corrupt) becomes [LedgerStoreUnavailable], never raw error text.
  Future<T> _read<T>(Future<T> Function(LedgerSession session) read) async {
    final session = _session;
    if (session == null) throw const LedgerStoreUnavailable();
    try {
      return await read(session);
    } on ArgumentError {
      rethrow;
    } on UnreadableDraft {
      rethrow;
    } on Object {
      throw const LedgerStoreUnavailable();
    }
  }

  Future<List<LedgerDraft>> drafts() => _read((s) => s.drafts.list());

  /// Throws [UnreadableDraft] when the draft exists but cannot be read.
  Future<LedgerDraft?> loadDraft(String id) => _read((s) => s.drafts.load(id));

  Future<DraftLookup> lookupDraft(String id) =>
      _read((s) => s.drafts.lookup(id));

  /// IDs of drafts this build cannot read (offer to discard them).
  Future<List<String>> unreadableDrafts() =>
      _read((s) => s.drafts.unreadableIds());

  /// Submits a stored draft under its stable command ID. [expectedRevision]
  /// is the ledger revision the user saw when confirming (as for [submit]):
  /// a newer ledger is a conflict to reload, never silently accepted. A
  /// retry after a crash still returns the saved receipt, because the
  /// receipt is looked up before the revision check. An entry draft with
  /// missing fields, pending pasted date text or a future date stays a
  /// draft and is not submitted.
  Future<CommandResult> submitDraft(
    String draftId, {
    required LedgerRevision expectedRevision,
  }) async {
    final session = _session;
    if (session == null) return const StorageUnavailable();
    final LedgerDraft? draft;
    final revision = expectedRevision;
    try {
      draft = await session.drafts.load(draftId);
    } on UnreadableDraft {
      return const ValidationFailed([
        FieldError('draftId', FieldErrorCode.invalidFormat),
      ]);
    } on Object {
      return const StorageUnavailable();
    }
    if (draft == null) {
      return const ValidationFailed([
        FieldError('draftId', FieldErrorCode.invalidLink),
      ]);
    }
    final LedgerCommand command;
    switch (draft.body) {
      case EntryDraftBody(:final draft, :final pendingDateText):
        if (pendingDateText != null) {
          return const NeedsReview([
            ReviewIssue(ReviewIssueCode.ambiguousDate),
          ]);
        }
        switch (templates.submitDraft(
          draft,
          expectedRevision: revision,
          today: _clock.today(),
        )) {
          case templates.DraftReady(command: final ready):
            command = ready;
          case templates.DraftNotReady(:final result):
            return result;
        }
      case CommandDraftBody(:final payload):
        command = LedgerCommand(
          id: draft.commandId,
          expectedRevision: revision,
          payload: payload,
        );
      case FormDraftBody():
        // Raw form text: its editor builds and submits a typed command.
        return const ValidationFailed([
          FieldError('draftId', FieldErrorCode.notAllowedForMode),
        ]);
    }
    // A newer save of the same draft is kept even when this content commits.
    return submit(
      command,
      draftId: draftId,
      draftUpdatedAtUtc: draft.updatedAtUtc,
    );
  }

  /// The active revision of [id] and its audit trail.
  Future<EntryLookup> loadEntry(OperationId id) async {
    final session = _session;
    if (session == null) return const EntryUnavailable();
    try {
      final s = await session.repository.readSnapshot(
        today: _clock.today(),
        recordedAtUtc: _clock.nowUtc(),
      );
      final active = s.context.tipOf(id);
      if (active == null) return const EntryNotFound();
      return EntryFound(
        revision: s.revision,
        active: active,
        history: auditTrail(id, s.context.revisions),
      );
    } on Object {
      return const EntryUnavailable();
    }
  }

  /// Revision-stamped overview with pending state. Cancelling the
  /// subscription never cancels a committed replay.
  /// A rebuild failure arrives as a sanitized `LedgerStorageFailure` error.
  Stream<OverviewState> watchOverview(OverviewQuery query) {
    final session = _session;
    if (session == null) {
      return Stream<OverviewState>.error(const LedgerStoreUnavailable());
    }
    return session.watch(query);
  }

  /// A page of history, or [HistoryUnavailable] (no error text) while the
  /// dataset is locked, unavailable or failing.
  Future<HistoryResult> queryHistory(
    HistoryFilter filter, {
    HistoryCursor? cursor,
    int pageSize = 50,
  }) async {
    final session = _session;
    if (session == null) return const HistoryUnavailable();
    try {
      return await session.queries.history(
        filter,
        cursor: cursor,
        pageSize: pageSize,
      );
    } on ArgumentError {
      rethrow;
    } on Object {
      return const HistoryUnavailable();
    }
  }

  /// What a correction or void would change, without writing. Submission
  /// re-validates against the then-current ledger (a newer revision is a
  /// conflict, so the preview is reloaded).
  Future<CorrectionPreview> previewCorrection(LedgerCommand command) async {
    final payload = command.payload;
    if (payload is! ReviseOperationPayload &&
        payload is! VoidOperationPayload) {
      throw ArgumentError.value(payload.kind, 'command', 'not a correction');
    }
    final s = await _read(
      (session) => session.repository.readSnapshot(
        today: _clock.today(),
        recordedAtUtc: _clock.nowUtc(),
      ),
    );
    if (command.expectedRevision != s.revision) {
      return CorrectionPreview(
        plan: const PlanRejected(Conflict(ConflictReason.staleRevision)),
        basedOn: s.revision,
        affectedDates: const [],
        affectedAccounts: const [],
        adjustmentChanges: const [],
        invalidatedSelections: const [],
        newIssues: const [],
        resolvedIssues: const [],
      );
    }
    return revisions.previewCorrection(
      command: command,
      context: s.context,
      selections: s.selections,
    );
  }

  /// What any command would change, without writing: affected accounts
  /// and dates, derived adjustments, selection changes (for example a
  /// transfer between accounts with different choices), review items and
  /// totals before and after. For a correction it equals
  /// [previewCorrection]. Submission re-validates; a newer ledger revision
  /// is a conflict, so reload the preview.
  Future<CorrectionPreview> previewSubmission(LedgerCommand command) async {
    final (receipt, s) = await _read(
      (session) async => (
        await session.repository.receiptFor(command.id),
        await session.repository.readSnapshot(
          today: _clock.today(),
          recordedAtUtc: _clock.nowUtc(),
        ),
      ),
    );
    // Receipt first, exactly like submit: a retry previews its saved
    // receipt, and a reused ID with another payload is a conflict.
    switch (preflight(
      command,
      existingReceipt: receipt,
      currentRevision: s.revision,
    )) {
      case RespondWith(:final result):
        return previewPlannedChange(
          plan: PlanRejected(result),
          basedOn: s.revision,
          context: s.context,
        );
      case ProceedWithCommand():
        break;
    }
    final context = s.context;
    switch (planLedgerCommand(
      command,
      s,
      currencies: _currencies,
      timeZoneId: _clock.timeZoneId,
    )) {
      case WriteRejected(:final result):
        return previewPlannedChange(
          plan: PlanRejected(result),
          basedOn: s.revision,
          context: context,
        );
      case WriteChanges(:final changes):
        final accounts = {
          ...context.accounts,
          for (final a in changes.accounts) a.account.id: a.account,
        };
        final selections = {
          for (final e in s.selections.entries) e.key: [...e.value],
        };
        for (final selection in changes.selections) {
          selections.putIfAbsent(selection.accountId, () => []).add(selection);
        }
        return previewPlannedChange(
          plan: PlannedRevisions(changes.revisions),
          basedOn: s.revision,
          context: context,
          afterLedger: LedgerContext(
            accounts: accounts.values,
            revisions: [...context.revisions, ...changes.revisions],
            today: context.today,
            recordedAtUtc: context.recordedAtUtc,
            groups: [...context.groups, ...changes.groups],
            aggregationRevisions: effectiveAggregationRevisions([
              ...s.aggregationHistory,
              ...changes.aggregationRevisions,
            ]),
          ),
          selections: s.selections,
          selectionsAfter: selections,
        );
    }
  }

  /// The balance a sale or observation of [accountId] on [effectiveDate]
  /// with [coverage] would cover (earlier history plus the same-day
  /// movements placed before it), computed exactly as the sale's
  /// `recordedPreSaleBalance` is checked, so the user can confirm it. Pass
  /// the pending command's ID as [pendingCommandId] so coverage issue
  /// subjects match the later submission. Nothing is written.
  Future<CoveredBalance> readCoveredBalance({
    required AccountId accountId,
    required EffectiveDate effectiveDate,
    ObservationCoverage? coverage,
    CommandId? pendingCommandId,
  }) async {
    final s = await _read(
      (session) => session.repository.readSnapshot(
        today: _clock.today(),
        recordedAtUtc: _clock.nowUtc(),
      ),
    );
    return coveredBalanceAt(
      context: s.context,
      accountId: accountId,
      effectiveDate: effectiveDate,
      coverage: coverage ?? ObservationCoverage(),
      operationId: OperationId(pendingCommandId?.value ?? 'pending'),
    );
  }

  /// Every revision of account [id] (renames, archive and restore, with
  /// reasons), oldest first; empty when unknown.
  Future<List<AccountRevisionView>> readAccountHistory(AccountId id) => _read(
    (session) async => [
      for (final r in await session.repository.accountHistory(id))
        AccountRevisionView(
          revision: r.revision,
          account: r.account,
          reason: r.reason,
          recordedAtUtc: r.recordedAtUtc,
        ),
    ],
  );

  Future<LedgerRevision> currentRevision() =>
      _read((s) => s.repository.currentRevision());

  // -------------------------------------------------------------------------
  // Read models bound to one ledger revision

  /// Accounts (with opening, ownership evidence, balance, governing
  /// selection) and aggregation groups (with the representation governing
  /// [asOf]), all read at one ledger revision.
  Future<LedgerView> readLedgerView({required CalendarDate asOf}) async {
    final s = await _read(
      (session) => session.repository.readSnapshot(
        today: _clock.today(),
        recordedAtUtc: _clock.nowUtc(),
      ),
    );
    final context = s.context;
    final replay = LedgerReplay.of(context);
    final touched = <AccountId>{
      for (final r in context.revisions) ...[
        for (final m in r.movements) m.accountId,
        ?r.observation?.accountId,
      ],
    };
    final groupOf = <AccountId, String>{
      for (final g in context.groups)
        for (final id in g.members) id: g.id,
    };
    final accounts = context.accounts.values.toList()
      ..sort((a, b) => a.id.value.compareTo(b.id.value));
    return LedgerView(
      revision: s.revision,
      asOf: asOf,
      accounts: [
        for (final a in accounts)
          () {
            final opening = context.current
                .where((r) => r.isActive && isOpeningOf(r, a.id))
                .firstOrNull;
            final history = s.selections[a.id] ?? const <SelectionRevision>[];
            final balance = replay.balanceAt(a.id, asOf);
            return AccountView(
              account: a,
              accountRevision: s.accountRevisions[a.id] ?? 1,
              hasConfirmedOperation: touched.contains(a.id),
              opening: opening,
              ownership: opening == null
                  ? null
                  : s.ownership[revisionKey(
                      opening.operationId.value,
                      opening.revision,
                    )],
              balance: balance,
              selectionHistory: history,
              governingSelection: governingSelection(
                history: history,
                asOf: asOf,
              ),
              selectionValue: evaluateSelection(
                history: history,
                balance: balance,
                asOf: asOf,
              ),
              groupId: groupOf[a.id],
            );
          }(),
      ],
      groups: [
        for (final g in context.groups)
          GroupView(
            group: g,
            active: activeAggregationRevision(
              g.id,
              context.aggregationRevisions,
              asOf,
            ),
            history:
                [
                  for (final r in s.aggregationHistory)
                    if (r.groupId == g.id) r,
                ]..sort((x, y) {
                  final byDate = x.effectiveDate.compareTo(y.effectiveDate);
                  return byDate != 0 ? byDate : x.id.compareTo(y.id);
                }),
          ),
      ],
      fxEvidence: () {
        final withTransfer = {
          for (final r in context.revisions) ?r.transfer?.suppliedRate?.id,
        };
        final replaces = {
          for (final e in s.rateReplacements.entries) e.value: e.key,
        };
        return [
          for (final r in s.suppliedRates)
            FxEvidenceView(
              evidence: r,
              withTransfer: withTransfer.contains(r.id),
              replaces: replaces[r.id],
              replacedBy: s.rateReplacements[r.id],
              retirementReason: s.rateRetirements[r.id],
            ),
        ];
      }(),
    );
  }

  /// The read-only history read model (004 T003): the confirmed ledger up
  /// to [asOf], read in one transaction and stamped with its ledger
  /// revision. A future [asOf] is rejected with [ArgumentError]. Nothing is
  /// written.
  Future<LedgerHistorySnapshot> readHistorySnapshot({
    required CalendarDate asOf,
  }) async {
    if (asOf.isAfter(_clock.today())) {
      throw ArgumentError.value(asOf, 'asOf', 'must not be in the future');
    }
    final (s, kinds) = await _read(
      (session) => session.queries.historyRows(
        today: _clock.today(),
        recordedAtUtc: _clock.nowUtc(),
      ),
    );
    return LedgerHistorySnapshot.fromLedger(
      revision: s.revision,
      asOf: asOf,
      context: s.context,
      selections: s.selections,
      suppliedRates: s.suppliedRates,
      rateReplacements: s.rateReplacements,
      rateRetirements: s.rateRetirements,
      commandKinds: kinds,
    );
  }

  /// One operation's current revision, audit chain, linked refunds or
  /// reversals and (for observations and sales) derived adjustment; null
  /// when [id] is unknown.
  Future<OperationView?> readOperation(OperationId id) async {
    final s = await _read(
      (session) => session.repository.readSnapshot(
        today: _clock.today(),
        recordedAtUtc: _clock.nowUtc(),
      ),
    );
    final active = s.context.tipOf(id);
    if (active == null) return null;
    return OperationView(
      revision: s.revision,
      active: active,
      history: auditTrail(id, s.context.revisions),
      dependents: [
        for (final r in s.context.current)
          if (r.isActive && r.linkedOperationId == id && r.operationId != id) r,
      ],
      adjustment: active.observation == null
          ? null
          : LedgerReplay.of(s.context).adjustmentFor(id),
      remainingReversible:
          remainingReversible(id, s.context) ??
          remainingTransferPrincipal(id, s.context),
      ownership: s.ownership[revisionKey(id.value, active.revision)],
    );
  }

  /// Readable drafts and the IDs of unreadable ones, in one call.
  Future<DraftListing> readDrafts() => _read(
    (session) async => DraftListing(
      await session.drafts.list(),
      await session.drafts.unreadableIds(),
    ),
  );

  /// Deletes a draft (readable or not). No ledger change.
  Future<LocalWriteResult> discardDraft(String id) => _write((session) async {
    await session.drafts.delete(id);
    return LocalWriteResult.saved;
  });

  // -------------------------------------------------------------------------
  // Local labels: categories, templates and occurrences (outside the ledger
  // revision; idempotent by ID; encrypted; one transaction each)

  /// Creates category [id] or renames it (the archived flag is kept).
  Future<LocalWriteResult> saveCategory({
    required String id,
    required String name,
  }) {
    final trimmed = name.trim();
    if (!isValidStableId(id) || trimmed.isEmpty) {
      return Future.value(LocalWriteResult.invalid);
    }
    return _write((session) async {
      await session.drafts.saveCategory(id, trimmed, _clock.nowUtc());
      return LocalWriteResult.saved;
    });
  }

  /// Archives (or restores) a category; history keeps its label.
  Future<LocalWriteResult> archiveCategory(String id, {bool archived = true}) =>
      _write(
        (session) async =>
            await session.drafts.archiveCategory(id, archived: archived)
            ? LocalWriteResult.saved
            : LocalWriteResult.invalid,
      );

  /// Every category label, active and archived (archived ones still label
  /// history).
  Future<List<CategoryLabel>> listCategories() =>
      _read((session) => session.drafts.listCategories());

  /// Creates or edits a template keyed by its ID. Invalid when its account
  /// or category does not exist.
  Future<LocalWriteResult> saveTemplate(templates.EntryTemplate template) =>
      _write(
        (session) async =>
            await session.drafts.saveTemplate(template, _clock.nowUtc())
            ? LocalWriteResult.saved
            : LocalWriteResult.invalid,
      );

  Future<LocalWriteResult> archiveTemplate(String id, {bool archived = true}) =>
      _write(
        (session) async =>
            await session.drafts.archiveTemplate(id, archived: archived)
            ? LocalWriteResult.saved
            : LocalWriteResult.invalid,
      );

  Future<TemplateListing> listTemplates() =>
      _read((session) => session.drafts.listTemplates());

  /// Occurrence IDs already drafted or dismissed.
  Future<Set<String>> handledOccurrenceIds() =>
      _read((session) => session.drafts.handledOccurrenceIds());

  /// Occurrences of active templates dated on or before [through] (default:
  /// today) that are neither drafted nor dismissed, oldest first.
  Future<List<templates.TemplateOccurrence>> dueTemplateOccurrences({
    CalendarDate? through,
  }) => _read((session) async {
    final handled = await session.drafts.handledOccurrenceIds();
    final listing = await session.drafts.listTemplates();
    final due =
        [
          for (final t in listing.templates)
            if (!t.archived)
              ...templates.dueOccurrences(
                t.template,
                through: through ?? _clock.today(),
                handled: handled,
              ),
        ]..sort((a, b) {
          final byDate = a.date.compareTo(b.date);
          return byDate != 0 ? byDate : a.id.compareTo(b.id);
        });
    return due;
  });

  /// Never offers [occurrenceId] (`<templateId>@<YYYY-MM-DD>`) again.
  Future<LocalWriteResult> dismissOccurrence(String occurrenceId) => _write(
    (session) async =>
        await session.drafts.dismissOccurrence(occurrenceId, _clock.nowUtc())
        ? LocalWriteResult.saved
        : LocalWriteResult.invalid,
  );

  /// Creates and saves the draft for one due occurrence of an active
  /// template, with its template and occurrence IDs set, and records the
  /// occurrence as drafted, atomically. Nothing is posted.
  Future<OccurrenceDraftResult> draftFromOccurrence(String occurrenceId) async {
    final session = _session;
    if (session == null) return const OccurrenceStorageUnavailable();
    final at = occurrenceId.lastIndexOf('@');
    final date = at <= 0
        ? null
        : CalendarDate.tryParseIso(occurrenceId.substring(at + 1));
    if (date == null) return const OccurrenceInvalid();
    final templateId = occurrenceId.substring(0, at);
    try {
      final listing = await session.drafts.listTemplates();
      final view = listing.templates
          .where((t) => t.template.id == templateId && !t.archived)
          .firstOrNull;
      if (view == null) return const OccurrenceInvalid();
      final occurrence = templates
          .dueOccurrences(view.template, through: date)
          .where((o) => o.id == occurrenceId)
          .firstOrNull;
      if (occurrence == null) return const OccurrenceInvalid();
      final id = _ids.newId();
      final now = _clock.nowUtc();
      final entry = templates.draftFromOccurrence(
        view.template,
        occurrence,
        id: id,
        commandId: CommandId(_ids.newId()),
        timeZoneId: _clock.timeZoneId,
      );
      final draft = LedgerDraft(
        id: id,
        commandId: entry.commandId,
        body: EntryDraftBody(entry),
        createdAtUtc: now,
        updatedAtUtc: now,
      );
      return await session.drafts.saveOccurrenceDraft(draft, now)
          ? OccurrenceDrafted(draft)
          : const OccurrenceAlreadyHandled();
    } on Object {
      return const OccurrenceStorageUnavailable();
    }
  }

  // -------------------------------------------------------------------------
  // Allowlisted local settings (encrypted database only)

  Future<String?> readSetting(LocalSetting key) =>
      _read((session) => session.drafts.readSetting(key));

  /// Writes an allowlisted setting after validating its value: language
  /// `en`, `th` or `system` (follow the device; stored explicitly so
  /// [readSetting] returns it); a supported display currency code; account
  /// and category IDs in the stable-ID shape.
  Future<LocalWriteResult> writeSetting(LocalSetting key, String value) {
    final valid = switch (key) {
      LocalSetting.language => const {'en', 'th', 'system'}.contains(value),
      LocalSetting.displayCurrency => _currencies.lookup(value) != null,
      LocalSetting.lastAccountId ||
      LocalSetting.lastCategoryId => isValidStableId(value),
    };
    if (!valid) return Future.value(LocalWriteResult.invalid);
    return _write((session) async {
      await session.drafts.writeSetting(key, value);
      return LocalWriteResult.saved;
    });
  }

  Future<LocalWriteResult> _write(
    Future<LocalWriteResult> Function(LedgerSession session) write,
  ) async {
    final session = _session;
    if (session == null) return LocalWriteResult.storageUnavailable;
    try {
      return await write(session);
    } on ArgumentError {
      return LocalWriteResult.invalid;
    } on Object {
      return LocalWriteResult.storageUnavailable;
    }
  }
}
