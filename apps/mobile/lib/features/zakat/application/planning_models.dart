/// Shared planning values: input issue codes, the display-status rule,
/// dual-calendar dates, label keys and the evaluation view (004 data
/// model, "Planning input issues"; contracts, "Application boundary").
///
/// Planning input issues are this feature's codes. They are separate from
/// the 003 reason codes and never replace them; they can only make a
/// displayed result more conservative. Pure Dart.
library;

import '../../../core/money/money.dart';
import '../../../core/time/effective_date.dart';
import '../../ledger/domain/ledger_command.dart';
import '../../ledger/domain/ledger_models.dart';
import '../domain/hawl_evaluator.dart';
import '../domain/hijri_calendar.dart';
import '../domain/policy_input.dart';
import '../domain/policy_result.dart';
import '../domain/policy_version.dart';

/// Planning input issue codes, in the data-model order.
enum PlanningInputIssueCode {
  /// An aggregation representation is unchosen, or a switch unreconciled,
  /// on or before the as-of date.
  representationUnresolved,

  /// An included account has an open 002 review item that affects a
  /// balance on or before the as-of date (for example an unknown balance,
  /// conflicting selections or a negative balance).
  ledgerReviewOpen,

  /// A required date is outside the 003 supported calendar range.
  dateOutOfRange,

  /// An operation has no 003 movement kind (`unsupportedTransition`), or
  /// the ledger history of an account and date could not be expressed
  /// exactly in the policy input.
  unmappedOperation,

  /// Anniversary review only: an included investment has no valuation
  /// dated on the anniversary and no user confirmation.
  anniversaryValueUnconfirmed,

  /// A saved snapshot's policy ID is not implemented by this build.
  policyUnknownToBuild,
}

/// One planning input issue with the opaque IDs, codes and ISO dates it
/// concerns. Carries no amounts, names or notes.
final class PlanningInputIssue
    implements Canonical, Comparable<PlanningInputIssue> {
  const PlanningInputIssue(this.code, [this.subjects = const []]);

  final PlanningInputIssueCode code;
  final List<String> subjects;

  @override
  List<Object?> get canonicalFields => [code, subjects];

  @override
  int compareTo(PlanningInputIssue other) {
    final byCode = code.index.compareTo(other.code.index);
    if (byCode != 0) return byCode;
    for (var i = 0; i < subjects.length && i < other.subjects.length; i++) {
      final bySubject = subjects[i].compareTo(other.subjects[i]);
      if (bySubject != 0) return bySubject;
    }
    return subjects.length.compareTo(other.subjects.length);
  }

  @override
  bool operator ==(Object other) =>
      other is PlanningInputIssue &&
      other.code == code &&
      other.subjects.length == subjects.length &&
      [
        for (var i = 0; i < subjects.length; i++)
          other.subjects[i] == subjects[i],
      ].every((same) => same);

  @override
  int get hashCode => Object.hash(code, Object.hashAll(subjects));

  @override
  String toString() => 'PlanningInputIssue(${code.name}, $subjects)';
}

/// [issues] without duplicates, in code order then subject order.
List<PlanningInputIssue> orderedIssues(Iterable<PlanningInputIssue> issues) =>
    List.unmodifiable(issues.toSet().toList()..sort());

/// A date in both calendars with the convention that converted it (CAL-03).
final class PlanningDate implements Canonical {
  const PlanningDate({
    required this.gregorian,
    required this.hijri,
    required this.conventionId,
  });

  factory PlanningDate.of(DualDate date) => PlanningDate(
    gregorian: date.gregorian,
    hijri: date.hijri,
    conventionId: date.convention,
  );

  /// [date] in both calendars, or null outside the supported range.
  static PlanningDate? tryOf(CalendarDate date) => switch (dualDateOf(date)) {
    CalendarOk(:final value) => PlanningDate.of(value),
    CalendarOutOfRange() => null,
  };

  final CalendarDate gregorian;
  final HijriDate hijri;
  final String conventionId;

  @override
  List<Object?> get canonicalFields => [gregorian, hijri.toIso(), conventionId];

  @override
  bool operator ==(Object other) =>
      other is PlanningDate &&
      other.gregorian == gregorian &&
      other.hijri == hijri &&
      other.conventionId == conventionId;

  @override
  int get hashCode => Object.hash(gregorian, hijri, conventionId);

  @override
  String toString() => '$gregorian ($hijri AH, $conventionId)';
}

/// ARB keys of the three labels every planning result carries (RES-02).
const String selectedScopeLabelKey = 'zakatPlanningSelectedScopeLabel';
const String provisionalLabelKey = 'zakatPlanningProvisionalLabel';
const String unapprovedPolicyLabelKey = 'zakatPlanningUnapprovedPolicyLabel';
const List<String> planningLabelKeys = [
  selectedScopeLabelKey,
  provisionalLabelKey,
  unapprovedPolicyLabelKey,
];

/// The display-status rule: any planning input issue makes the displayed
/// result Needs review, whatever the 003 status; no 003 status (no
/// evaluation) is Needs review too. It can only be more conservative.
ZakatStatus displayStatusOf(
  ZakatStatus? policyStatus,
  List<PlanningInputIssue> issues,
) => policyStatus != null && issues.isEmpty
    ? policyStatus
    : ZakatStatus.needsReview;

/// An amount that may be uncertain. Never a null a widget could show as 0.
sealed class AmountView {
  const AmountView();
}

final class KnownAmount extends AmountView {
  const KnownAmount(this.amount);

  final Money amount;
}

/// Only the known part is shown, labelled as a subtotal; [unconverted]
/// lists foreign amounts without a same-date rate.
final class SubtotalAmount extends AmountView {
  SubtotalAmount(this.knownSubtotal, List<Money> unconverted)
    : unconverted = List.unmodifiable(unconverted);

  final Money knownSubtotal;
  final List<Money> unconverted;
}

final class UnknownAmount extends AmountView {
  const UnknownAmount();
}

/// One evaluation point of the timeline (FR-006).
final class TimelinePointView {
  TimelinePointView({
    required this.date,
    required this.base,
    required this.threshold,
    required this.benchmarkDate,
    required this.benchmarkAgeDays,
    required this.classification,
    required this.transition,
    required List<ReviewReason> reasons,
  }) : reasons = List.unmodifiable(reasons);

  final PlanningDate date;
  final AmountView base;

  /// Null when no benchmark is valid (`missingBenchmark`).
  final Money? threshold;
  final CalendarDate? benchmarkDate;
  final int? benchmarkAgeDays;
  final Classification classification;
  final PointTransition? transition;
  final List<ReviewReason> reasons;
}

/// Timeline events, in display order for one date.
enum PlanningEventKind {
  interruption,
  reachedAnniversary,
  start,
  review,
  projectedAnniversary,
}

/// A start, interruption, anniversary or review on the timeline (FR-007).
final class PlanningEvent {
  PlanningEvent({
    required this.kind,
    required this.date,
    this.evidence,
    List<ReviewReason> reasons = const [],
  }) : reasons = List.unmodifiable(reasons);

  final PlanningEventKind kind;
  final PlanningDate date;
  final EvidenceQuality? evidence;
  final List<ReviewReason> reasons;

  /// A projected anniversary is a provisional planning date.
  bool get isProvisional => kind == PlanningEventKind.projectedAnniversary;
}

enum PlanningTaskKind {
  /// "Anniversary reached—review values": no snapshot saved for it yet.
  anniversaryReached,
}

final class PlanningTask {
  const PlanningTask(this.kind, this.anniversary);

  final PlanningTaskKind kind;
  final PlanningDate anniversary;
}

/// The planning evaluation of one as-of date at one pair of revisions:
/// the 003 result, the planning input issues and the display status.
/// Derived; never stored except inside a snapshot.
final class PlanningEvaluation {
  PlanningEvaluation({
    required this.ledgerRevision,
    required this.planningRevision,
    required this.asOf,
    required PolicyVersion policy,
    required this.policyStatusCode,
    required this.evidence,
    required List<ReviewReason> reasons,
    required List<PlanningInputIssue> inputIssues,
    required this.base,
    required this.threshold,
    required List<TimelinePointView> points,
    required List<PlanningEvent> events,
    required List<PlanningTask> tasks,
    required this.result,
    List<PolicyInputError> inputErrors = const [],
    this.failure,
  }) : policyId = policy.id,
       policyStatus = policy.status,
       reasons = List.unmodifiable(reasons),
       inputIssues = List.unmodifiable(inputIssues),
       points = List.unmodifiable(points),
       events = List.unmodifiable(events),
       tasks = List.unmodifiable(tasks),
       inputErrors = List.unmodifiable(inputErrors);

  final LedgerRevision ledgerRevision;
  final int planningRevision;
  final CalendarDate asOf;
  final String policyId;
  final PolicyStatus policyStatus;

  /// The 003 status, or null when no evaluation ran.
  final ZakatStatus? policyStatusCode;
  final EvidenceQuality? evidence;

  /// RES-01 reasons in their order.
  final List<ReviewReason> reasons;
  final List<PlanningInputIssue> inputIssues;
  final AmountView base;
  final Money? threshold;
  final List<TimelinePointView> points;
  final List<PlanningEvent> events;
  final List<PlanningTask> tasks;

  /// The 003 result; null when the input was unavailable or evaluation
  /// failed.
  final PolicyResult? result;
  final List<PolicyInputError> inputErrors;
  final PolicyEvaluationError? failure;

  /// The displayed result after the input-issue rule.
  ZakatStatus get displayStatus =>
      displayStatusOf(policyStatusCode, inputIssues);

  /// Never true: no certified presentation exists in this increment, and
  /// `provisional-2026.1` is unapproved.
  bool get isCertified => false;

  String get selectedScopeLabelKey => planningLabelKeys[0];
  String get provisionalLabelKey => planningLabelKeys[1];
  String get unapprovedPolicyLabelKey => planningLabelKeys[2];
  List<String> get labelKeys => planningLabelKeys;
}

/// How an amount may be presented (FR-014). Never an obligation.
enum AmountKind {
  /// `dueProvisional` with no planning input issue: "Provisional estimate".
  provisional,

  /// An amount that needs review: "Illustrative — needs review".
  illustrative,

  /// No amount; a labelled known subtotal or nothing is shown.
  none,
}

/// The amount-kind rule: provisional only when both the 003 status and the
/// displayed status are `dueProvisional`; illustrative for any other
/// result that has an amount; none without an amount.
AmountKind amountKindOf({
  required bool hasAmount,
  required ZakatStatus? policyStatus,
  required ZakatStatus displayStatus,
}) {
  if (!hasAmount) return AmountKind.none;
  return policyStatus == ZakatStatus.dueProvisional &&
          displayStatus == ZakatStatus.dueProvisional
      ? AmountKind.provisional
      : AmountKind.illustrative;
}

/// Stable key of the displayed formula `base × 1/40 = amount`.
const String formulaBaseTimesRateKey = 'zakatPlanningFormulaBaseTimesRate';
