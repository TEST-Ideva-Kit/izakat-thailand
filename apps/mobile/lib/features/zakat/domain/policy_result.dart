/// Result vocabulary and values (RES-01 to RES-03, FR-013).
///
/// Every result and assessment carries the policy ID, the policy status and
/// the label keys. Nothing here is certified: [PolicyResult.isCertified] and
/// [Assessment.isCertified] are always false in this increment. Label text
/// lives in step 3 localization; only stable keys are defined here.
library;

import '../../../core/money/money.dart';
import 'benchmark.dart';
import 'hijri_calendar.dart';
import 'policy_version.dart';
import 'selected_base.dart';
import 'zakat_estimate.dart';

/// RES-01 status values, in the order of fixtures.json `statusValues`.
enum ZakatStatus { belowNisab, hawlRunning, dueProvisional, needsReview }

/// RES-01 evidence quality, in the order of fixtures.json `evidenceValues`.
enum EvidenceQuality { supportedByRecords, userAttested, estimated, incomplete }

/// RES-01 reason codes. Reasons are always reported in this order. The last
/// three were added after the 2026-10-17 domain review (all OPEN).
enum ReviewReason {
  startUnknown,
  missingBenchmark,
  missingFxRate,
  undecidedSelection,
  staleSelection,
  scopeChangeOnly,
  incompleteTransfer,
  declaredInvestment,
  benchmarkOnlyCrossing,
  fxOnlyCrossing,
  adjustmentTiming,
  restrictedOrDisputed,
  chronologyUnknown,
  assertionConflict,
  unsupportedTransition,

  /// OWN-07: a selected owned balance is negative; it is never deducted.
  negativeBalance,

  /// HWL-09: the asserted hawl's anniversary is on or before the first
  /// record, so it cannot be evaluated from records.
  anniversaryBeforeRecords,

  /// FXR-02: several different rates exist for the pair and date.
  conflictingFxRates,
}

/// Comparison of a point with the threshold. `ambiguous`: the closing base
/// meets nisab but the worst-case same-day minimum does not (CHR-01).
enum Classification { below, meets, unknown, ambiguous }

enum PointTransition { start, interrupted, anniversary, review }

/// Stable keys for the RES-02 labels: "Based on the assets and amounts you
/// selected", "provisional, not a certified obligation", and the policy ID
/// with `UNAPPROVED`.
const List<String> resultLabelKeys = [
  'selectedScopeLabel',
  'provisionalLabel',
  'unapprovedPolicyLabel',
];

/// EVAL step 5: the point recomputed with selection, investment valuations,
/// benchmark and FX held at the previous point, applying only supported
/// ledger events.
final class CauseTest {
  const CauseTest({
    required this.heldBase,
    required this.heldThreshold,
    required this.heldClassification,
    required this.supported,
    required this.causes,
  });

  final Money heldBase;
  final NisabThreshold heldThreshold;
  final Classification heldClassification;

  /// True when the change still occurs with only supported events.
  final bool supported;

  /// Unsupported causes present on the point (empty when supported).
  final List<ReviewReason> causes;
}

/// One evaluation point (NIS-05).
final class TimelinePoint {
  const TimelinePoint({
    required this.date,
    required this.base,
    required this.knownSubtotal,
    required this.unconverted,
    required this.baseMin,
    required this.intradaySequence,
    required this.baseWithoutInvestments,
    required this.ownedWealth,
    required this.threshold,
    required this.classification,
    required this.transition,
    required this.causeTest,
    required this.contributions,
    required this.reasons,
  });

  final DualDate date;

  /// Closing selected base; null when unknown.
  final Money? base;

  /// Set only when [base] is unknown.
  final Money? knownSubtotal;
  final List<Money> unconverted;

  /// Worst-case same-day minimum, only where continuity is checked and
  /// date-only movements have unknown order (CHR-01).
  final Money? baseMin;

  /// Start-of-day base then the base after each movement, when every
  /// movement of the day has a confirmed instant.
  final List<Money>? intradaySequence;
  final Money? baseWithoutInvestments;

  /// Owned balances of every tracked account, whatever the selection.
  final Money? ownedWealth;

  /// Null when no benchmark is valid (`missingBenchmark`).
  final NisabThreshold? threshold;
  final Classification classification;
  final PointTransition? transition;
  final CauseTest? causeTest;
  final List<BaseContribution> contributions;

  /// Reasons found at this point, in RES-01 order.
  final List<ReviewReason> reasons;
}

/// A receipt during a hawl, itemised under RCP-01.
final class Receipt {
  const Receipt({
    required this.date,
    required this.accountId,
    required this.amount,
    required this.category,
  });

  final DualDate date;
  final String accountId;
  final Money amount;
  final String? category;
}

/// An assessment created at a completed anniversary (HWL-08, RES-03). It is
/// never removed or edited by later events (DEB-04).
final class Assessment {
  const Assessment({
    required this.policyId,
    required this.policyStatus,
    required this.calendarConvention,
    required this.hawlStart,
    required this.anniversary,
    required this.status,
    required this.evidence,
    required this.reasons,
    required this.base,
    required this.threshold,
    required this.estimate,
    required this.outstanding,
    required this.receipts,
    required this.contributions,
  });

  final String policyId;
  final PolicyStatus policyStatus;
  final String calendarConvention;
  final DualDate hawlStart;
  final DualDate anniversary;

  /// `dueProvisional`, or `needsReview` with an illustrative amount.
  final ZakatStatus status;
  final EvidenceQuality evidence;
  final List<ReviewReason> reasons;
  final Money base;
  final NisabThreshold threshold;
  final ZakatEstimate estimate;

  /// Equal to the amount: no payment allocation exists in this increment.
  final Money outstanding;
  final List<Receipt> receipts;
  final List<BaseContribution> contributions;

  bool get isIllustrative => status != ZakatStatus.dueProvisional;

  bool get isCertified => false;
}

/// The provisional result at the as-of date (EVAL step 7).
final class PolicyResult {
  PolicyResult({
    required PolicyVersion policy,
    required this.asOf,
    required this.status,
    required this.evidence,
    required List<ReviewReason> reasons,
    required this.selectedBase,
    required this.knownSubtotal,
    required this.threshold,
    required this.hawlStart,
    required this.anniversary,
    required this.nextHawlStart,
    required this.interruptedOn,
    required this.interruptedHawlStart,
    required this.abandonedAnniversary,
    required this.zakat,
    required List<Receipt> receiptsDuringHawl,
    required List<Assessment> assessments,
    required List<TimelinePoint> timeline,
  }) : policyId = policy.id,
       policyStatus = policy.status,
       calendarConvention = policy.calendarConvention,
       reasons = List.unmodifiable(reasons),
       receiptsDuringHawl = List.unmodifiable(receiptsDuringHawl),
       assessments = List.unmodifiable(assessments),
       timeline = List.unmodifiable(timeline);

  final String policyId;
  final PolicyStatus policyStatus;
  final String calendarConvention;
  final DualDate asOf;
  final ZakatStatus status;
  final EvidenceQuality evidence;
  final List<ReviewReason> reasons;

  /// Null when the base is unknown; then [knownSubtotal] is set.
  final Money? selectedBase;
  final Money? knownSubtotal;
  final NisabThreshold? threshold;
  final DualDate? hawlStart;
  final DualDate? anniversary;

  /// Set when an assessment was created on the as-of date.
  final DualDate? nextHawlStart;
  final DualDate? interruptedOn;
  final DualDate? interruptedHawlStart;

  /// The anniversary the interrupted hawl would have had (HWL-04).
  final DualDate? abandonedAnniversary;

  /// The amount of an assessment created on the as-of date.
  final ZakatEstimate? zakat;
  final List<Receipt> receiptsDuringHawl;
  final List<Assessment> assessments;
  final List<TimelinePoint> timeline;

  List<String> get labelKeys => resultLabelKeys;

  /// True when the anniversary lost day 30 (HWL-07).
  bool get anniversaryDayClamped {
    final start = hawlStart;
    final end = anniversary;
    return start != null && end != null && end.hijri.day < start.hijri.day;
  }

  /// Never true: `provisional-2026.1` is unapproved, and no certified
  /// presentation exists in this increment.
  bool get isCertified => false;
}
