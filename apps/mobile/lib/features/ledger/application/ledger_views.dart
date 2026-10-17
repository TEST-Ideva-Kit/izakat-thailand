/// Immutable, revision-bound read models returned by `LedgerService`.
///
/// Every value comes from one consistent snapshot of the confirmed ledger
/// at [LedgerView.revision]; nothing mixes revisions. Views carry domain
/// values (accounts, revisions, selections) unchanged, so presentation code
/// never touches the repository, SQL or keys. No Flutter import.
library;

import '../../../core/money/money.dart';
import '../../../core/money/rate_evidence.dart';
import '../../../core/time/effective_date.dart';
import '../data/draft_repository.dart';
import '../domain/accounts.dart';
import '../domain/aggregation.dart';
import '../domain/ledger_models.dart';
import '../domain/replay.dart';
import '../domain/selections.dart';

/// The ledger's metadata and balances as of one date, at one revision.
final class LedgerView {
  LedgerView({
    required this.revision,
    required this.asOf,
    required List<AccountView> accounts,
    required List<GroupView> groups,
    List<FxEvidenceView> fxEvidence = const [],
  }) : accounts = List.unmodifiable(accounts),
       groups = List.unmodifiable(groups),
       fxEvidence = List.unmodifiable(fxEvidence),
       _byId = {for (final a in accounts) a.account.id: a};

  /// The ledger revision every field was read at. Submit commands with it
  /// as their expected revision.
  final LedgerRevision revision;
  final CalendarDate asOf;

  /// Every account (archived included), ordered by ID.
  final List<AccountView> accounts;

  /// Every aggregation group, ordered by ID.
  final List<GroupView> groups;

  /// Every user-supplied FX evidence record (standalone or stored with a
  /// transfer), ordered by ID, replaced ones included for audit. Rates
  /// implied by transfers are on the transfer itself.
  final List<FxEvidenceView> fxEvidence;
  final Map<AccountId, AccountView> _byId;

  AccountView? account(AccountId id) => _byId[id];

  /// Accounts offered for routine entry (not archived).
  List<AccountView> get routineAccounts => [
    for (final a in accounts)
      if (!a.account.archived) a,
  ];
}

/// One account as of [LedgerView.asOf].
final class AccountView {
  AccountView({
    required this.account,
    required this.accountRevision,
    required this.hasConfirmedOperation,
    required this.balance,
    required List<SelectionRevision> selectionHistory,
    required this.governingSelection,
    required this.selectionValue,
    this.opening,
    this.ownership,
    this.groupId,
  }) : selectionHistory = List.unmodifiable(selectionHistory);

  /// Type, currency, name, archived flag, and the optional investment
  /// subtype and ticker label (user descriptions; never verified).
  final Account account;

  /// The account revision to pass as `baseRevision` when editing it.
  final int accountRevision;

  /// True once any revision moved money on (or observed) the account; its
  /// currency is then immutable.
  final bool hasConfirmedOperation;

  /// The active opening value, if any.
  final OperationRevision? opening;

  /// Whole-value and share evidence the opening was derived from, if any.
  final OwnershipEvidence? ownership;

  /// Owned balance at the close of [LedgerView.asOf]; unknown is never 0.
  final AccountBalance balance;

  /// Every selection revision of the account, ordered by ID.
  final List<SelectionRevision> selectionHistory;

  /// The selection revision governing [LedgerView.asOf], or null when none
  /// applies or same-date choices conflict (see [selectionValue]).
  final SelectionRevision? governingSelection;

  /// What the selection contributes as of the date (selected, excluded,
  /// undecided, stale, unknown balance, none or conflicting).
  final SelectionValue selectionValue;

  /// The aggregation group the account belongs to, if any.
  final String? groupId;

  /// The opening amount, when an opening exists.
  Money? get openingAmount => opening?.movements
      .where((m) => m.role == MovementRole.opening)
      .firstOrNull
      ?.amount;
}

/// One portfolio group and its representation history.
final class GroupView {
  GroupView({
    required this.group,
    required List<AggregationRevision> history,
    this.active,
  }) : history = List.unmodifiable(history);

  final AggregationGroup group;

  /// The representation revision governing [LedgerView.asOf], or null
  /// before any choice.
  final AggregationRevision? active;

  /// Every representation choice of the group by effective date (then
  /// ID), including choices superseded by a correction (see
  /// `AggregationRevision.supersedesRevisionId`).
  final List<AggregationRevision> history;
}

/// One operation with everything a detail or correction screen needs.
final class OperationView {
  OperationView({
    required this.revision,
    required this.active,
    required List<OperationRevision> history,
    required List<OperationRevision> dependents,
    this.adjustment,
    this.remainingReversible,
    this.ownership,
  }) : history = List.unmodifiable(history),
       dependents = List.unmodifiable(dependents);

  /// The ledger revision this was read at.
  final LedgerRevision revision;

  /// The current revision (possibly a void). Use `active.revision` as the
  /// `baseRevision` of a correction or void.
  final OperationRevision active;

  /// The audit chain, oldest first: original and every correction/void,
  /// each with its reason and recorded-at time.
  final List<OperationRevision> history;

  /// Active refunds and reversals linked to this operation (void or adjust
  /// them first; see `dependentRecords`).
  final List<OperationRevision> dependents;

  /// For an observation or a sale: the adjustment derived from the covered
  /// history (target unchanged, delta recomputed after corrections).
  final DerivedAdjustment? adjustment;

  /// What linked refunds/reversals may still offset: for an active income
  /// or expense, its amount minus active linked offsets; for an active
  /// own-account transfer, its principal (destination currency) minus
  /// active linked reversals. Null when not applicable or unknown (for
  /// example an offset in another currency); never a guessed zero.
  final Money? remainingReversible;

  /// Whole-value and share evidence recorded with the active revision (an
  /// ownership-derived opening or an ownership adjustment), if any.
  final OwnershipEvidence? ownership;

  /// Transfer endpoints, amounts, FX evidence, fee and sale evidence.
  TransferDetails? get transfer => active.transfer;

  /// Observed target and coverage.
  ObservationDetails? get observation => active.observation;

  SaleEvidence? get sale => active.transfer?.sale;
}

/// One user-supplied, dated FX evidence record.
final class FxEvidenceView {
  const FxEvidenceView({
    required this.evidence,
    required this.withTransfer,
    this.replaces,
    this.replacedBy,
    this.retirementReason,
  });

  final RateEvidence evidence;

  /// True when it was supplied with a transfer (change it by revising the
  /// transfer); false for standalone evidence.
  final bool withTransfer;

  /// The earlier standalone evidence this record replaced.
  final String? replaces;

  /// The record that replaced this one; a replaced rate is kept for audit
  /// but no longer used for reporting conversions.
  final String? replacedBy;

  /// Set when the record was retired without replacement; it is kept for
  /// audit but no longer used for reporting.
  final String? retirementReason;

  bool get retired => retirementReason != null;

  bool get usedForReporting => replacedBy == null && !retired;
}

/// One revision of an account definition (name, type, currency, archive
/// flag, subtype and ticker label), with its reason and audit time.
final class AccountRevisionView {
  const AccountRevisionView({
    required this.revision,
    required this.account,
    required this.recordedAtUtc,
    this.reason,
  });

  final int revision;
  final Account account;

  /// Required for every change after creation.
  final String? reason;

  /// Audit metadata only; never transaction chronology.
  final DateTime recordedAtUtc;
}

/// Readable drafts plus the IDs of drafts this build cannot read (offer
/// to discard them with `LedgerService.discardDraft`).
final class DraftListing {
  DraftListing(List<LedgerDraft> drafts, List<String> unreadableIds)
    : drafts = List.unmodifiable(drafts),
      unreadableIds = List.unmodifiable(unreadableIds);

  final List<LedgerDraft> drafts;
  final List<String> unreadableIds;
}

/// Outcome of a local (non-ledger) write: categories, templates,
/// occurrences, drafts and settings. None changes the ledger revision.
enum LocalWriteResult {
  saved,

  /// Rejected: invalid value, unknown ID or a reference that does not exist.
  invalid,
  storageUnavailable,
}

/// Outcome of creating a draft from a template occurrence.
sealed class OccurrenceDraftResult {
  const OccurrenceDraftResult();
}

final class OccurrenceDrafted extends OccurrenceDraftResult {
  const OccurrenceDrafted(this.draft);

  final LedgerDraft draft;
}

/// Already drafted or dismissed; nothing was created.
final class OccurrenceAlreadyHandled extends OccurrenceDraftResult {
  const OccurrenceAlreadyHandled();
}

/// The occurrence ID or its template is invalid, archived or unknown.
final class OccurrenceInvalid extends OccurrenceDraftResult {
  const OccurrenceInvalid();
}

final class OccurrenceStorageUnavailable extends OccurrenceDraftResult {
  const OccurrenceStorageUnavailable();
}
