/// The provisional zakat amount of an assessment (PRC-02, PRC-03).
///
/// `amount = roundHalfUp(base × rate)` with the exact rational kept and the
/// rounding disclosed. Rounding happens once, on the whole selected base.
/// No debt, earmark or other deduction exists under `provisional-2026.1`
/// (DEB-01, DEB-02). The result is a planning estimate, not an obligation.
library;

import '../../../core/money/money.dart';
import 'policy_result.dart';
import 'policy_version.dart';
import 'selected_base.dart';

final class ZakatEstimate {
  const ZakatEstimate({
    required this.amount,
    required this.exact,
    required this.wasRounded,
  });

  /// Rounded once, half-up, in the base's minor units.
  final Money amount;

  /// Exact rational minor units before rounding.
  final Ratio exact;
  final bool wasRounded;
}

/// Applies [rate] to [base] once. A negative base is rejected; overflow is
/// reported, never wrapped.
MoneyResult<ZakatEstimate> estimateZakat(Money base, Ratio rate) {
  if (base.isNegative || !rate.isPositive) {
    return const MoneyFailure(MoneyErrorCode.invalidFormat);
  }
  return switch (base.multiplyByRatio(rate)) {
    MoneyOk(:final value) => MoneyOk(
      ZakatEstimate(
        amount: value.value,
        exact: value.exactMinorUnits,
        wasRounded: value.wasRounded,
      ),
    ),
    MoneyFailure(:final code) => MoneyFailure(code),
  };
}

/// Stable identifier of the recorded formula.
const String estimateFormulaId = 'base_after_adjustments_x_rate';

/// Never a definitive amount due: there is no such kind.
enum EstimateKind { provisional, needsReview, labelledSubtotal, noEstimate }

enum EstimateOpenItem {
  anniversaryUnconfirmed,
  evidenceIncomplete,
  baseUnknown,
  policyUnapproved,
}

enum AdjustmentRejection {
  duplicate,
  unjustified,
  invalidAmount,
  currencyMismatch,
  exceedsBase,
  arithmetic,
}

/// An itemised deduction, valid only with a policy justification.
final class EstimateAdjustment {
  const EstimateAdjustment({
    required this.id,
    required this.amount,
    required this.policyJustification,
  });

  final String id;

  /// Positive magnitude subtracted from the base.
  final Money amount;
  final String policyJustification;
}

final class EstimateResult {
  const EstimateResult({
    required this.kind,
    required this.formulaId,
    required this.policyId,
    required this.policyApproved,
    required this.rate,
    required this.adjustments,
    required this.openItems,
    required this.reasons,
    this.selectedBase,
    this.adjustedBase,
    this.estimate,
    this.knownSubtotal,
  });

  final EstimateKind kind;
  final String formulaId;
  final String policyId;
  final bool policyApproved;
  final Ratio rate;
  final List<EstimateAdjustment> adjustments;
  final List<EstimateOpenItem> openItems;
  final List<ReviewReason> reasons;
  final Money? selectedBase;
  final Money? adjustedBase;
  final ZakatEstimate? estimate;
  final Money? knownSubtotal;

  /// An estimate is never a definitive amount due.
  bool get isDefinitivelyDue => false;
}

sealed class EstimateOutcome {
  const EstimateOutcome();
}

final class EstimateAccepted extends EstimateOutcome {
  const EstimateAccepted(this.result);

  final EstimateResult result;
}

final class EstimateRejected extends EstimateOutcome {
  const EstimateRejected(this.reason);

  final AdjustmentRejection reason;
}

/// (selected base - itemised adjustments) x policy rate, rounded once.
/// No deduction exists unless one is passed, justified and unique.
EstimateOutcome buildZakatEstimate({
  required SelectedBase base,
  required PolicyVersion policy,
  required EvidenceQuality evidence,
  required bool anniversaryConfirmed,
  List<EstimateAdjustment> adjustments = const [],
}) {
  final currency = switch (base) {
    KnownBase(:final total) => total.currency,
    UnknownBase(:final knownSubtotal) => knownSubtotal.currency,
  };
  final seen = <String>{};
  for (final item in adjustments) {
    if (item.id.trim().isEmpty || item.policyJustification.trim().isEmpty) {
      return const EstimateRejected(AdjustmentRejection.unjustified);
    }
    if (!seen.add(item.id)) {
      return const EstimateRejected(AdjustmentRejection.duplicate);
    }
    if (item.amount.currency != currency) {
      return const EstimateRejected(AdjustmentRejection.currencyMismatch);
    }
    if (!item.amount.isPositive) {
      return const EstimateRejected(AdjustmentRejection.invalidAmount);
    }
  }
  final rate = policy.parameters.zakatRate;
  EstimateResult make(
    EstimateKind kind,
    List<EstimateOpenItem> open, {
    List<ReviewReason> reasons = const [],
    Money? selected,
    Money? adjusted,
    ZakatEstimate? estimate,
    Money? subtotal,
  }) => EstimateResult(
    kind: kind,
    formulaId: estimateFormulaId,
    policyId: policy.id,
    policyApproved: policy.isApproved,
    rate: rate,
    adjustments: List.unmodifiable(adjustments),
    openItems: List.unmodifiable(open),
    reasons: List.unmodifiable(reasons),
    selectedBase: selected,
    adjustedBase: adjusted,
    estimate: estimate,
    knownSubtotal: subtotal,
  );

  switch (base) {
    case UnknownBase():
      final open = [
        EstimateOpenItem.baseUnknown,
        if (!anniversaryConfirmed) EstimateOpenItem.anniversaryUnconfirmed,
        if (!policy.isApproved) EstimateOpenItem.policyUnapproved,
      ];
      if (base.contributions.isEmpty) {
        return EstimateAccepted(
          make(EstimateKind.noEstimate, open, reasons: base.reasons),
        );
      }
      return EstimateAccepted(
        make(
          EstimateKind.labelledSubtotal,
          open,
          reasons: base.reasons,
          subtotal: base.knownSubtotal,
        ),
      );
    case KnownBase():
      final sum = Money.sum(currency, adjustments.map((a) => a.amount));
      if (sum is! MoneyOk<Money>) {
        return const EstimateRejected(AdjustmentRejection.arithmetic);
      }
      final left = base.total.minus(sum.value);
      if (left is! MoneyOk<Money>) {
        return const EstimateRejected(AdjustmentRejection.arithmetic);
      }
      if (left.value.isNegative) {
        return const EstimateRejected(AdjustmentRejection.exceedsBase);
      }
      final computed = estimateZakat(left.value, rate);
      if (computed is! MoneyOk<ZakatEstimate>) {
        return const EstimateRejected(AdjustmentRejection.arithmetic);
      }
      final evidenceOk =
          evidence == EvidenceQuality.supportedByRecords ||
          evidence == EvidenceQuality.userAttested;
      final open = [
        if (!anniversaryConfirmed) EstimateOpenItem.anniversaryUnconfirmed,
        if (!evidenceOk) EstimateOpenItem.evidenceIncomplete,
        if (!policy.isApproved) EstimateOpenItem.policyUnapproved,
      ];
      final review = !anniversaryConfirmed || !evidenceOk;
      return EstimateAccepted(
        make(
          review ? EstimateKind.needsReview : EstimateKind.provisional,
          open,
          selected: base.total,
          adjusted: left.value,
          estimate: computed.value,
        ),
      );
  }
}
