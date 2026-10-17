/// Owned personal accounts, ownership evidence and owned balances.
///
/// Only personal cash, bank, fiat e-wallet and manually managed investment
/// accounts are supported. Holdings are never verified; a ticker is a
/// descriptive label. Ownership share is applied once when deriving an owned
/// amount, and the ledger stores only owned amounts.
library;

import '../../../core/money/currency_registry.dart';
import '../../../core/money/money.dart';
import '../../../core/time/effective_date.dart';
import 'ledger_models.dart';

enum AccountType {
  cash,
  bank,
  eWallet,
  investment;

  /// Returns null for any unsupported or generic category.
  static AccountType? fromCode(String code) {
    for (final type in values) {
      if (type.name == code) return type;
    }
    return null;
  }
}

final class Account {
  const Account({
    required this.id,
    required this.name,
    required this.type,
    required this.currency,
    this.archived = false,
    this.investmentSubtype,
    this.tickerLabel,
  });

  final AccountId id;
  final String name;
  final AccountType type;

  /// Fixed after the first confirmed operation.
  final Currency currency;

  /// Hidden from routine entry choices; balance and history still count.
  final bool archived;
  final String? investmentSubtype;
  final String? tickerLabel;

  Account _copy({Currency? currency, bool? archived}) => Account(
    id: id,
    name: name,
    type: type,
    currency: currency ?? this.currency,
    archived: archived ?? this.archived,
    investmentSubtype: investmentSubtype,
    tickerLabel: tickerLabel,
  );

  Account archive() => _copy(archived: true);
}

/// Accounts offered for routine entry. Archived accounts are hidden here
/// only; their balances and history still count everywhere else.
List<Account> routineEntryAccounts(Iterable<Account> accounts) =>
    accounts.where((a) => !a.archived).toList();

String? _trimmedOrNull(String? value) {
  final trimmed = value?.trim();
  return trimmed == null || trimmed.isEmpty ? null : trimmed;
}

/// Validates a new account definition.
Validated<Account> validateNewAccount({
  required AccountId id,
  required String name,
  required String typeCode,
  required String currencyCode,
  String? investmentSubtype,
  String? tickerLabel,
  CurrencyRegistry registry = CurrencyRegistry.bundled,
}) {
  final errors = <FieldError>[];
  if (!isValidStableId(id.value)) {
    errors.add(const FieldError('id', FieldErrorCode.invalidStableId));
  }
  final trimmedName = name.trim();
  if (trimmedName.isEmpty) {
    errors.add(const FieldError('name', FieldErrorCode.required));
  }
  final type = AccountType.fromCode(typeCode);
  if (type == null) {
    errors.add(const FieldError('type', FieldErrorCode.unsupportedAccountType));
  }
  final currency = registry.lookup(currencyCode);
  if (currency == null) {
    errors.add(
      const FieldError('currency', FieldErrorCode.unsupportedCurrency),
    );
  }
  final subtype = _trimmedOrNull(investmentSubtype);
  final ticker = _trimmedOrNull(tickerLabel);
  if (type != null &&
      type != AccountType.investment &&
      (subtype != null || ticker != null)) {
    errors.add(
      const FieldError(
        'investmentDetails',
        FieldErrorCode.notAllowedForAccountType,
      ),
    );
  }
  if (errors.isNotEmpty) return Invalid(errors);
  return Valid(
    Account(
      id: id,
      name: trimmedName,
      type: type!,
      currency: currency!,
      investmentSubtype: subtype,
      tickerLabel: ticker,
    ),
  );
}

/// Account currency may change only before its first confirmed operation.
Validated<Account> changeAccountCurrency(
  Account account,
  Currency currency, {
  required bool hasConfirmedOperation,
}) {
  if (hasConfirmedOperation && currency != account.currency) {
    return const Invalid([
      FieldError('currency', FieldErrorCode.currencyImmutable),
    ]);
  }
  return Valid(account._copy(currency: currency));
}

/// Parses an ownership percentage such as `50` into a share in (0, 1].
Validated<Ratio> parseOwnershipPercent(String text) {
  const invalid = Invalid<Ratio>([
    FieldError('ownershipShare', FieldErrorCode.invalidShare),
  ]);
  final parsed = Ratio.parseDecimal(text);
  if (parsed is! MoneyOk<Ratio>) return invalid;
  final share = parsed.value * Ratio.ints(1, 100);
  if (!share.isPositive || share.compareTo(Ratio.ints(1, 1)) > 0) {
    return invalid;
  }
  return Valid(share);
}

/// Whole-value evidence converted once to the owned amount.
final class OwnershipEvidence {
  const OwnershipEvidence({
    required this.wholeValue,
    required this.share,
    required this.ownedAmount,
    required this.exactOwnedMinorUnits,
    required this.wasRounded,
  });

  final Money wholeValue;
  final Ratio share;

  /// The only amount the ledger posts.
  final Money ownedAmount;
  final Ratio exactOwnedMinorUnits;
  final bool wasRounded;
}

/// Derives the owned amount from a whole value and share, rounding once
/// half-up to minor units with disclosure. The user confirms the result.
Validated<OwnershipEvidence> deriveOwnedAmount({
  required Money wholeValue,
  required Ratio share,
}) {
  if (wholeValue.isNegative) {
    return const Invalid([
      FieldError('wholeValue', FieldErrorCode.mustBeNonNegative),
    ]);
  }
  if (!share.isPositive || share.compareTo(Ratio.ints(1, 1)) > 0) {
    return const Invalid([
      FieldError('ownershipShare', FieldErrorCode.invalidShare),
    ]);
  }
  return switch (wholeValue.multiplyByRatio(share)) {
    MoneyOk(:final value) => Valid(
      OwnershipEvidence(
        wholeValue: wholeValue,
        share: share,
        ownedAmount: value.value,
        exactOwnedMinorUnits: value.exactMinorUnits,
        wasRounded: value.wasRounded,
      ),
    ),
    MoneyFailure(:final code) => Invalid([
      FieldError('wholeValue', fieldErrorFromMoney(code)),
    ]),
  };
}

/// The opening movement for a confirmed owned amount. Zero is a deliberate
/// value and differs from an unknown opening.
Validated<Movement> openingMovement(Account account, Money ownedAmount) {
  if (ownedAmount.currency != account.currency) {
    return const Invalid([
      FieldError('amount', FieldErrorCode.currencyMismatch),
    ]);
  }
  if (ownedAmount.isNegative) {
    return const Invalid([
      FieldError('amount', FieldErrorCode.mustBeNonNegative),
    ]);
  }
  return Valid(
    Movement(
      accountId: account.id,
      amount: ownedAmount,
      role: MovementRole.opening,
    ),
  );
}

/// The dated adjustment movement for an explicitly confirmed new owned
/// amount after an ownership change. History is never rescaled.
Validated<Movement> ownershipAdjustment({
  required Account account,
  required KnownBalance current,
  required Money confirmedOwnedAmount,
}) {
  if (confirmedOwnedAmount.currency != account.currency ||
      current.amount.currency != account.currency) {
    return const Invalid([
      FieldError('amount', FieldErrorCode.currencyMismatch),
    ]);
  }
  if (confirmedOwnedAmount.isNegative) {
    return const Invalid([
      FieldError('amount', FieldErrorCode.mustBeNonNegative),
    ]);
  }
  return switch (confirmedOwnedAmount.minus(current.amount)) {
    MoneyOk(:final value) when value.isZero => const Invalid([
      FieldError('amount', FieldErrorCode.noChange),
    ]),
    MoneyOk(:final value) => Valid(
      Movement(
        accountId: account.id,
        amount: value,
        role: MovementRole.adjustment,
      ),
    ),
    MoneyFailure(:final code) => Invalid([
      FieldError('amount', fieldErrorFromMoney(code)),
    ]),
  };
}

/// An account's owned balance as of a date, or an explicit unknown.
sealed class AccountBalance {
  const AccountBalance();
}

final class KnownBalance extends AccountBalance {
  KnownBalance(this.amount, List<String> contributors)
    : contributors = List.unmodifiable(contributors);

  final Money amount;

  /// Sorted revision tokens of every operation revision included.
  final List<String> contributors;
}

enum UnknownBalanceReason {
  noOpeningValue,
  overflow,
  currencyMismatch,

  /// An observation anchoring this date has unresolved coverage.
  unresolvedCoverage,

  /// The account has more than one active opening value.
  conflictingOpening,
}

final class UnknownBalance extends AccountBalance {
  const UnknownBalance(this.reason);

  final UnknownBalanceReason reason;
}

/// The owned balance at the close of [asOf]: the account's active opening
/// (dated on or before [asOf]) plus the active movements ordered after it
/// (see `openingOrder`). Movements before the opening are already part of
/// it. The balance is unknown without an opening, with more than one active
/// opening, or while a same-day movement's order against the opening is
/// unresolved. [revisions] are the current revisions.
AccountBalance ownedBalanceAt(
  Account account,
  Iterable<OperationRevision> revisions,
  CalendarDate asOf,
) {
  final relevant = <OperationRevision>[];
  final openings = <OperationRevision>[];
  for (final revision in revisions) {
    if (!revision.isActive) continue;
    var touches = false;
    for (final movement in revision.movements) {
      if (movement.accountId != account.id) continue;
      if (movement.amount.currency != account.currency) {
        return const UnknownBalance(UnknownBalanceReason.currencyMismatch);
      }
      touches = true;
    }
    if (!touches) continue;
    if (isOpeningOf(revision, account.id)) openings.add(revision);
    if (!revision.effectiveDate.date.isAfter(asOf)) relevant.add(revision);
  }
  if (openings.length > 1) {
    return const UnknownBalance(UnknownBalanceReason.conflictingOpening);
  }
  if (openings.isEmpty || openings.single.effectiveDate.date.isAfter(asOf)) {
    return const UnknownBalance(UnknownBalanceReason.noOpeningValue);
  }
  final anchor = openings.single;
  var total = BigInt.zero;
  final contributors = <String>{};
  for (final revision in relevant) {
    final order = openingOrder(
      revision.operationId,
      revision.effectiveDate,
      anchor,
    );
    if (order == OpeningOrder.unknown) {
      return const UnknownBalance(UnknownBalanceReason.unresolvedCoverage);
    }
    if (order == OpeningOrder.before) continue;
    for (final movement in revision.movements) {
      if (movement.accountId == account.id) {
        total += movement.amount.wideMinorUnits;
      }
    }
    contributors.add(revision.revisionToken);
  }
  return switch (Money.fromMinor(account.currency, total)) {
    MoneyOk(:final value) => KnownBalance(value, contributors.toList()..sort()),
    MoneyFailure() => const UnknownBalance(UnknownBalanceReason.overflow),
  };
}
