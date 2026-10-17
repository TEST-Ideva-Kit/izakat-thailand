/// Selected-base assembly at one evaluation point (SCO-01..03, OWN-01..06,
/// FXR-01..02, INV-02).
///
/// Full uses the owned balance; a fresh specified amount uses that amount;
/// excluded is an explicit, visible zero; undecided, missing selection
/// history and a stale specified amount are unknown. A specified amount
/// above the owned balance no longer matches it and is stale. A negative
/// owned balance under full is unknown (`negativeBalance`, OWN-07): it is
/// clamped out of the subtotal and never lowers the base, because that
/// would be an automatic debt deduction (DEB-01). A non-zero foreign
/// contribution needs a rate dated exactly on the point and is rounded once,
/// half-up; several different same-date rates are `conflictingFxRates`. An
/// unknown contribution makes the base unknown: only a labelled known
/// subtotal is returned, never a base, and nothing defaults to zero.
library;

import '../../../core/money/currency_registry.dart';
import '../../../core/money/money.dart';
import '../../../core/money/rate_evidence.dart';
import '../../../core/time/effective_date.dart';
import '../../ledger/domain/selections.dart';
import 'policy_result.dart';

/// One account's state at a point, as the evaluator replayed it.
final class AccountPosition {
  const AccountPosition({
    required this.accountId,
    required this.currency,
    required this.owned,
    required this.mode,
    this.specified,
    this.specifiedStale = false,
    this.isInvestment = false,
    this.restrictedOrDisputed = false,
  });

  final String accountId;
  final Currency currency;

  /// Closing owned balance in [currency].
  final Money owned;

  /// Null when no selection is effective on the point (SCO-03).
  final SelectionMode? mode;
  final Money? specified;
  final bool specifiedStale;
  final bool isInvestment;
  final bool restrictedOrDisputed;
}

/// One account's contribution, before and after conversion.
final class BaseContribution {
  const BaseContribution({
    required this.accountId,
    required this.mode,
    required this.original,
    required this.converted,
    required this.rate,
    required this.wasRounded,
    required this.isInvestment,
    required this.restrictedOrDisputed,
  });

  final String accountId;
  final SelectionMode mode;

  /// The owned or specified amount, or zero when excluded.
  final Money original;

  /// In the reporting currency.
  final Money converted;

  /// Null for reporting-currency or zero contributions.
  final RateEvidence? rate;
  final bool wasRounded;
  final bool isInvestment;
  final bool restrictedOrDisputed;
}

sealed class SelectedBase {
  const SelectedBase(this.contributions);

  /// Known contributions, sorted by account ID.
  final List<BaseContribution> contributions;
}

final class KnownBase extends SelectedBase {
  const KnownBase({
    required this.total,
    required this.investmentPart,
    required this.flaggedPart,
    required List<BaseContribution> contributions,
  }) : super(contributions);

  final Money total;

  /// Sum of investment-account contributions (INV-02).
  final Money investmentPart;

  /// Sum of restricted or disputed contributions (OWN-05).
  final Money flaggedPart;

  /// The total with every investment contribution zeroed; null if it is
  /// outside the int64 minor-unit range.
  Money? get withoutInvestments => switch (total.minus(investmentPart)) {
    MoneyOk(:final value) => value,
    MoneyFailure() => null,
  };

  /// Reasons whose zeroing would change the nisab comparison against
  /// [threshold], in RES-01 order. Compared in wide (BigInt) arithmetic.
  List<ReviewReason> sensitivityReasons(Money threshold) {
    final limit = threshold.wideMinorUnits;
    final meets = total.wideMinorUnits >= limit;
    bool changes(Money part) =>
        !part.isZero &&
        (total.wideMinorUnits - part.wideMinorUnits >= limit) != meets;
    return [
      if (changes(investmentPart)) ReviewReason.declaredInvestment,
      if (changes(flaggedPart)) ReviewReason.restrictedOrDisputed,
    ];
  }
}

final class UnknownBase extends SelectedBase {
  const UnknownBase({
    required this.knownSubtotal,
    required this.unconverted,
    required this.reasons,
    required List<BaseContribution> contributions,
  }) : super(contributions);

  /// Sum of the known contributions. Never the base.
  final Money knownSubtotal;

  /// Per-currency amounts that could not be converted, sorted by code.
  final List<Money> unconverted;

  /// In RES-01 order; never empty.
  final List<ReviewReason> reasons;
}

/// Assembles the base from [positions]. Rates are looked up for each date
/// of [rateDates] in turn; the evaluator passes only the point itself, and
/// the cause test passes the previous point then the current one.
MoneyResult<SelectedBase> assembleSelectedBase({
  required Iterable<AccountPosition> positions,
  required Currency reporting,
  required RateTable rates,
  required List<CalendarDate> rateDates,
}) {
  final sorted = positions.toList()
    ..sort((a, b) => a.accountId.compareTo(b.accountId));
  final contributions = <BaseContribution>[];
  final reasons = <ReviewReason>{};
  final unconverted = <String, (Currency, BigInt)>{};
  var total = BigInt.zero;
  var investment = BigInt.zero;
  var flagged = BigInt.zero;

  for (final position in sorted) {
    final Money original;
    switch (position.mode) {
      case null || SelectionMode.undecided:
        reasons.add(ReviewReason.undecidedSelection);
        continue;
      case SelectionMode.specified:
        final specified = position.specified;
        if (specified == null ||
            position.specifiedStale ||
            specified.currency != position.currency ||
            specified.isNegative ||
            specified.minorUnits > position.owned.minorUnits) {
          reasons.add(ReviewReason.staleSelection);
          continue;
        }
        original = specified;
      case SelectionMode.excluded:
        original = Money.zero(position.currency);
      case SelectionMode.full:
        if (position.owned.isNegative) {
          reasons.add(ReviewReason.negativeBalance);
          continue;
        }
        original = position.owned;
    }

    Money converted;
    RateEvidence? evidence;
    var wasRounded = false;
    if (original.currency == reporting) {
      converted = original;
    } else if (original.isZero) {
      converted = Money.zero(reporting);
    } else {
      RateFound? found;
      var conflict = false;
      for (final day in rateDates) {
        final lookup = rates.lookup(original.currency, reporting, day);
        if (lookup is RateFound) {
          found = lookup;
          break;
        }
        if (lookup is RateConflict) conflict = true;
      }
      if (found == null) {
        reasons.add(
          conflict
              ? ReviewReason.conflictingFxRates
              : ReviewReason.missingFxRate,
        );
        final code = original.currency.code;
        final prior = unconverted[code]?.$2 ?? BigInt.zero;
        unconverted[code] = (
          original.currency,
          prior + original.wideMinorUnits,
        );
        continue;
      }
      switch (found.rate.convert(original)) {
        case MoneyOk(:final value):
          converted = value.converted;
          wasRounded = value.wasRounded;
          evidence = found.evidence;
        case MoneyFailure(:final code):
          return MoneyFailure(code);
      }
    }

    contributions.add(
      BaseContribution(
        accountId: position.accountId,
        mode: position.mode!,
        original: original,
        converted: converted,
        rate: evidence,
        wasRounded: wasRounded,
        isInvestment: position.isInvestment,
        restrictedOrDisputed: position.restrictedOrDisputed,
      ),
    );
    total += converted.wideMinorUnits;
    if (position.isInvestment) investment += converted.wideMinorUnits;
    if (position.restrictedOrDisputed) flagged += converted.wideMinorUnits;
  }

  final totalMoney = Money.fromMinor(reporting, total);
  if (totalMoney is MoneyFailure<Money>) return MoneyFailure(totalMoney.code);
  final known = (totalMoney as MoneyOk<Money>).value;

  if (reasons.isNotEmpty) {
    final missing = <Money>[];
    for (final code in unconverted.keys.toList()..sort()) {
      final (currency, amount) = unconverted[code]!;
      final money = Money.fromMinor(currency, amount);
      if (money is MoneyFailure<Money>) return MoneyFailure(money.code);
      missing.add((money as MoneyOk<Money>).value);
    }
    return MoneyOk(
      UnknownBase(
        knownSubtotal: known,
        unconverted: List.unmodifiable(missing),
        reasons: List.unmodifiable(ReviewReason.values.where(reasons.contains)),
        contributions: List.unmodifiable(contributions),
      ),
    );
  }
  final investmentPart = Money.fromMinor(reporting, investment);
  final flaggedPart = Money.fromMinor(reporting, flagged);
  if (investmentPart is MoneyFailure<Money>) {
    return MoneyFailure(investmentPart.code);
  }
  if (flaggedPart is MoneyFailure<Money>) return MoneyFailure(flaggedPart.code);
  return MoneyOk(
    KnownBase(
      total: known,
      investmentPart: (investmentPart as MoneyOk<Money>).value,
      flaggedPart: (flaggedPart as MoneyOk<Money>).value,
      contributions: List.unmodifiable(contributions),
    ),
  );
}
