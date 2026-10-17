/// Ledger commands, receipts and typed results.
///
/// A command carries a stable ID shared by retries, the ledger revision the
/// user saw, and a typed payload. Results are explicit; there is never a
/// partial success. Pure Dart: no Flutter, database or network dependency.
library;

import '../../../core/money/currency_registry.dart';
import '../../../core/money/money.dart';
import '../../../core/time/effective_date.dart';
import 'accounts.dart';
import 'aggregation.dart';
import 'ledger_models.dart';

/// A value with a deterministic field list for canonical encoding.
abstract interface class Canonical {
  List<Object?> get canonicalFields;
}

/// Typed payload of one command variant. Each feature defines its payloads.
abstract base class CommandPayload implements Canonical {
  const CommandPayload();

  OperationKind get kind;
}

/// Deterministic, length-prefixed encoding used as the payload digest.
///
/// Supports null, bool, int, BigInt, String, enums, money/time primitives,
/// lists and [Canonical] values. Anything else, including `double` and
/// [DateTime], is rejected so a digest cannot depend on lossy values.
String canonicalEncode(Object? value) {
  final buffer = StringBuffer();
  _encode(value, buffer);
  return buffer.toString();
}

void _str(String value, StringBuffer out) =>
    out.write('s${value.length}:$value');

void _encode(Object? value, StringBuffer out) {
  switch (value) {
    case null:
      out.write('n;');
    case bool():
      out.write(value ? 't;' : 'f;');
    case int():
      out.write('i$value;');
    case BigInt():
      out.write('b$value;');
    case String():
      _str(value, out);
    case Enum():
      out.write('e');
      _str(value.name, out);
    case Currency():
      out.write('c${value.code}:${value.minorDigits};');
    case Money():
      out.write('m${value.currency.code}:${value.currency.minorDigits}:');
      out.write('${value.minorUnits};');
    case Ratio():
      out.write('r${value.numerator}/${value.denominator};');
    case CalendarDate():
      out.write('d${value.toIso()};');
    case LocalTime():
      out.write('h${value.hour}:${value.minute}:${value.second};');
    case DateInterpretation():
      _encodeList(
        [value.calendar, value.order, value.originalText],
        out,
        tag: 'p',
      );
    case EffectiveDate():
      _encodeList(
        [
          value.date,
          value.timeZoneId,
          value.source,
          value.precision,
          value.localTime,
          value.utcOffsetMinutes,
          value.interpretation,
        ],
        out,
        tag: 'x',
      );
    case List<Object?>():
      _encodeList(value, out, tag: 'l');
    case Canonical():
      _encodeList(value.canonicalFields, out, tag: 'o');
    default:
      throw ArgumentError.value(
        value.runtimeType,
        'value',
        'not canonically encodable',
      );
  }
}

void _encodeList(List<Object?> items, StringBuffer out, {required String tag}) {
  out.write('$tag${items.length}[');
  for (final item in items) {
    _encode(item, out);
  }
  out.write(']');
}

/// One user submission.
final class LedgerCommand {
  const LedgerCommand({
    required this.id,
    required this.expectedRevision,
    required this.payload,
  });

  final CommandId id;
  final LedgerRevision expectedRevision;
  final CommandPayload payload;

  /// Canonical payload identity used to recognize retries; the expected
  /// revision is excluded so a retry after a revision change still matches.
  String get payloadDigest => canonicalEncode([payload.kind, payload]);
}

/// Durable proof that a command committed.
final class CommandReceipt {
  CommandReceipt({
    required this.commandId,
    required this.payloadDigest,
    required List<OperationId> operationIds,
    required this.resultingRevision,
  }) : operationIds = List.unmodifiable(operationIds);

  final CommandId commandId;
  final String payloadDigest;
  final List<OperationId> operationIds;
  final LedgerRevision resultingRevision;
}

/// Outcome of a submission; never a partial success.
sealed class CommandResult {
  const CommandResult();
}

final class Committed extends CommandResult {
  const Committed(this.receipt);

  final CommandReceipt receipt;
}

/// A retry of an already committed command; returns the original receipt.
final class AlreadyCommitted extends CommandResult {
  const AlreadyCommitted(this.receipt);

  final CommandReceipt receipt;
}

/// Not posted; the user must resolve the listed items (stays a draft).
final class NeedsReview extends CommandResult {
  const NeedsReview(this.issues);

  final List<ReviewIssue> issues;
}

final class ValidationFailed extends CommandResult {
  const ValidationFailed(this.errors);

  final List<FieldError> errors;
}

enum ConflictReason {
  /// Another change committed since the user's view; reload and review.
  staleRevision,

  /// The command ID was already used with a different payload.
  commandIdReused,
}

final class Conflict extends CommandResult {
  const Conflict(this.reason);

  final ConflictReason reason;
}

/// The encrypted dataset could not be read or written; nothing changed.
final class StorageUnavailable extends CommandResult {
  const StorageUnavailable();
}

/// Receipt-first decision taken inside the write transaction.
sealed class Preflight {
  const Preflight();
}

final class ProceedWithCommand extends Preflight {
  const ProceedWithCommand();
}

final class RespondWith extends Preflight {
  const RespondWith(this.result);

  final CommandResult result;
}

/// Looks up the receipt before the revision check: an identical retry
/// returns its receipt even when the ledger has since advanced. Identical
/// content under a new command ID is a separate, intentional operation.
Preflight preflight(
  LedgerCommand command, {
  required CommandReceipt? existingReceipt,
  required LedgerRevision currentRevision,
}) {
  if (existingReceipt != null) {
    if (existingReceipt.commandId != command.id) {
      throw ArgumentError.value(existingReceipt.commandId, 'existingReceipt');
    }
    if (existingReceipt.payloadDigest == command.payloadDigest) {
      return RespondWith(AlreadyCommitted(existingReceipt));
    }
    return const RespondWith(Conflict(ConflictReason.commandIdReused));
  }
  if (command.expectedRevision != currentRevision) {
    return const RespondWith(Conflict(ConflictReason.staleRevision));
  }
  return const ProceedWithCommand();
}

/// Whether a date may be posted now.
sealed class PostingDate {
  const PostingDate();
}

final class PostableDate extends PostingDate {
  const PostableDate(this.effectiveDate);

  final EffectiveDate effectiveDate;
}

/// Ambiguous or future dates remain drafts with no balance effect.
final class DraftOnlyDate extends PostingDate {
  const DraftOnlyDate(this.issues);

  final List<ReviewIssue> issues;

  CommandResult toCommandResult() => NeedsReview(issues);
}

final class RejectedDate extends PostingDate {
  const RejectedDate(this.error);

  final FieldError error;

  CommandResult toCommandResult() => ValidationFailed([error]);
}

/// Decides whether parsed date text can be posted. Only a resolved or
/// explicitly confirmed reading is postable; locale is never confirmation.
PostingDate decidePostingDate(
  DateParseResult parsed, {
  required CalendarDate today,
  required String timeZoneId,
  required DateEvidenceSource source,
}) => switch (parsed) {
  DateInvalid() => const RejectedDate(
    FieldError('effectiveDate', FieldErrorCode.invalidDate),
  ),
  DateRequiresConfirmation() => const DraftOnlyDate([
    ReviewIssue(ReviewIssueCode.ambiguousDate),
  ]),
  DateResolved(:final candidate) => checkPostingDate(
    EffectiveDate.dateOnly(
      date: candidate.date,
      timeZoneId: timeZoneId,
      source: source,
      interpretation: candidate.interpretation,
    ),
    today: today,
  ),
};

/// Confirmed ledger state a command is validated against. [revisions] is the
/// whole immutable history, including superseded revisions.
final class LedgerContext {
  LedgerContext({
    required Iterable<Account> accounts,
    required Iterable<OperationRevision> revisions,
    required this.today,
    required this.recordedAtUtc,
    List<AggregationGroup> groups = const [],
    List<AggregationRevision> aggregationRevisions = const [],
  }) : accounts = Map.unmodifiable({for (final a in accounts) a.id: a}),
       revisions = List.unmodifiable(revisions),
       groups = List.unmodifiable(groups),
       aggregationRevisions = List.unmodifiable(aggregationRevisions);

  final Map<AccountId, Account> accounts;
  final List<OperationRevision> revisions;
  final List<AggregationGroup> groups;
  final List<AggregationRevision> aggregationRevisions;

  /// The user's current local date; later dates stay drafts.
  final CalendarDate today;

  /// Audit time stamped on new revisions; never transaction chronology.
  final DateTime recordedAtUtc;

  late final List<OperationRevision> current = currentRevisions(revisions);

  late final Map<OperationId, OperationRevision> _tips = {
    for (final r in current) r.operationId: r,
  };

  /// The current revision of [id], or null when unknown.
  OperationRevision? tipOf(OperationId id) => _tips[id];

  /// The same state with [proposed] revisions appended.
  LedgerContext withRevisions(Iterable<OperationRevision> proposed) =>
      LedgerContext(
        accounts: accounts.values,
        revisions: [...revisions, ...proposed],
        today: today,
        recordedAtUtc: recordedAtUtc,
        groups: groups,
        aggregationRevisions: aggregationRevisions,
      );
}

/// The identity a planner gives the revision it builds. A new operation's
/// logical ID is its command ID, so a retry can never mint a second one while
/// an intentional identical entry (new command ID) stays a separate record.
final class RevisionTarget {
  const RevisionTarget({
    required this.operationId,
    required this.commandId,
    this.revision = 1,
    this.reason,
  });

  factory RevisionTarget.newOperation(LedgerCommand command) => RevisionTarget(
    operationId: OperationId(command.id.value),
    commandId: command.id,
  );

  final OperationId operationId;
  final CommandId commandId;
  final int revision;

  /// Required for corrections; recorded on the revision.
  final String? reason;

  int? get parentRevision => revision > 1 ? revision - 1 : null;
}

/// The validated effect of one command, before it is committed.
sealed class CommandPlan {
  const CommandPlan();
}

/// Every revision the command writes; committed together or not at all.
final class PlannedRevisions extends CommandPlan {
  PlannedRevisions(List<OperationRevision> revisions)
    : revisions = List.unmodifiable(revisions);

  final List<OperationRevision> revisions;
}

/// Nothing is written; [result] explains why (validation, review, conflict).
final class PlanRejected extends CommandPlan {
  const PlanRejected(this.result);

  final CommandResult result;
}

/// Shorthand for a validation rejection.
PlanRejected rejectFields(List<FieldError> errors) =>
    PlanRejected(ValidationFailed(errors));

/// Shorthand for a review rejection; the input stays a draft.
PlanRejected rejectForReview(List<ReviewIssue> issues) =>
    PlanRejected(NeedsReview(issues));

/// Review issues for [movements] dated [date] ordered before or unknown
/// against their account's active opening value (see `openingOrder`). A
/// movement before the opening is already part of it: it needs
/// its account in [allowBeforeFor] or the opening's coverage listing it
/// (explicit confirmations that the opening includes it), or a placement
/// the operation's current revision already had. A same-day
/// movement of unknown order needs the opening's coverage to include or
/// exclude it first.
List<ReviewIssue> openingOrderIssues({
  required Iterable<Movement> movements,
  required EffectiveDate date,
  required LedgerContext context,
  required OperationId self,
  Set<AccountId> allowBeforeFor = const {},
}) {
  final tip = context.tipOf(self);
  final issues = <ReviewIssue>[];
  final accounts = {
    for (final m in movements)
      if (m.role != MovementRole.opening) m.accountId,
  };
  void add(ReviewIssue issue) {
    if (!issues.contains(issue)) issues.add(issue);
  }

  for (final opening in context.current) {
    if (!opening.isActive || opening.operationId == self) continue;
    for (final accountId in accounts) {
      if (!isOpeningOf(opening, accountId)) continue;
      switch (openingOrder(self, date, opening)) {
        case OpeningOrder.after:
          break;
        case OpeningOrder.unknown:
          add(
            ReviewIssue(ReviewIssueCode.unresolvedCoverage, [
              opening.operationId.value,
              self.value,
            ]),
          );
        case OpeningOrder.before:
          final kept =
              tip != null &&
              tip.isActive &&
              tip.movements.any((t) => t.accountId == accountId) &&
              openingOrder(self, tip.effectiveDate, opening) ==
                  OpeningOrder.before;
          final listed =
              opening.openingCoverage?.included.contains(self) ?? false;
          if (!kept && !allowBeforeFor.contains(accountId) && !listed) {
            add(
              ReviewIssue(ReviewIssueCode.beforeOpening, [
                accountId.value,
                opening.operationId.value,
              ]),
            );
          }
      }
    }
  }
  return issues;
}

/// Future planned entries stay drafts until their date arrives.
PostingDate checkPostingDate(
  EffectiveDate effectiveDate, {
  required CalendarDate today,
}) {
  if (effectiveDate.isFutureOn(today)) {
    return const DraftOnlyDate([ReviewIssue(ReviewIssueCode.futureDate)]);
  }
  return PostableDate(effectiveDate);
}
