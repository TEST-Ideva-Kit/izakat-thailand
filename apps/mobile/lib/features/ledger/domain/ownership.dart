/// Dated ownership adjustments after an opening value.
///
/// An ownership change (for example a share of a jointly held account
/// moving from 50% to 40%) is an explicitly confirmed new owned amount on a
/// date. It posts one adjustment movement for the difference against the
/// balance the user saw; history is never rescaled. Optional whole-value
/// and share evidence is converted once and must give the same owned
/// amount. Pure Dart: no Flutter, database or network dependency.
library;

import '../../../core/money/money.dart';
import '../../../core/time/effective_date.dart';
import 'accounts.dart';
import 'aggregation.dart';
import 'ledger_command.dart';
import 'ledger_models.dart';
import 'replay.dart';

/// Confirms a new owned amount for [accountId] from [effectiveDate].
final class OwnershipAdjustmentPayload extends CommandPayload {
  const OwnershipAdjustmentPayload({
    required this.accountId,
    required this.effectiveDate,
    required this.recordedBalance,
    required this.newOwnedAmount,
    required this.reason,
    this.wholeValue,
    this.share,
  });

  final AccountId accountId;
  final EffectiveDate effectiveDate;

  /// The owned balance at the close of the date that the user saw before
  /// confirming. A different ledger balance is a mismatch to reload.
  final Money recordedBalance;

  /// The confirmed owned amount after the change. Zero is deliberate.
  final Money newOwnedAmount;

  /// Why ownership changed; shown in history (stored as the note).
  final String reason;

  /// Optional whole-account value and new share; both or neither.
  final Money? wholeValue;
  final Ratio? share;

  @override
  OperationKind get kind => OperationKind.adjustOwnership;

  @override
  List<Object?> get canonicalFields => [
    accountId.value,
    effectiveDate,
    recordedBalance,
    newOwnedAmount,
    reason,
    wholeValue,
    share,
  ];
}

/// The whole-value/share evidence of [payload], null when none was given.
/// Invalid when only one part is given or the derived owned amount differs
/// from [OwnershipAdjustmentPayload.newOwnedAmount].
Validated<OwnershipEvidence?> ownershipAdjustmentEvidence(
  OwnershipAdjustmentPayload payload,
) {
  final whole = payload.wholeValue;
  final share = payload.share;
  if (whole == null && share == null) return const Valid(null);
  if (whole == null) {
    return const Invalid([FieldError('wholeValue', FieldErrorCode.required)]);
  }
  if (share == null) {
    return const Invalid([
      FieldError('ownershipShare', FieldErrorCode.required),
    ]);
  }
  return switch (deriveOwnedAmount(wholeValue: whole, share: share)) {
    Valid(:final value) when value.ownedAmount != payload.newOwnedAmount =>
      const Invalid([
        FieldError('newOwnedAmount', FieldErrorCode.doesNotMatchLedger),
      ]),
    Valid(:final value) => Valid(value),
    Invalid(:final errors) => Invalid(errors),
  };
}

/// Validates a new ownership adjustment.
CommandPlan planOwnershipAdjustment(
  LedgerCommand command,
  LedgerContext context,
) {
  final payload = command.payload;
  if (payload is! OwnershipAdjustmentPayload) {
    throw ArgumentError.value(payload.kind, 'command', 'not an adjustment');
  }
  return buildOwnershipAdjustmentRevision(
    payload,
    context,
    RevisionTarget.newOperation(command),
  );
}

/// Builds the adjustment revision for [target]. The basis balance excludes
/// [target]'s own earlier revisions, so a correction is checked against the
/// balance without the adjustment it replaces.
CommandPlan buildOwnershipAdjustmentRevision(
  OwnershipAdjustmentPayload payload,
  LedgerContext context,
  RevisionTarget target,
) {
  final account = context.accounts[payload.accountId];
  if (account == null) {
    return rejectFields([
      const FieldError('accountId', FieldErrorCode.unknownAccount),
    ]);
  }
  final reason = payload.reason.trim();
  if (reason.isEmpty) {
    return rejectFields([const FieldError('reason', FieldErrorCode.required)]);
  }
  final evidence = ownershipAdjustmentEvidence(payload);
  if (evidence is Invalid<OwnershipEvidence?>) {
    return rejectFields(evidence.errors);
  }
  final date = checkPostingDate(payload.effectiveDate, today: context.today);
  if (date is DraftOnlyDate) return rejectForReview(date.issues);
  final posting = checkPostingTarget(
    accountId: account.id,
    effectiveDate: payload.effectiveDate.date,
    groups: context.groups,
    aggregationRevisions: context.aggregationRevisions,
  );
  if (posting is PostingBlocked) return rejectForReview([posting.issue]);

  final basis = LedgerContext(
    accounts: context.accounts.values,
    revisions: context.revisions.where(
      (r) => r.operationId != target.operationId,
    ),
    today: context.today,
    recordedAtUtc: context.recordedAtUtc,
    groups: context.groups,
    aggregationRevisions: context.aggregationRevisions,
  );
  final balance = LedgerReplay.of(basis)
      .balanceAt(account.id, payload.effectiveDate.date);
  if (balance is! KnownBalance) {
    return rejectForReview([
      ReviewIssue(ReviewIssueCode.unknownBalance, [account.id.value]),
    ]);
  }
  if (payload.recordedBalance != balance.amount) {
    return rejectFields([
      const FieldError('recordedBalance', FieldErrorCode.doesNotMatchLedger),
    ]);
  }
  final Movement movement;
  switch (ownershipAdjustment(
    account: account,
    current: balance,
    confirmedOwnedAmount: payload.newOwnedAmount,
  )) {
    case Valid(:final value):
      movement = value;
    case Invalid(:final errors):
      return rejectFields(errors);
  }
  final order = openingOrderIssues(
    movements: [movement],
    date: payload.effectiveDate,
    context: context,
    self: target.operationId,
  );
  if (order.isNotEmpty) return rejectForReview(order);
  return PlannedRevisions([
    OperationRevision(
      operationId: target.operationId,
      revision: target.revision,
      parentRevision: target.parentRevision,
      commandId: target.commandId,
      type: EntryType.ownershipAdjustment,
      state: RecordState.confirmed,
      effectiveDate: payload.effectiveDate,
      movements: [movement],
      source: EntrySource.manual,
      recordedAtUtc: context.recordedAtUtc,
      note: reason,
      reason: target.reason,
      adjustmentBasis: balance.amount,
    ),
  ]);
}
