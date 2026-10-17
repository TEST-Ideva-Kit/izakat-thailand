/// Shared, immutable ledger domain models. Pure Dart: no Flutter, database or
/// network dependency.
library;

import '../../../core/money/money.dart';
import '../../../core/money/rate_evidence.dart';
import '../../../core/time/effective_date.dart';

final RegExp _stableId = RegExp(r'^[A-Za-z0-9_-]{1,64}$');

/// True for an opaque, locally generated identifier token.
bool isValidStableId(String value) => _stableId.hasMatch(value);

/// Logical account identity.
extension type const AccountId(String value) {}

/// Logical operation identity; survives corrections.
extension type const OperationId(String value) {}

/// Stable command identity shared by retries of the same submission.
extension type const CommandId(String value) {}

/// Monotonic dataset revision used for optimistic concurrency.
final class LedgerRevision implements Comparable<LedgerRevision> {
  const LedgerRevision._(this.value);

  factory LedgerRevision(int value) {
    if (value < 0) {
      throw ArgumentError.value(value, 'value', 'must be nonnegative');
    }
    return LedgerRevision._(value);
  }

  static const LedgerRevision initial = LedgerRevision._(0);

  final int value;

  LedgerRevision next() => LedgerRevision._(value + 1);

  @override
  int compareTo(LedgerRevision other) => value.compareTo(other.value);

  @override
  bool operator ==(Object other) =>
      other is LedgerRevision && other.value == value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => 'r$value';
}

/// Explicit command variants accepted by the ledger service.
enum OperationKind {
  createAccount,
  updateAccount,
  archiveAccount,
  recordOpening,
  postIncome,
  postExpense,
  postRefund,
  postReversal,
  transfer,
  resolveTransfer,
  confirmObservation,
  confirmSelection,
  confirmOwnership,
  configureAggregation,
  switchAggregation,
  reviseOperation,
  voidOperation,

  /// A full or partial investment sale: valuation, transfer and fee bundle.
  recordSale,

  /// Manually supplied, dated FX evidence (no transfer), or its replacement.
  recordFxEvidence,

  /// A dated owned-amount adjustment after an ownership change.
  adjustOwnership,

  /// Corrects a representation switch's reconciliation and its posting.
  reviseRepresentation,

  /// Retires standalone FX evidence without a replacement.
  retireFxEvidence,
}

/// Explicit financial entry type; never inferred from an amount's sign.
enum EntryType {
  opening,
  income,
  expense,
  transfer,
  refund,
  reversal,
  valuation,
  reconciliation,
  ownershipAdjustment,
}

/// Role of one signed account movement within an operation revision.
enum MovementRole {
  principal,
  fee,
  adjustment,
  opening,
  income,
  expense,
  refund,
  reversal,
}

/// A confirmed revision is active; a void is an auditable revision too.
enum RecordState { confirmed, voided }

/// How the entry's content was supplied. `slip` is a confirmed capture-inbox
/// candidate (005); it needs schema v3.
enum EntrySource { manual, template, pasted, slip }

/// One signed effect on an owned account.
final class Movement {
  const Movement({
    required this.accountId,
    required this.amount,
    required this.role,
  });

  final AccountId accountId;
  final Money amount;
  final MovementRole role;

  @override
  bool operator ==(Object other) =>
      other is Movement &&
      other.accountId == accountId &&
      other.amount == amount &&
      other.role == role;

  @override
  int get hashCode => Object.hash(accountId, amount, role);
}

/// One side of an own-account transfer.
sealed class TransferEndpoint {
  const TransferEndpoint();
}

/// An owned account tracked in this ledger.
final class TrackedEndpoint extends TransferEndpoint {
  const TrackedEndpoint(this.accountId);

  final AccountId accountId;

  @override
  bool operator ==(Object other) =>
      other is TrackedEndpoint && other.accountId == accountId;

  @override
  int get hashCode => accountId.hashCode;
}

/// An owned account not (yet) tracked; the transfer is incomplete until the
/// same operation is revised to link it.
final class UntrackedEndpoint extends TransferEndpoint {
  const UntrackedEndpoint(this.label);

  final String label;

  @override
  bool operator ==(Object other) =>
      other is UntrackedEndpoint && other.label == label;

  @override
  int get hashCode => label.hashCode;
}

enum SaleKind { full, partial }

/// Evidence confirmed with an investment sale. Gain is a valuation
/// adjustment, never cash income; units, cost basis and prices are not
/// recorded or guessed.
final class SaleEvidence {
  const SaleEvidence({
    required this.kind,
    required this.recordedPreSaleBalance,
    required this.removedValue,
    required this.grossProceeds,
    required this.feeConfirmed,
    this.netProceeds,
  });

  final SaleKind kind;

  /// The ledger balance the user saw and confirmed before the sale.
  final Money recordedPreSaleBalance;

  /// Recorded value of the sold portion; the whole balance for a full sale.
  final Money removedValue;

  /// Gross proceeds in the investment currency.
  final Money grossProceeds;

  /// Net proceeds when entered net; gross was then derived with a confirmed
  /// fee.
  final Money? netProceeds;
  final bool feeConfirmed;
}

/// Evidence of one own-account transfer. Both amounts are authoritative
/// positive magnitudes; for unlike currencies the exact implied rate is
/// [impliedRate] (source currency per one destination unit).
final class TransferDetails {
  const TransferDetails({
    required this.source,
    required this.destination,
    required this.sourceAmount,
    required this.destinationAmount,
    this.impliedRate,
    this.suppliedRate,
    this.fee,
    this.feeAccountId,
    this.sale,
  });

  final TransferEndpoint source;
  final TransferEndpoint destination;
  final Money sourceAmount;
  final Money destinationAmount;
  final FxRate? impliedRate;

  /// A separately supplied manual rate, kept only as evidence.
  final RateEvidence? suppliedRate;
  final Money? fee;
  final AccountId? feeAccountId;

  /// Present when this transfer moves sale proceeds out of an investment.
  final SaleEvidence? sale;

  /// False while one side is an untracked owned account.
  bool get isComplete =>
      source is TrackedEndpoint && destination is TrackedEndpoint;

  TransferDetails copyWith({
    TransferEndpoint? source,
    TransferEndpoint? destination,
    Money? sourceAmount,
    Money? destinationAmount,
    FxRate? impliedRate,
  }) => TransferDetails(
    source: source ?? this.source,
    destination: destination ?? this.destination,
    sourceAmount: sourceAmount ?? this.sourceAmount,
    destinationAmount: destinationAmount ?? this.destinationAmount,
    impliedRate: impliedRate ?? this.impliedRate,
    suppliedRate: suppliedRate,
    fee: fee,
    feeAccountId: feeAccountId,
    sale: sale,
  );
}

enum ObservationKind { valuation, reconciliation }

/// Which same-day movements an observed total includes. Movements dated
/// earlier are always covered and later ones never are; only same-day items
/// whose order is not known from confirmed instants need listing here.
final class ObservationCoverage {
  ObservationCoverage({
    List<OperationId> included = const [],
    List<OperationId> excluded = const [],
    this.priorObservation,
  }) : included = List.unmodifiable(included),
       excluded = List.unmodifiable(excluded);

  /// Same-day operations that happened before and are part of the total.
  final List<OperationId> included;

  /// Same-day operations that happened after the observed total.
  final List<OperationId> excluded;

  /// An earlier same-day observation of the same account, when one exists.
  final OperationId? priorObservation;
}

/// A confirmed absolute owned value at a point in time. The target is not
/// money moving; its adjustment is derived from the covered history.
final class ObservationDetails {
  const ObservationDetails({
    required this.accountId,
    required this.target,
    required this.kind,
    required this.coverage,
  });

  final AccountId accountId;
  final Money target;
  final ObservationKind kind;
  final ObservationCoverage coverage;
}

/// One immutable revision of a logical operation.
///
/// [recordedAtUtc] is audit metadata and never transaction chronology.
final class OperationRevision {
  OperationRevision({
    required this.operationId,
    required this.revision,
    required this.commandId,
    required this.type,
    required this.state,
    required this.effectiveDate,
    required List<Movement> movements,
    required this.source,
    required this.recordedAtUtc,
    this.parentRevision,
    this.categoryId,
    this.note,
    this.reason,
    this.linkedOperationId,
    this.offsetsEntryType,
    this.transfer,
    this.observation,
    this.openingCoverage,
    this.adjustmentBasis,
  }) : movements = List.unmodifiable(movements) {
    if (revision < 1) {
      throw ArgumentError.value(revision, 'revision', 'must be at least 1');
    }
    if (parentRevision != null && parentRevision! >= revision) {
      throw ArgumentError.value(parentRevision, 'parentRevision');
    }
  }

  final OperationId operationId;
  final int revision;
  final int? parentRevision;
  final CommandId commandId;
  final EntryType type;
  final RecordState state;
  final EffectiveDate effectiveDate;
  final List<Movement> movements;
  final EntrySource source;
  final String? categoryId;
  final String? note;
  final String? reason;
  final DateTime recordedAtUtc;

  /// The original operation a refund or reversal offsets, when known.
  final OperationId? linkedOperationId;

  /// The user's explicit classification of an unlinked refund: the entry
  /// type it offsets. Never inferred from the amount's sign.
  final EntryType? offsetsEntryType;

  /// Endpoints, amounts and FX evidence of a transfer or its reversal.
  final TransferDetails? transfer;

  /// The absolute observed value this revision confirms, if any. Movements
  /// of the same revision happen after its observation.
  final ObservationDetails? observation;

  /// For an opening value: which same-day movements of unknown order it
  /// already includes (happened before it) or excludes (happened after).
  final ObservationCoverage? openingCoverage;

  /// For an ownership adjustment: the owned balance at the close of its
  /// date, without it, that the user confirmed. When replay later finds a
  /// different basis (a backdated correction), the adjustment is flagged
  /// `ownershipBasisChanged` until it is corrected.
  final Money? adjustmentBasis;

  bool get isActive => state == RecordState.confirmed;

  /// Token identifying this exact revision, e.g. for selection fingerprints.
  String get revisionToken => '${operationId.value}@$revision';

  /// A new immutable revision derived from this one. This revision is never
  /// modified; the successor's parent is this revision.
  OperationRevision successor({
    required CommandId commandId,
    required DateTime recordedAtUtc,
    required String reason,
    RecordState? state,
    EntryType? type,
    EffectiveDate? effectiveDate,
    List<Movement>? movements,
    EntrySource? source,
    TransferDetails? transfer,
    ObservationDetails? observation,
    ObservationCoverage? openingCoverage,
  }) => OperationRevision(
    operationId: operationId,
    revision: revision + 1,
    parentRevision: revision,
    commandId: commandId,
    type: type ?? this.type,
    state: state ?? this.state,
    effectiveDate: effectiveDate ?? this.effectiveDate,
    movements: movements ?? this.movements,
    source: source ?? this.source,
    recordedAtUtc: recordedAtUtc,
    categoryId: categoryId,
    note: note,
    reason: reason,
    linkedOperationId: linkedOperationId,
    offsetsEntryType: offsetsEntryType,
    transfer: transfer ?? this.transfer,
    observation: observation ?? this.observation,
    openingCoverage: openingCoverage ?? this.openingCoverage,
    adjustmentBasis: adjustmentBasis,
  );
}

/// The current revision of every logical operation: the highest revision
/// number per operation, sorted by operation ID. Superseded revisions stay in
/// history but never count twice. Throws [ArgumentError] when one operation
/// has two different records under the same revision number.
List<OperationRevision> currentRevisions(Iterable<OperationRevision> history) {
  final tips = <OperationId, OperationRevision>{};
  for (final candidate in history) {
    final existing = tips[candidate.operationId];
    if (existing == null || candidate.revision > existing.revision) {
      tips[candidate.operationId] = candidate;
    } else if (candidate.revision == existing.revision &&
        !identical(candidate, existing) &&
        candidate.commandId != existing.commandId) {
      throw ArgumentError.value(candidate.revisionToken, 'history');
    }
  }
  return tips.values.toList()
    ..sort((a, b) => a.operationId.value.compareTo(b.operationId.value));
}

/// Whether a movement dated [movement] certainly happened before an opening
/// value dated [opening]: an earlier local date, or a known earlier instant
/// on the same date. Everything before an opening is already part of it.
bool isBeforeOpening(EffectiveDate movement, EffectiveDate opening) {
  if (movement.date.isBefore(opening.date)) return true;
  return movement.date == opening.date &&
      compareChronology(movement, opening) == ChronologyRelation.before;
}

/// Order of an operation relative to an opening value.
enum OpeningOrder {
  /// Already included in the opening value; never counted again.
  before,

  /// Counted on top of the opening value.
  after,

  /// Same day, order unknown, or coverage contradicting known chronology:
  /// needs explicit coverage before balances can be known.
  unknown,
}

/// Orders operation [id] dated [date] against [opening]. Like an
/// observation, an opening needs explicit coverage for same-day movements
/// whose order is not known from confirmed instants.
OpeningOrder openingOrder(
  OperationId id,
  EffectiveDate date,
  OperationRevision opening,
) {
  if (id == opening.operationId) return OpeningOrder.after;
  final OpeningOrder natural;
  if (date.date.isBefore(opening.effectiveDate.date)) {
    natural = OpeningOrder.before;
  } else if (date.date.isAfter(opening.effectiveDate.date)) {
    natural = OpeningOrder.after;
  } else {
    natural = switch (compareChronology(date, opening.effectiveDate)) {
      ChronologyRelation.before => OpeningOrder.before,
      ChronologyRelation.after => OpeningOrder.after,
      _ => OpeningOrder.unknown,
    };
  }
  final coverage = opening.openingCoverage;
  if (coverage != null) {
    if (coverage.included.contains(id)) {
      return natural == OpeningOrder.after
          ? OpeningOrder.unknown
          : OpeningOrder.before;
    }
    if (coverage.excluded.contains(id)) {
      return natural == OpeningOrder.before
          ? OpeningOrder.unknown
          : OpeningOrder.after;
    }
  }
  return natural;
}

/// Whether [revision] confirms an opening value of [accountId].
bool isOpeningOf(OperationRevision revision, AccountId accountId) => revision
    .movements
    .any((m) => m.accountId == accountId && m.role == MovementRole.opening);

/// Stable display order for operations: effective date, known instant, then
/// operation ID. Never uses recorded-at time.
int compareOperationsForDisplay(OperationRevision a, OperationRevision b) =>
    compareForDisplay(
      a.effectiveDate,
      a.operationId.value,
      b.effectiveDate,
      b.operationId.value,
    );

/// Stable codes for items needing user review; localized by the UI.
enum ReviewIssueCode {
  ambiguousDate,
  futureDate,
  unknownBalance,
  missingSelection,
  undecidedSelection,
  staleSelection,
  conflictingSelection,
  missingFx,
  conflictingFx,
  conflictingMembership,
  representationNotChosen,
  representationSwitchUnreconciled,
  representationCurrencyMismatch,
  conflictingRepresentation,
  inactiveRepresentation,
  cashFlowClassificationPending,
  amountOverflow,

  /// A transfer with an untracked owned endpoint: whole wealth incomplete.
  incompleteTransfer,

  /// Linking an untracked endpoint lacks opening or observation evidence.
  transferResolutionPending,

  /// The linked account's opening already includes the transfer.
  rebaseConfirmationRequired,

  /// The change would leave a known negative asset balance.
  negativeBalance,

  /// Valid only under an unconfirmed same-day order; needs review.
  chronologyUncertain,

  /// Same-day movements an observation neither includes nor excludes.
  unresolvedCoverage,

  /// Coverage choices form a cycle of before/after claims.
  coverageCycle,

  /// Coverage contradicts known dates or instants.
  coverageContradiction,

  /// Net-only proceeds need an explicitly confirmed fee to derive gross.
  feeConfirmationRequired,

  /// A partial sale needs the recorded value of the portion removed.
  missingRemovedValue,

  /// Linked refunds or reversals would no longer fit their original.
  dependentRecords,

  /// A movement dated before the account's opening value, which already
  /// includes everything earlier.
  beforeOpening,

  /// An account has more than one active opening value.
  conflictingOpening,

  /// An ownership adjustment's confirmed basis balance no longer matches
  /// the ledger (for example after a backdated correction); subjects are
  /// the adjustment and account IDs. Correct the adjustment to resolve it.
  ownershipBasisChanged,
}

/// A review item with the opaque IDs of the records it concerns.
final class ReviewIssue {
  const ReviewIssue(this.code, [this.subjects = const []]);

  final ReviewIssueCode code;
  final List<String> subjects;

  @override
  bool operator ==(Object other) =>
      other is ReviewIssue &&
      other.code == code &&
      _sameList(other.subjects, subjects);

  @override
  int get hashCode => Object.hash(code, Object.hashAll(subjects));

  @override
  String toString() => 'ReviewIssue(${code.name}, $subjects)';
}

bool _sameList(List<String> a, List<String> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// Stable validation codes; localized by the UI.
enum FieldErrorCode {
  required,
  invalidFormat,
  invalidDate,
  invalidStableId,
  excessPrecision,
  overflow,
  currencyMismatch,
  unsupportedCurrency,
  unsupportedAccountType,
  notAllowedForAccountType,
  currencyImmutable,
  mustBePositive,
  mustBeNonNegative,
  exceedsOwnedBalance,
  notAllowedForMode,
  invalidShare,
  unknownBalance,
  noChange,
  invalidGroup,
  invalidAdjustment,
  unknownAccount,
  invalidLink,
  exceedsRemaining,
  beforeOriginal,
  invalidRecurrence,
  sameAccount,
  principalMismatch,
  invalidEndpoint,
  doesNotMatchLedger,
  alreadyVoided,

  /// The account already has an active opening; use an ownership
  /// adjustment or an observation instead.
  openingExists,
}

final class FieldError {
  const FieldError(this.field, this.code);

  final String field;
  final FieldErrorCode code;

  @override
  bool operator ==(Object other) =>
      other is FieldError && other.field == field && other.code == code;

  @override
  int get hashCode => Object.hash(field, code);

  @override
  String toString() => 'FieldError($field, ${code.name})';
}

/// Maps a money error to a field validation code.
FieldErrorCode fieldErrorFromMoney(MoneyErrorCode code) => switch (code) {
  MoneyErrorCode.invalidFormat => FieldErrorCode.invalidFormat,
  MoneyErrorCode.excessPrecision => FieldErrorCode.excessPrecision,
  MoneyErrorCode.overflow => FieldErrorCode.overflow,
  MoneyErrorCode.currencyMismatch => FieldErrorCode.currencyMismatch,
  MoneyErrorCode.nonPositiveRate => FieldErrorCode.mustBePositive,
  MoneyErrorCode.zeroDenominator => FieldErrorCode.invalidFormat,
};

/// A validated domain value or the field errors preventing it.
sealed class Validated<T> {
  const Validated();
}

final class Valid<T> extends Validated<T> {
  const Valid(this.value);

  final T value;
}

final class Invalid<T> extends Validated<T> {
  const Invalid(this.errors);

  final List<FieldError> errors;

  @override
  String toString() => 'Invalid($errors)';
}
