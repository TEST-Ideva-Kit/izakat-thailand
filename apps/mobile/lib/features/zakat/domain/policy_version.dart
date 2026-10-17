/// Versioned calculation policies and the approval guard (FR-002).
///
/// A policy version is approved only with a complete record from a named,
/// qualified reviewer. `provisional-2026.1` is an UNAPPROVED engineering
/// proposal: nothing computed under it is a ruling or a certified
/// obligation. Historical versions are separate values and never mutated.
library;

import '../../../core/money/money.dart';
import '../../../core/time/effective_date.dart';
import 'hijri_calendar.dart';

enum PolicyStatus { unapproved, approved }

/// NIS-01/NIS-02: the reference metal. Silver is modelled, not used.
enum BenchmarkMetal { gold, silver }

/// NIS-06: threshold rounding.
enum ThresholdRounding { ceiling }

/// FXR-01: foreign contributions are rounded once each, half-up.
enum FxRounding { halfUpPerContribution }

/// PRC-02: the zakat amount is rounded once per assessment, half-up.
enum ZakatRounding { halfUpPerAssessment }

/// RCP-01 single hawl with itemised receipts. RCP-02 is documented only.
enum ReceiptRule { singleHawl }

/// Rule parameters of one policy version.
final class PolicyParameters {
  PolicyParameters({
    required this.metal,
    required this.nisabMassMg,
    required this.nisabPurity,
    required this.benchmarkValidityDays,
    required this.fxValidityDays,
    required this.zakatRate,
    this.thresholdRounding = ThresholdRounding.ceiling,
    this.fxRounding = FxRounding.halfUpPerContribution,
    this.zakatRounding = ZakatRounding.halfUpPerAssessment,
  }) {
    if (nisabMassMg <= 0 ||
        !nisabPurity.isPositive ||
        nisabPurity.compareTo(Ratio.ints(1, 1)) > 0 ||
        benchmarkValidityDays < 0 ||
        fxValidityDays != 0 ||
        !zakatRate.isPositive) {
      throw ArgumentError('Invalid policy parameters');
    }
  }

  final BenchmarkMetal metal;

  /// Nisab mass in milligrams of metal at [nisabPurity].
  final int nisabMassMg;
  final Ratio nisabPurity;

  /// NIS-05: a price is valid for this many days after its date.
  final int benchmarkValidityDays;

  /// FXR-01: rates apply on their own date only (must be 0 here).
  final int fxValidityDays;

  /// PRC-03: exact rate for a lunar year.
  final Ratio zakatRate;
  final ThresholdRounding thresholdRounding;
  final FxRounding fxRounding;
  final ZakatRounding zakatRounding;
}

/// The signed record of a qualified reviewer (T003 deferred gate).
final class ApprovalRecord {
  const ApprovalRecord({
    required this.reviewerName,
    required this.qualification,
    required this.approvalDate,
    required this.references,
    required this.approvedFixtureIds,
  });

  final String reviewerName;
  final String qualification;
  final CalendarDate approvalDate;
  final List<String> references;
  final List<String> approvedFixtureIds;

  bool get isComplete =>
      reviewerName.trim().isNotEmpty &&
      qualification.trim().isNotEmpty &&
      references.isNotEmpty &&
      references.every((r) => r.trim().isNotEmpty) &&
      approvedFixtureIds.isNotEmpty;
}

/// One immutable policy version.
final class PolicyVersion {
  PolicyVersion._({
    required this.id,
    required this.status,
    required this.parameters,
    required this.calendarConvention,
    required this.approval,
  });

  /// A draft or proposal. It never carries an approval record.
  factory PolicyVersion.unapproved({
    required String id,
    required PolicyParameters parameters,
    required String calendarConvention,
  }) => PolicyVersion._(
    id: id,
    status: PolicyStatus.unapproved,
    parameters: parameters,
    calendarConvention: calendarConvention,
    approval: null,
  );

  /// An approved version. Throws [ArgumentError] without a complete record:
  /// approval is impossible without reviewer metadata. The unapproved
  /// proposal's ID can never be approved; a later version gets a new ID.
  factory PolicyVersion.approved({
    required String id,
    required PolicyParameters parameters,
    required String calendarConvention,
    required ApprovalRecord? approval,
  }) {
    if (id == provisionalPolicyId) {
      throw ArgumentError.value(
        id,
        'id',
        'the unapproved proposal is never approved in place',
      );
    }
    if (approval == null || !approval.isComplete) {
      throw ArgumentError.value(
        approval,
        'approval',
        'an approved version needs a complete reviewer record',
      );
    }
    return PolicyVersion._(
      id: id,
      status: PolicyStatus.approved,
      parameters: parameters,
      calendarConvention: calendarConvention,
      approval: approval,
    );
  }

  final String id;
  final PolicyStatus status;
  final PolicyParameters parameters;
  final String calendarConvention;
  final ApprovalRecord? approval;

  ReceiptRule get receiptRule => ReceiptRule.singleHawl;

  bool get isApproved => status == PolicyStatus.approved;
}

/// ID of the UNAPPROVED proposal [provisional2026_1].
const String provisionalPolicyId = 'provisional-2026.1';

/// The UNAPPROVED engineering proposal of 2026-10-17. Reviewer: none.
/// Approval date: none. Every rule is OPEN.
final PolicyVersion provisional2026_1 = PolicyVersion.unapproved(
  id: provisionalPolicyId,
  calendarConvention: tabularCivilConvention,
  parameters: PolicyParameters(
    metal: BenchmarkMetal.gold,
    nisabMassMg: 85000,
    nisabPurity: Ratio.ints(1, 1),
    benchmarkValidityDays: 30,
    fxValidityDays: 0,
    zakatRate: Ratio.ints(1, 40),
  ),
);
