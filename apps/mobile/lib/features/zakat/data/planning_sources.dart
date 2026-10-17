/// Adapters of the 005 ports (004 T014): payment history and saved
/// assessments read from the encrypted dataset through the planning
/// repository, one consistent transaction per call.
///
/// They are read-only and gated only by the 002 unlock and storage state
/// (saved records stay readable for reports and backup whatever the
/// availability guard says). While the dataset is locked, closed or failed
/// they return `storageUnavailable`. They never return an amount still to
/// be paid or any platform text. No Flutter import.
library;

import '../../../core/money/currency_registry.dart';
import '../../../core/money/money.dart';
import '../../../core/time/effective_date.dart';
import '../../ledger/application/ports.dart';
import '../../ledger/data/ledger_mapping.dart';
import '../application/payments.dart';
import '../application/planning_commands.dart';
import '../application/planning_models.dart';
import '../application/planning_ports.dart';
import '../application/policy_evaluator.dart';
import '../application/snapshots.dart';
import '../domain/policy_version.dart';
import 'planning_repository.dart';

/// Reads the ledger and planning state of the open session, or null while
/// the dataset is locked, closed or failed.
Future<PlanningRead?> _read(LedgerStoreAccess store, Clock clock) async {
  final session = store.session;
  if (session == null || !session.isOpen) return null;
  try {
    return await PlanningRepository(session.repository)
        .read(today: clock.today(), recordedAtUtc: clock.nowUtc());
  } on Object {
    return null;
  }
}

bool _inRange(CalendarDate date, CalendarDate? from, CalendarDate? to) =>
    !(from != null && date.isBefore(from)) && !(to != null && date.isAfter(to));

final class LedgerPaymentHistorySource implements PaymentHistorySource {
  LedgerPaymentHistorySource(this._store, {required this._clock});

  final LedgerStoreAccess _store;
  final Clock _clock;

  @override
  Future<PaymentHistoryResult> readPaymentHistory(
    PaymentHistoryQuery query,
  ) async {
    final read = await _read(_store, _clock);
    if (read == null) {
      return const PaymentHistoryUnavailable(
        PlanningSourceUnavailable.storageUnavailable,
      );
    }
    final state = read.planning;
    final context = read.ledger.context;
    return PaymentHistoryAvailable(
      PaymentHistoryPage(
        ledgerRevision: read.ledgerRevision,
        planningRevision: read.planningRevision,
        payments: [
          for (final head in currentPayments(state.payments))
            if ((query.includeVoided || head.isConfirmed) &&
                _inRange(head.effectiveDate.date, query.from, query.to))
              () {
                final linked = head.linkedOperationId;
                final ledger = paymentLedgerState(
                  head,
                  linked == null ? null : context.tipOf(linked),
                );
                return PaymentRecordView(
                  paymentId: head.paymentId,
                  revision: head.revision,
                  state: head.state,
                  amount: head.amount,
                  effectiveDate: head.effectiveDate,
                  note: head.note,
                  ledgerLink: head.ledgerLink,
                  linkedOperationId: linked,
                  reflectedInBalances: ledger.reflectedInBalances,
                  linkedExpenseVoided: ledger.linkedExpenseVoided,
                  receiptAttached: false,
                  allocations: [
                    for (final a in state.allocations)
                      if (a.paymentId == head.paymentId)
                        PaymentAllocationView(
                          snapshotId: a.snapshotId,
                          amount: a.amount,
                          state: _allocationState(a, state.allocations),
                          advancePaymentReview:
                              a.reviewNote ==
                              AllocationReviewNote.advancePayment,
                        ),
                  ],
                );
              }(),
        ],
      ),
    );
  }
}

/// An allocation row is withdrawn when it is a withdrawal or a later row
/// withdraws it.
AllocationState _allocationState(
  PaymentAllocation a,
  List<PaymentAllocation> all,
) => a.state == AllocationState.withdrawn || all.any((o) => o.priorId == a.id)
    ? AllocationState.withdrawn
    : AllocationState.active;

final class LedgerAssessmentReportSource implements AssessmentReportSource {
  LedgerAssessmentReportSource(this._store, {required this._clock});

  final LedgerStoreAccess _store;
  final Clock _clock;

  @override
  Future<AssessmentReportResult> readAssessments(
    AssessmentReportQuery query,
  ) async {
    final read = await _read(_store, _clock);
    if (read == null) {
      return const AssessmentReportUnavailable(
        PlanningSourceUnavailable.storageUnavailable,
      );
    }
    final state = read.planning;
    final selected =
        [
          for (final s in state.snapshots)
            if (_inRange(
                  s.snapshot.asOfDate,
                  query.anniversaryFrom,
                  query.anniversaryTo,
                ) &&
                (query.includeWithdrawn || !s.isWithdrawn) &&
                (query.includeSuperseded || state.supersederOf(s.id) == null))
              s,
        ]..sort((a, b) {
          final byDate = a.snapshot.asOfDate.compareTo(b.snapshot.asOfDate);
          return byDate != 0 ? byDate : a.id.compareTo(b.id);
        });
    final List<AssessmentReportView> views;
    try {
      views = [for (final s in selected) _view(s, state)];
    } on LedgerDataCorrupt {
      return const AssessmentReportUnavailable(
        PlanningSourceUnavailable.storageUnavailable,
      );
    }
    return AssessmentReportAvailable(
      planningRevision: read.planningRevision,
      assessments: views,
    );
  }

  @override
  Future<Set<String>> referencedPolicyIds() async {
    final session = _store.session;
    if (session == null || !session.isOpen) {
      throw const PlanningSourceException(
        PlanningSourceUnavailable.storageUnavailable,
      );
    }
    try {
      return await PlanningRepository(session.repository).referencedPolicyIds();
    } on Object {
      throw const PlanningSourceException(
        PlanningSourceUnavailable.storageUnavailable,
      );
    }
  }
}

/// The 002 evidence ID behind a policy-input rate ID (`fx:<id>`, the
/// assembler's namespace); implied-transfer rate IDs are kept as they are.
String _ledgerEvidenceId(String policyRateId) =>
    policyRateId.startsWith('fx:') ? policyRateId.substring(3) : policyRateId;

Money _money(Currency currency, int minor) =>
    Money(currency, minorUnits: minor);

/// The approval status of [stored]'s policy as this build implements it.
/// A stored status that contradicts it is corrupt (`LedgerDataCorrupt`).
PolicyApprovalStatus _policyStatusOf(StoredSnapshot stored) {
  final policy = policyById(stored.snapshot.policyId);
  if (policy == null) return PolicyApprovalStatus.unknownToBuild;
  if (stored.storedPolicyStatus != policy.status.name) {
    throw const LedgerDataCorrupt('policyStatus');
  }
  return switch (policy.status) {
    PolicyStatus.approved => PolicyApprovalStatus.approved,
    PolicyStatus.unapproved => PolicyApprovalStatus.unapproved,
  };
}

AssessmentReportView _view(StoredSnapshot stored, PlanningState state) {
  final s = stored.snapshot;
  final thb = s.currency;
  final summary = summarizeAllocations(s, state.allocations, state.payments);
  return AssessmentReportView(
    snapshotId: s.id,
    supersedesSnapshotId: s.supersedesId,
    supersededBySnapshotId: state.supersederOf(s.id)?.id,
    withdrawnReason: stored.withdrawnReason,
    policyId: s.policyId,
    policyStatus: _policyStatusOf(stored),
    isCertified: s.isCertified,
    conventionId: s.conventionId,
    asOf: s.anniversary,
    anniversary: s.anniversary,
    hawlStart: s.hawlStart,
    evidence: s.evidence?.name,
    policyStatusCode: s.policyStatusCode?.name,
    displayStatus: s.displayStatus.name,
    reasons: [for (final r in s.reasons) r.name],
    inputIssues: [for (final i in s.inputIssues) i.code.name],
    scope: [
      for (final c in s.contributions)
        ScopeLineView(
          accountId: c.accountId,
          accountName: c.accountNameAtSave,
          accountType: c.accountType,
          currency: c.currency,
          recordedValue: c.ownedMinor == null
              ? null
              : _money(c.currency, c.ownedMinor!),
          selectionMode: c.selectionMode,
          specifiedAmount: c.specifiedMinor == null
              ? null
              : _money(c.currency, c.specifiedMinor!),
          selectionFreshness: c.selectionFreshness,
          contribution: c.contributionMinor == null
              ? null
              : _money(thb, c.contributionMinor!),
          contributionStatus: c.contributionStatus,
          wasRounded: c.wasRounded,
          lastValuationDate: c.lastValuationDate,
          anniversaryConfirmation: c.anniversaryConfirmation,
        ),
    ],
    benchmarks: [
      for (final b in s.benchmarksUsed)
        BenchmarkEvidenceView(
          pointDate: b.pointDate,
          priceDate: b.priceDate,
          price: b.price,
          unitMassMg: b.unitMassMg,
          purity: b.purity,
          source: b.source,
          userSupplied: b.userSupplied,
        ),
    ],
    fxRates: [
      for (final c in s.contributions)
        if (c.fxEvidenceId != null && c.fxRate != null)
          FxEvidenceUsedView(
            accountId: c.accountId,
            evidenceId: _ledgerEvidenceId(c.fxEvidenceId!),
            rate: c.fxRate!,
          ),
    ],
    base: switch (s.baseKind) {
      SnapshotBaseKind.complete => KnownAmount(_money(thb, s.baseMinor!)),
      SnapshotBaseKind.subtotal => SubtotalAmount(
        _money(thb, s.knownSubtotalMinor!),
        const [],
      ),
      SnapshotBaseKind.unknown => const UnknownAmount(),
    },
    threshold: s.thresholdMinor == null ? null : _money(thb, s.thresholdMinor!),
    amountKind: s.amountKind,
    amount: s.zakatMinor == null ? null : _money(thb, s.zakatMinor!),
    wasRounded: s.wasRounded,
    formulaKey: s.formulaKey,
    inputsDigest: s.inputsDigest,
    allocatedTotal: summary.allocatedTotal,
    remainingAfterUserAllocations: summary.remainingAfterYourAllocations,
    labelKeys: s.labelKeys,
  );
}
