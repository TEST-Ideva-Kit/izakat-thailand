/// Dated user selections of amounts to consider later.
///
/// A selection is the user's own choice, not an eligibility or exemption
/// ruling. Full follows the resolved owned balance; excluded is an explicit
/// zero; undecided and missing history are unknown, never zero. A specified
/// amount is bound to a balance fingerprint and becomes stale on any change
/// to the balance's contributing revisions, even if the number returns to its
/// prior value.
library;

import '../../../core/money/currency_registry.dart';
import '../../../core/money/money.dart';
import '../../../core/time/effective_date.dart';
import 'accounts.dart';
import 'ledger_models.dart';

enum SelectionMode { full, specified, excluded, undecided }

/// Identity of the owned balance a specified amount was confirmed against.
final class BalanceFingerprint {
  BalanceFingerprint._(
    this.accountId,
    this.currency,
    this.ownedMinorUnits,
    List<String> contributors,
  ) : contributors = List.unmodifiable(contributors);

  factory BalanceFingerprint.of(AccountId accountId, KnownBalance balance) =>
      BalanceFingerprint._(
        accountId,
        balance.amount.currency,
        balance.amount.minorUnits,
        balance.contributors,
      );

  final AccountId accountId;
  final Currency currency;
  final int ownedMinorUnits;

  /// Sorted operation revision tokens included in the balance.
  final List<String> contributors;

  String get canonical =>
      '${accountId.value}|${currency.code}:${currency.minorDigits}|'
      '$ownedMinorUnits|${contributors.join(',')}';

  @override
  bool operator ==(Object other) =>
      other is BalanceFingerprint && other.canonical == canonical;

  @override
  int get hashCode => canonical.hashCode;
}

/// One immutable, dated selection choice.
final class SelectionRevision {
  const SelectionRevision({
    required this.id,
    required this.accountId,
    required this.currency,
    required this.effectiveDate,
    required this.mode,
    required this.recordedAtUtc,
    this.specifiedAmount,
    this.rationale,
    this.priorRevisionId,
    this.fingerprint,
  });

  final String id;
  final AccountId accountId;
  final Currency currency;
  final EffectiveDate effectiveDate;
  final SelectionMode mode;
  final Money? specifiedAmount;
  final String? rationale;

  /// The revision this one supersedes. Once this revision applies (its
  /// effective date has arrived) the prior never governs again, even on
  /// dates the correction is backdated to cover.
  final String? priorRevisionId;

  /// Balance identity at confirmation; null when the balance was unknown.
  final BalanceFingerprint? fingerprint;

  /// Audit metadata only.
  final DateTime recordedAtUtc;
}

/// Validates a selection against the owned [balance] at its effective date.
Validated<SelectionRevision> confirmSelection({
  required String id,
  required Account account,
  required EffectiveDate effectiveDate,
  required SelectionMode mode,
  required AccountBalance balance,
  required DateTime recordedAtUtc,
  Money? specifiedAmount,
  String? rationale,
  String? priorRevisionId,
}) {
  FieldError amountError(FieldErrorCode code) =>
      FieldError('specifiedAmount', code);

  if (!isValidStableId(id)) {
    return const Invalid([FieldError('id', FieldErrorCode.invalidStableId)]);
  }
  if (mode != SelectionMode.specified) {
    if (specifiedAmount != null) {
      return Invalid([amountError(FieldErrorCode.notAllowedForMode)]);
    }
  } else {
    if (specifiedAmount == null) {
      return Invalid([amountError(FieldErrorCode.required)]);
    }
    if (specifiedAmount.currency != account.currency) {
      return Invalid([amountError(FieldErrorCode.currencyMismatch)]);
    }
    if (specifiedAmount.isNegative) {
      return Invalid([amountError(FieldErrorCode.mustBeNonNegative)]);
    }
    if (balance is! KnownBalance) {
      return Invalid([amountError(FieldErrorCode.unknownBalance)]);
    }
    if (specifiedAmount.compareTo(balance.amount) > 0) {
      return Invalid([amountError(FieldErrorCode.exceedsOwnedBalance)]);
    }
  }
  final trimmedRationale = rationale?.trim();
  return Valid(
    SelectionRevision(
      id: id,
      accountId: account.id,
      currency: account.currency,
      effectiveDate: effectiveDate,
      mode: mode,
      specifiedAmount: specifiedAmount,
      rationale: trimmedRationale == null || trimmedRationale.isEmpty
          ? null
          : trimmedRationale,
      priorRevisionId: priorRevisionId,
      fingerprint: balance is KnownBalance
          ? BalanceFingerprint.of(account.id, balance)
          : null,
      recordedAtUtc: recordedAtUtc,
    ),
  );
}

/// The value a selection contributes as of a date.
sealed class SelectionValue {
  const SelectionValue();
}

/// A current amount from a full or still-fresh specified selection.
final class SelectedAmount extends SelectionValue {
  const SelectedAmount(this.amount, this.mode);

  final Money amount;
  final SelectionMode mode;
}

/// Explicitly excluded by the user: a deliberate zero, not an exemption.
final class ExcludedByUser extends SelectionValue {
  const ExcludedByUser(this.amount);

  final Money amount;
}

final class UndecidedSelection extends SelectionValue {
  const UndecidedSelection();
}

/// A specified amount whose balance changed since confirmation. Inspectable,
/// but not part of a current known subtotal until reconfirmed.
final class StaleSpecified extends SelectionValue {
  const StaleSpecified(this.lastConfirmed);

  final Money lastConfirmed;
}

/// Full or specified, but the owned balance is unknown.
final class SelectionBalanceUnknown extends SelectionValue {
  const SelectionBalanceUnknown(this.mode);

  final SelectionMode mode;
}

/// No selection history covers the date.
final class NoSelection extends SelectionValue {
  const NoSelection();
}

/// Same-date choices that do not form one revision chain.
final class ConflictingSelections extends SelectionValue {
  ConflictingSelections(List<String> revisionIds)
    : revisionIds = List.unmodifiable(revisionIds);

  final List<String> revisionIds;
}

/// Evaluates one account's selection [history] as of [asOf], given the
/// owned [balance] at that date.
SelectionValue evaluateSelection({
  required List<SelectionRevision> history,
  required AccountBalance balance,
  required CalendarDate asOf,
}) {
  final SelectionRevision active;
  switch (_govern(history, asOf)) {
    case _NoneApplies():
      return const NoSelection();
    case _Conflict(:final ids):
      return ConflictingSelections(ids);
    case _Governs(:final revision):
      active = revision;
  }

  switch (active.mode) {
    case SelectionMode.undecided:
      return const UndecidedSelection();
    case SelectionMode.excluded:
      return ExcludedByUser(Money.zero(active.currency));
    case SelectionMode.full:
      return balance is KnownBalance
          ? SelectedAmount(balance.amount, SelectionMode.full)
          : const SelectionBalanceUnknown(SelectionMode.full);
    case SelectionMode.specified:
      if (balance is! KnownBalance) {
        return const SelectionBalanceUnknown(SelectionMode.specified);
      }
      final amount = active.specifiedAmount!;
      if (BalanceFingerprint.of(active.accountId, balance) !=
          active.fingerprint) {
        return StaleSpecified(amount);
      }
      return SelectedAmount(amount, SelectionMode.specified);
  }
}

/// The one revision governing [asOf], or null when none applies or
/// same-date choices conflict. A new choice made on the same date names it
/// as its `priorRevisionId` so it replaces rather than conflicts with it.
SelectionRevision? governingSelection({
  required List<SelectionRevision> history,
  required CalendarDate asOf,
}) => switch (_govern(history, asOf)) {
  _Governs(:final revision) => revision,
  _NoneApplies() || _Conflict() => null,
};

/// Reconfirms the specified amount governing [effectiveDate] against the
/// owned [balance] on that date. The user supplies the amount again; nothing
/// is carried forward, scaled or clamped. Earlier revisions are kept.
Validated<SelectionRevision> reconfirmSpecified({
  required String id,
  required Account account,
  required List<SelectionRevision> history,
  required EffectiveDate effectiveDate,
  required Money specifiedAmount,
  required AccountBalance balance,
  required DateTime recordedAtUtc,
  String? rationale,
}) {
  final prior = governingSelection(history: history, asOf: effectiveDate.date);
  if (prior == null ||
      prior.accountId != account.id ||
      prior.mode != SelectionMode.specified) {
    return const Invalid([
      FieldError('priorRevisionId', FieldErrorCode.invalidLink),
    ]);
  }
  return confirmSelection(
    id: id,
    account: account,
    effectiveDate: effectiveDate,
    mode: SelectionMode.specified,
    balance: balance,
    recordedAtUtc: recordedAtUtc,
    specifiedAmount: specifiedAmount,
    rationale: rationale,
    priorRevisionId: prior.id,
  );
}

/// Why an account's selection leaves a comparison incomplete.
enum SelectionGap { undecided, stale, balanceUnknown, missing, conflicting }

/// The gap in [value], or null when its contribution is resolved.
SelectionGap? selectionGap(SelectionValue value) => switch (value) {
  SelectedAmount() || ExcludedByUser() => null,
  UndecidedSelection() => SelectionGap.undecided,
  StaleSpecified() => SelectionGap.stale,
  SelectionBalanceUnknown() => SelectionGap.balanceUnknown,
  NoSelection() => SelectionGap.missing,
  ConflictingSelections() => SelectionGap.conflicting,
};

/// The accounts that make a comparison at one point incomplete.
final class SelectionCompleteness {
  SelectionCompleteness.of(Map<AccountId, SelectionValue> values)
    : gaps = Map.unmodifiable({
        for (final entry in values.entries)
          entry.key: ?selectionGap(entry.value),
      });

  final Map<AccountId, SelectionGap> gaps;

  bool get isComplete => gaps.isEmpty;
}

sealed class _Governance {
  const _Governance();
}

final class _NoneApplies extends _Governance {
  const _NoneApplies();
}

final class _Conflict extends _Governance {
  const _Conflict(this.ids);

  final List<String> ids;
}

final class _Governs extends _Governance {
  const _Governs(this.revision);

  final SelectionRevision revision;
}

_Governance _govern(List<SelectionRevision> history, CalendarDate asOf) {
  final applicable = history
      .where((s) => !s.effectiveDate.date.isAfter(asOf))
      .toList();
  if (applicable.isEmpty) return const _NoneApplies();
  // A revision named as the prior of an applicable revision is superseded,
  // whatever its own date: a correction replaces it.
  final superseded = {for (final s in applicable) s.priorRevisionId};
  final candidates = applicable
      .where((s) => !superseded.contains(s.id))
      .toList();
  if (candidates.isEmpty) {
    return _Conflict(applicable.map((s) => s.id).toList()..sort());
  }
  final latestDate = candidates
      .map((s) => s.effectiveDate.date)
      .reduce((a, b) => a.isAfter(b) ? a : b);
  final sameDay = candidates
      .where((s) => s.effectiveDate.date == latestDate)
      .toList();
  if (sameDay.length != 1) {
    return _Conflict(sameDay.map((s) => s.id).toList()..sort());
  }
  return _Governs(sameDay.single);
}
