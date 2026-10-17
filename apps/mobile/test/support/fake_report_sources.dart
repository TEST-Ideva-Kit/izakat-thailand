// Fakes of the 004 report ports (`PaymentHistorySource`,
// `AssessmentReportSource`) for the 005 report service suites, with
// builders of synthetic port views. The types come from 004's
// `planning_ports.dart`; nothing here touches storage. Synthetic data only:
// every assessment is a provisional planning estimate under an UNAPPROVED
// policy and is never certified.
import 'package:mobile/core/money/money.dart';
import 'package:mobile/core/time/effective_date.dart';
import 'package:mobile/features/ledger/domain/accounts.dart';
import 'package:mobile/features/ledger/domain/ledger_models.dart';
import 'package:mobile/features/ledger/domain/selections.dart';
import 'package:mobile/features/zakat/application/planning_models.dart';
import 'package:mobile/features/zakat/application/planning_ports.dart';

import '../fixtures/ledger_cases.dart';

/// Returns [result] for every query and records the queries.
final class FakePaymentHistorySource implements PaymentHistorySource {
  FakePaymentHistorySource(this.result);

  PaymentHistoryResult result;
  final List<PaymentHistoryQuery> queries = [];

  @override
  Future<PaymentHistoryResult> readPaymentHistory(
    PaymentHistoryQuery query,
  ) async {
    queries.add(query);
    return result;
  }
}

/// Returns [result] for every query and [policyIds] for the manifest.
final class FakeAssessmentReportSource implements AssessmentReportSource {
  FakeAssessmentReportSource(this.result, {this.policyIds = const {}});

  AssessmentReportResult result;
  Set<String> policyIds;
  final List<AssessmentReportQuery> queries = [];

  @override
  Future<AssessmentReportResult> readAssessments(
    AssessmentReportQuery query,
  ) async {
    queries.add(query);
    return result;
  }

  @override
  Future<Set<String>> referencedPolicyIds() async => policyIds;
}

/// One synthetic payment view.
PaymentRecordView fakePayment(
  String id, {
  int satangs = 100000,
  CalendarDate? date,
  PaymentState state = PaymentState.confirmed,
  PaymentLedgerLink link = PaymentLedgerLink.none,
  String? linkedOperationId,
  bool reflectedInBalances = false,
  bool linkedExpenseVoided = false,
  bool receiptAttached = false,
  String? note,
  List<PaymentAllocationView> allocations = const [],
}) => PaymentRecordView(
  paymentId: id,
  revision: 1,
  state: state,
  amount: Money(thb, minorUnits: satangs),
  effectiveDate: EffectiveDate.dateOnly(
    date: date ?? day(2, 1),
    timeZoneId: bangkok,
    source: DateEvidenceSource.userEntered,
  ),
  note: note,
  ledgerLink: link,
  linkedOperationId: linkedOperationId == null
      ? null
      : OperationId(linkedOperationId),
  reflectedInBalances: reflectedInBalances,
  linkedExpenseVoided: linkedExpenseVoided,
  receiptAttached: receiptAttached,
  allocations: allocations,
);

PaymentHistoryResult fakePaymentPage(List<PaymentRecordView> payments) =>
    PaymentHistoryAvailable(
      PaymentHistoryPage(
        ledgerRevision: LedgerRevision(7),
        planningRevision: 3,
        payments: payments,
      ),
    );

PlanningDate _planningDate(CalendarDate date) => PlanningDate.tryOf(date)!;

/// One synthetic assessment view. Defaults: the provisional policy,
/// unapproved, not certified, with 004's label keys.
AssessmentReportView fakeAssessment(
  String id, {
  String policyId = 'provisional-2026.1',
  PolicyApprovalStatus policyStatus = PolicyApprovalStatus.unapproved,
  bool isCertified = false,
  List<String> labelKeys = planningLabelKeys,
  CalendarDate? anniversary,
  int? zakatSatangs = 1000000,
  int? remainingSatangs = 800000,
  String? withdrawnReason,
}) {
  final date = anniversary ?? day(1, 21);
  Money baht(int minor) => Money(thb, minorUnits: minor);
  return AssessmentReportView(
    snapshotId: id,
    supersedesSnapshotId: null,
    supersededBySnapshotId: null,
    withdrawnReason: withdrawnReason,
    policyId: policyId,
    policyStatus: policyStatus,
    isCertified: isCertified,
    conventionId: 'umm-al-qura',
    asOf: _planningDate(date),
    anniversary: _planningDate(date),
    hawlStart: _planningDate(day(1, 5)),
    evidence: 'meetsThreshold',
    policyStatusCode: 'dueProvisional',
    displayStatus: 'dueProvisional',
    reasons: const ['nisabMet'],
    inputIssues: const [],
    scope: [
      ScopeLineView(
        accountId: const AccountId('bank'),
        accountName: 'Synthetic bank',
        accountType: AccountType.bank,
        currency: thb,
        recordedValue: baht(40000000),
        selectionMode: SelectionMode.full,
        specifiedAmount: null,
        selectionFreshness: SelectionFreshness.fresh,
        contribution: baht(40000000),
        contributionStatus: ContributionStatus.included,
        wasRounded: false,
        lastValuationDate: null,
        anniversaryConfirmation: AnniversaryConfirmation.notRequired,
      ),
    ],
    benchmarks: const [],
    fxRates: const [],
    base: KnownAmount(baht(40000000)),
    threshold: baht(34000000),
    amountKind: zakatSatangs == null ? AmountKind.none : AmountKind.provisional,
    amount: zakatSatangs == null ? null : baht(zakatSatangs),
    wasRounded: false,
    formulaKey: 'rate-2.5',
    inputsDigest: 'a' * 64,
    allocatedTotal: baht(200000),
    remainingAfterUserAllocations: remainingSatangs == null
        ? null
        : baht(remainingSatangs),
    labelKeys: labelKeys,
  );
}

AssessmentReportResult fakeAssessmentPage(
  List<AssessmentReportView> assessments,
) => AssessmentReportAvailable(planningRevision: 3, assessments: assessments);
