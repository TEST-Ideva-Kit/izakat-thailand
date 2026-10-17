/// Ports consumed by 005 (open decision D-10; 004 contracts, "Ports
/// consumed by 005"): payment history and saved assessments for reports and
/// the backup manifest.
///
/// 005 imports these types from here and provides fakes in its own
/// `test/support/`. The ports are read-only and revision-stamped. They
/// return no platform text and no amount that a consumer could present as
/// still to be paid: allocation rules are unapproved (D-03), and every
/// assessment is a provisional planning estimate under its stored policy,
/// never a certified result. A change to these types is a contract change
/// in both specifications. Pure Dart.
library;

import '../../../core/money/currency_registry.dart';
import '../../../core/money/money.dart';
import '../../../core/time/effective_date.dart';
import '../../ledger/domain/accounts.dart';
import '../../ledger/domain/ledger_models.dart';
import '../../ledger/domain/selections.dart';
import 'anniversary_review.dart';
import 'payments.dart';
import 'planning_models.dart';

export 'anniversary_review.dart'
    show AnniversaryConfirmation, ContributionStatus, SelectionFreshness;
export 'payments.dart' show AllocationState, PaymentLedgerLink, PaymentState;
export 'planning_models.dart' show AmountKind, AmountView, PlanningDate;

/// Why a planning source cannot answer. Non-financial codes only.
enum PlanningSourceUnavailable {
  /// The dataset is locked, closed or failed.
  storageUnavailable,

  /// The planning schema is not installed in this dataset.
  notInstalled,
}

/// Thrown by [AssessmentReportSource.referencedPolicyIds] when the source
/// cannot answer. Carries only the code.
final class PlanningSourceException implements Exception {
  const PlanningSourceException(this.reason);

  final PlanningSourceUnavailable reason;

  @override
  String toString() => 'PlanningSourceException(${reason.name})';
}

// ---------------------------------------------------------------------------
// PaymentHistorySource

abstract interface class PaymentHistorySource {
  Future<PaymentHistoryResult> readPaymentHistory(PaymentHistoryQuery query);
}

final class PaymentHistoryQuery {
  const PaymentHistoryQuery({this.from, this.to, this.includeVoided = false});

  /// Inclusive effective-date bounds.
  final CalendarDate? from;
  final CalendarDate? to;
  final bool includeVoided;
}

sealed class PaymentHistoryResult {
  const PaymentHistoryResult();
}

final class PaymentHistoryAvailable extends PaymentHistoryResult {
  const PaymentHistoryAvailable(this.page);

  final PaymentHistoryPage page;
}

final class PaymentHistoryUnavailable extends PaymentHistoryResult {
  const PaymentHistoryUnavailable(this.reason);

  final PlanningSourceUnavailable reason;
}

final class PaymentHistoryPage {
  PaymentHistoryPage({
    required this.ledgerRevision,
    required this.planningRevision,
    required List<PaymentRecordView> payments,
  }) : payments = List.unmodifiable(payments);

  final LedgerRevision ledgerRevision;
  final int planningRevision;

  /// Effective date, then stable ID.
  final List<PaymentRecordView> payments;
}

final class PaymentRecordView {
  PaymentRecordView({
    required this.paymentId,
    required this.revision,
    required this.state,
    required this.amount,
    required this.effectiveDate,
    required this.note,
    required this.ledgerLink,
    required this.linkedOperationId,
    required this.reflectedInBalances,
    required this.linkedExpenseVoided,
    required this.receiptAttached,
    required List<PaymentAllocationView> allocations,
  }) : allocations = List.unmodifiable(allocations);

  final String paymentId;

  /// The current revision.
  final int revision;
  final PaymentState state;
  final Money amount;
  final EffectiveDate effectiveDate;

  /// Private text.
  final String? note;
  final PaymentLedgerLink ledgerLink;
  final OperationId? linkedOperationId;

  /// True only with an active linked 002 expense. Maps to 005's
  /// `also_recorded_as_spending`; a consumer never adds a payment to
  /// spending totals (those come from 002 only).
  final bool reflectedInBalances;
  final bool linkedExpenseVoided;

  /// False until `payment_attachments` exists (004 T028, blocked on 005).
  final bool receiptAttached;
  final List<PaymentAllocationView> allocations;
}

final class PaymentAllocationView {
  const PaymentAllocationView({
    required this.snapshotId,
    required this.amount,
    required this.state,
    required this.advancePaymentReview,
  });

  final String snapshotId;
  final Money amount;
  final AllocationState state;

  /// DEB-03: the payment predates the estimate's anniversary.
  final bool advancePaymentReview;
}

// ---------------------------------------------------------------------------
// AssessmentReportSource

abstract interface class AssessmentReportSource {
  Future<AssessmentReportResult> readAssessments(AssessmentReportQuery query);

  /// Every policy ID a saved assessment names (the 005 backup manifest
  /// `policy_ids`). Throws [PlanningSourceException] when unavailable.
  Future<Set<String>> referencedPolicyIds();
}

final class AssessmentReportQuery {
  const AssessmentReportQuery({
    this.anniversaryFrom,
    this.anniversaryTo,
    this.includeSuperseded = true,
    this.includeWithdrawn = true,
  });

  final CalendarDate? anniversaryFrom;
  final CalendarDate? anniversaryTo;

  /// Default true: originals stay explainable.
  final bool includeSuperseded;
  final bool includeWithdrawn;
}

sealed class AssessmentReportResult {
  const AssessmentReportResult();
}

final class AssessmentReportAvailable extends AssessmentReportResult {
  AssessmentReportAvailable({
    required this.planningRevision,
    required List<AssessmentReportView> assessments,
  }) : assessments = List.unmodifiable(assessments);

  final int planningRevision;

  /// Anniversary, then snapshot ID.
  final List<AssessmentReportView> assessments;
}

final class AssessmentReportUnavailable extends AssessmentReportResult {
  const AssessmentReportUnavailable(this.reason);

  final PlanningSourceUnavailable reason;
}

enum PolicyApprovalStatus {
  unapproved,
  approved,

  /// This build does not implement the policy ID; restorable and
  /// displayable (D-09), never re-evaluated.
  unknownToBuild,
}

/// One account line of a saved assessment.
final class ScopeLineView {
  const ScopeLineView({
    required this.accountId,
    required this.accountName,
    required this.accountType,
    required this.currency,
    required this.recordedValue,
    required this.selectionMode,
    required this.specifiedAmount,
    required this.selectionFreshness,
    required this.contribution,
    required this.contributionStatus,
    required this.wasRounded,
    required this.lastValuationDate,
    required this.anniversaryConfirmation,
  });

  final AccountId accountId;

  /// Private text as saved.
  final String accountName;
  final AccountType accountType;
  final Currency currency;

  /// The recorded owned value at the anniversary; null when unknown (never
  /// a zero for unknown).
  final Money? recordedValue;
  final SelectionMode? selectionMode;
  final Money? specifiedAmount;
  final SelectionFreshness selectionFreshness;

  /// In the reporting currency; null unless included or excluded.
  final Money? contribution;
  final ContributionStatus contributionStatus;
  final bool wasRounded;
  final CalendarDate? lastValuationDate;
  final AnniversaryConfirmation anniversaryConfirmation;
}

final class BenchmarkEvidenceView {
  const BenchmarkEvidenceView({
    required this.pointDate,
    required this.priceDate,
    required this.price,
    required this.unitMassMg,
    required this.purity,
    required this.source,
    required this.userSupplied,
  });

  final CalendarDate pointDate;
  final CalendarDate priceDate;
  final Money price;
  final int unitMassMg;
  final Ratio purity;
  final String source;
  final bool userSupplied;
}

/// A rate used to convert one account's contribution (a copy).
final class FxEvidenceUsedView {
  const FxEvidenceUsedView({
    required this.accountId,
    required this.evidenceId,
    required this.rate,
  });

  final AccountId accountId;

  /// The 002 FX evidence ID (or the ID of a rate implied by a transfer).
  final String evidenceId;

  /// Quote per base, as used.
  final Ratio rate;
}

final class AssessmentReportView {
  AssessmentReportView({
    required this.snapshotId,
    required this.supersedesSnapshotId,
    required this.supersededBySnapshotId,
    required this.withdrawnReason,
    required this.policyId,
    required this.policyStatus,
    required this.isCertified,
    required this.conventionId,
    required this.asOf,
    required this.anniversary,
    required this.hawlStart,
    required this.evidence,
    required this.policyStatusCode,
    required this.displayStatus,
    required List<String> reasons,
    required List<String> inputIssues,
    required List<ScopeLineView> scope,
    required List<BenchmarkEvidenceView> benchmarks,
    required List<FxEvidenceUsedView> fxRates,
    required this.base,
    required this.threshold,
    required this.amountKind,
    required this.amount,
    required this.wasRounded,
    required this.formulaKey,
    required this.inputsDigest,
    required this.allocatedTotal,
    required this.remainingAfterUserAllocations,
    required List<String> labelKeys,
  }) : reasons = List.unmodifiable(reasons),
       inputIssues = List.unmodifiable(inputIssues),
       scope = List.unmodifiable(scope),
       benchmarks = List.unmodifiable(benchmarks),
       fxRates = List.unmodifiable(fxRates),
       labelKeys = List.unmodifiable(labelKeys);

  final String snapshotId;
  final String? supersedesSnapshotId;
  final String? supersededBySnapshotId;
  final String? withdrawnReason;
  final String policyId;
  final PolicyApprovalStatus policyStatus;

  /// False unless approved; false for every assessment in this increment.
  final bool isCertified;
  final String conventionId;
  final PlanningDate asOf;
  final PlanningDate anniversary;
  final PlanningDate? hawlStart;

  /// RES-01 evidence value; null when no evaluation ran.
  final String? evidence;

  /// 003 status (`belowNisab`, `hawlRunning`, `dueProvisional`,
  /// `needsReview`); null when no evaluation ran.
  final String? policyStatusCode;

  /// After the input-issue rule.
  final String displayStatus;

  /// RES-01 codes, in order.
  final List<String> reasons;

  /// 004 codes, in order.
  final List<String> inputIssues;
  final List<ScopeLineView> scope;
  final List<BenchmarkEvidenceView> benchmarks;
  final List<FxEvidenceUsedView> fxRates;

  /// Complete, a labelled subtotal, or unknown.
  final AmountView base;
  final Money? threshold;
  final AmountKind amountKind;

  /// A provisional or illustrative planning estimate; null for `none`.
  final Money? amount;
  final bool wasRounded;
  final String formulaKey;
  final String inputsDigest;
  final Money? allocatedTotal;

  /// Provisional; shown only as "remaining after your allocations
  /// (provisional)", or omitted. Never a balance still to be paid.
  final Money? remainingAfterUserAllocations;

  /// False in this increment (D-03).
  bool get allocationRulesApproved => false;

  /// Selected-scope, provisional and unapproved-policy label keys.
  final List<String> labelKeys;
}
