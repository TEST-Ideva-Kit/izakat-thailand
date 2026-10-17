/// The provisional zakat amount of an assessment (PRC-02, PRC-03).
///
/// `amount = roundHalfUp(base × rate)` with the exact rational kept and the
/// rounding disclosed. Rounding happens once, on the whole selected base.
/// No debt, earmark or other deduction exists under `provisional-2026.1`
/// (DEB-01, DEB-02). The result is a planning estimate, not an obligation.
library;

import '../../../core/money/money.dart';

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
