/// Routine income, expense, refund and reversal entries.
///
/// Users enter positive magnitudes and an explicit type; the movement sign is
/// derived from the type, never the other way round. A refund is a new dated
/// event that offsets an expense once; an actual reversal is a dated event
/// linked to its original and can never exceed the unreversed remainder.
/// Pure Dart: no Flutter, database or network dependency.
library;

import '../../../core/money/money.dart';
import '../../../core/time/effective_date.dart';
import 'aggregation.dart';
import 'ledger_command.dart';
import 'ledger_models.dart';

/// Entry types a routine entry may post.
enum RoutineEntryType {
  income,
  expense,
  refund,
  reversal;

  EntryType get entryType => switch (this) {
    income => EntryType.income,
    expense => EntryType.expense,
    refund => EntryType.refund,
    reversal => EntryType.reversal,
  };

  OperationKind get operationKind => switch (this) {
    income => OperationKind.postIncome,
    expense => OperationKind.postExpense,
    refund => OperationKind.postRefund,
    reversal => OperationKind.postReversal,
  };

  MovementRole get role => switch (this) {
    income => MovementRole.income,
    expense => MovementRole.expense,
    refund => MovementRole.refund,
    reversal => MovementRole.reversal,
  };
}

/// Payload of a routine entry command. [amount] is a positive magnitude.
final class EntryPayload extends CommandPayload {
  const EntryPayload({
    required this.type,
    required this.accountId,
    required this.amount,
    required this.effectiveDate,
    this.source = EntrySource.manual,
    this.categoryId,
    this.note,
    this.linkedOperationId,
    this.offsetsEntryType,
  });

  final RoutineEntryType type;
  final AccountId accountId;
  final Money amount;
  final EffectiveDate effectiveDate;
  final EntrySource source;
  final String? categoryId;
  final String? note;

  /// The original entry a refund or reversal offsets.
  final OperationId? linkedOperationId;

  /// Explicit classification of an unlinked refund.
  final EntryType? offsetsEntryType;

  @override
  OperationKind get kind => type.operationKind;

  @override
  List<Object?> get canonicalFields => [
    type,
    accountId.value,
    amount,
    effectiveDate,
    source,
    categoryId,
    note,
    linkedOperationId?.value,
    offsetsEntryType,
  ];
}

/// The single income/expense movement of an active original entry, or null.
Movement? offsettableMovement(OperationRevision original) {
  if (!original.isActive || original.movements.length != 1) return null;
  final movement = original.movements.single;
  final expected = switch (original.type) {
    EntryType.income => MovementRole.income,
    EntryType.expense => MovementRole.expense,
    _ => null,
  };
  return movement.role == expected ? movement : null;
}

/// The amount of [original] not yet offset by active linked refunds and
/// reversals, or null when it is not an active income/expense entry.
/// [excluding] omits one operation, e.g. the one being corrected.
Money? remainingReversible(
  OperationId original,
  LedgerContext context, {
  OperationId? excluding,
}) {
  final tip = context.tipOf(original);
  if (tip == null) return null;
  final movement = offsettableMovement(tip);
  if (movement == null) return null;
  var remaining = movement.amount.wideMinorUnits.abs();
  for (final revision in context.current) {
    if (!revision.isActive ||
        revision.operationId == excluding ||
        revision.linkedOperationId != original ||
        (revision.type != EntryType.refund &&
            revision.type != EntryType.reversal)) {
      continue;
    }
    for (final m in revision.movements) {
      // An offset in another currency cannot be compared: unknown, not 0.
      if (m.amount.currency != movement.amount.currency) return null;
      remaining -= m.amount.wideMinorUnits.abs();
    }
  }
  return switch (Money.fromMinor(movement.amount.currency, remaining)) {
    MoneyOk(:final value) => value,
    MoneyFailure() => null,
  };
}

/// Validates a routine entry command for a new operation.
CommandPlan planEntry(LedgerCommand command, LedgerContext context) {
  final payload = command.payload;
  if (payload is! EntryPayload) {
    throw ArgumentError.value(payload.kind, 'command', 'not an entry');
  }
  return buildEntryRevision(
    payload,
    context,
    RevisionTarget.newOperation(command),
  );
}

/// Builds one entry revision for [target]: a new operation or a correction.
CommandPlan buildEntryRevision(
  EntryPayload payload,
  LedgerContext context,
  RevisionTarget target,
) {
  final account = context.accounts[payload.accountId];
  if (account == null) {
    return rejectFields([
      const FieldError('accountId', FieldErrorCode.unknownAccount),
    ]);
  }
  final amount = payload.amount;
  if (amount.currency != account.currency) {
    return rejectFields([
      const FieldError('amount', FieldErrorCode.currencyMismatch),
    ]);
  }
  if (!amount.isPositive) {
    return rejectFields([
      const FieldError('amount', FieldErrorCode.mustBePositive),
    ]);
  }

  var sign = switch (payload.type) {
    RoutineEntryType.income || RoutineEntryType.refund => 1,
    RoutineEntryType.expense || RoutineEntryType.reversal => -1,
  };
  final linkError = _checkLink(payload, context, target.operationId);
  if (linkError != null) return linkError;
  if (payload.type == RoutineEntryType.reversal) {
    // Reversing an expense returns money; reversing income removes it.
    final original = context.tipOf(payload.linkedOperationId!)!;
    sign = original.type == EntryType.expense ? 1 : -1;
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

  final signed = sign > 0 ? amount : (amount.negated() as MoneyOk<Money>).value;
  final movement = Movement(
    accountId: account.id,
    amount: signed,
    role: payload.type.role,
  );
  final early = openingOrderIssues(
    movements: [movement],
    date: payload.effectiveDate,
    context: context,
    self: target.operationId,
  );
  if (early.isNotEmpty) return rejectForReview(early);
  return PlannedRevisions([
    OperationRevision(
      operationId: target.operationId,
      revision: target.revision,
      parentRevision: target.parentRevision,
      commandId: target.commandId,
      type: payload.type.entryType,
      state: RecordState.confirmed,
      effectiveDate: payload.effectiveDate,
      movements: [movement],
      source: payload.source,
      recordedAtUtc: context.recordedAtUtc,
      categoryId: payload.categoryId,
      note: payload.note,
      reason: target.reason,
      linkedOperationId: payload.linkedOperationId,
      offsetsEntryType: payload.offsetsEntryType,
    ),
  ]);
}

PlanRejected? _checkLink(
  EntryPayload payload,
  LedgerContext context,
  OperationId self,
) {
  final linked = payload.linkedOperationId;
  switch (payload.type) {
    case RoutineEntryType.income || RoutineEntryType.expense:
      if (linked != null || payload.offsetsEntryType != null) {
        return rejectFields([
          const FieldError(
            'linkedOperationId',
            FieldErrorCode.notAllowedForMode,
          ),
        ]);
      }
      return null;
    case RoutineEntryType.refund:
      if (linked == null) {
        if (payload.offsetsEntryType == null) {
          // Money arrived, but what it offsets is unknown: stay a draft.
          return rejectForReview([
            const ReviewIssue(ReviewIssueCode.cashFlowClassificationPending),
          ]);
        }
        if (payload.offsetsEntryType != EntryType.expense) {
          return rejectFields([
            const FieldError('offsetsEntryType', FieldErrorCode.invalidLink),
          ]);
        }
        return null;
      }
      return _checkOriginal(payload, context, self, refund: true);
    case RoutineEntryType.reversal:
      if (linked == null) {
        return rejectFields([
          const FieldError('linkedOperationId', FieldErrorCode.required),
        ]);
      }
      return _checkOriginal(payload, context, self, refund: false);
  }
}

PlanRejected? _checkOriginal(
  EntryPayload payload,
  LedgerContext context,
  OperationId self, {
  required bool refund,
}) {
  const invalidLink = FieldError(
    'linkedOperationId',
    FieldErrorCode.invalidLink,
  );
  final linked = payload.linkedOperationId!;
  if (linked == self || payload.offsetsEntryType != null) {
    return rejectFields([invalidLink]);
  }
  final original = context.tipOf(linked);
  final movement = original == null ? null : offsettableMovement(original);
  if (original == null ||
      movement == null ||
      (refund && original.type != EntryType.expense)) {
    return rejectFields([invalidLink]);
  }
  if (movement.amount.currency != payload.amount.currency) {
    return rejectFields([
      const FieldError('amount', FieldErrorCode.currencyMismatch),
    ]);
  }
  if (!refund && movement.accountId != payload.accountId) {
    return rejectFields([
      const FieldError('accountId', FieldErrorCode.invalidLink),
    ]);
  }
  if (payload.effectiveDate.date.isBefore(original.effectiveDate.date)) {
    return rejectFields([
      const FieldError('effectiveDate', FieldErrorCode.beforeOriginal),
    ]);
  }
  final remaining = remainingReversible(linked, context, excluding: self);
  if (remaining == null || payload.amount.compareTo(remaining) > 0) {
    return rejectFields([
      const FieldError('amount', FieldErrorCode.exceedsRemaining),
    ]);
  }
  return null;
}
