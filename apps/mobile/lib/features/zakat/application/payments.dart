/// Payment, ledger-link and allocation rules (004 T010, FR-017 to FR-019;
/// DEB-03 to DEB-05).
///
/// A payment is the user's declaration that they paid; it is not proof of
/// distribution or acceptance. Its only balance effect is a linked 002
/// expense, which the policy input then maps to the 003 kind `payment` so
/// it is counted once. A payment without a link is "not reflected in your
/// balances". Allocations assign payment amounts to saved snapshots of the
/// same currency only (D-03); a payment dated before the snapshot's
/// anniversary is allocated only with an explicit confirmation and carries
/// the advance-payment review note (DEB-03, D-04). "Remaining after your
/// allocations" is provisional, may be negative and is never presented as
/// an amount the user still has to pay. Payments and allocations are
/// append-only revisions. Pure Dart.
library;

import '../../../core/money/currency_registry.dart';
import '../../../core/money/money.dart';
import '../../../core/time/effective_date.dart';
import '../../ledger/domain/ledger_models.dart';
import 'planning_models.dart';
import 'snapshots.dart';

enum PaymentLedgerLink { none, existingExpense, createdExpense }

enum PaymentState { confirmed, voided }

/// One immutable payment revision.
final class PaymentRecord {
  const PaymentRecord({
    required this.paymentId,
    required this.revision,
    required this.priorRevision,
    required this.state,
    required this.amount,
    required this.effectiveDate,
    required this.note,
    required this.ledgerLink,
    required this.linkedOperationId,
    required this.reason,
  });

  final String paymentId;
  final int revision;
  final int? priorRevision;
  final PaymentState state;
  final Money amount;

  /// 002 effective-date evidence; the captured date is authoritative.
  final EffectiveDate effectiveDate;

  /// Private text.
  final String? note;
  final PaymentLedgerLink ledgerLink;
  final OperationId? linkedOperationId;

  /// Required for every revision after the first.
  final String? reason;

  bool get isConfirmed => state == PaymentState.confirmed;
}

/// The latest revision of each payment, ordered by effective date then ID.
List<PaymentRecord> currentPayments(List<PaymentRecord> records) {
  final heads = <String, PaymentRecord>{};
  for (final r in records) {
    final known = heads[r.paymentId];
    if (known == null || r.revision > known.revision) heads[r.paymentId] = r;
  }
  return heads.values.toList()..sort((a, b) {
    final byDate = a.effectiveDate.date.compareTo(b.effectiveDate.date);
    return byDate != 0 ? byDate : a.paymentId.compareTo(b.paymentId);
  });
}

/// Expense operations linked to a confirmed payment: the assembler maps
/// them to the 003 kind `payment` and never counts them again.
Set<OperationId> paymentLinkedExpenses(List<PaymentRecord> records) => {
  for (final p in currentPayments(records))
    if (p.isConfirmed && p.ledgerLink != PaymentLedgerLink.none)
      ?p.linkedOperationId,
};

/// How a payment relates to the ledger balances.
final class PaymentLedgerState {
  const PaymentLedgerState({
    required this.reflectedInBalances,
    required this.linkedExpenseVoided,
  });

  /// True only with an active linked expense.
  final bool reflectedInBalances;

  /// The linked expense was voided; the payment itself stays recorded.
  final bool linkedExpenseVoided;
}

/// [linkedTip] is the current revision of the linked operation, if any.
PaymentLedgerState paymentLedgerState(
  PaymentRecord payment,
  OperationRevision? linkedTip,
) {
  if (payment.ledgerLink == PaymentLedgerLink.none || linkedTip == null) {
    return const PaymentLedgerState(
      reflectedInBalances: false,
      linkedExpenseVoided: false,
    );
  }
  return PaymentLedgerState(
    reflectedInBalances: payment.isConfirmed && linkedTip.isActive,
    linkedExpenseVoided: !linkedTip.isActive,
  );
}

Money? _parseAmount(String text, Currency currency, List<FieldError> errors) {
  switch (Money.parseMagnitude(text, currency)) {
    case MoneyOk(:final value):
      if (value.isPositive) return value;
      errors.add(const FieldError('amount', FieldErrorCode.mustBePositive));
    case MoneyFailure(:final code):
      errors.add(FieldError('amount', fieldErrorFromMoney(code)));
  }
  return null;
}

/// Validates a new payment. [linkedExpense] is the current revision of
/// [linkedOperationId] for an `existingExpense` link; [payments] are every
/// stored payment revision. A `createdExpense` link names the expense
/// committed in the same transaction.
Validated<PaymentRecord> validatePayment({
  required String paymentId,
  required String amountText,
  required String currencyCode,
  required EffectiveDate effectiveDate,
  required CalendarDate today,
  String? note,
  PaymentLedgerLink link = PaymentLedgerLink.none,
  OperationId? linkedOperationId,
  OperationRevision? linkedExpense,
  List<PaymentRecord> payments = const [],
  CurrencyRegistry currencies = CurrencyRegistry.bundled,
}) {
  final errors = <FieldError>[];
  if (!isValidStableId(paymentId) ||
      payments.any((p) => p.paymentId == paymentId)) {
    errors.add(const FieldError('paymentId', FieldErrorCode.invalidStableId));
  }
  final currency = currencies.lookup(currencyCode);
  Money? amount;
  if (currency == null) {
    errors.add(
      const FieldError('currency', FieldErrorCode.unsupportedCurrency),
    );
  } else {
    amount = _parseAmount(amountText, currency, errors);
  }
  if (effectiveDate.isFutureOn(today)) {
    errors.add(const FieldError('effectiveDate', FieldErrorCode.invalidDate));
  }
  _checkLink(
    link: link,
    linkedOperationId: linkedOperationId,
    linkedExpense: linkedExpense,
    currency: currency,
    otherPayments: [
      for (final p in currentPayments(payments))
        if (p.paymentId != paymentId) p,
    ],
    errors: errors,
  );
  if (errors.isNotEmpty) return Invalid(List.unmodifiable(errors));
  final trimmed = note?.trim();
  return Valid(
    PaymentRecord(
      paymentId: paymentId,
      revision: 1,
      priorRevision: null,
      state: PaymentState.confirmed,
      amount: amount!,
      effectiveDate: effectiveDate,
      note: trimmed == null || trimmed.isEmpty ? null : trimmed,
      ledgerLink: link,
      linkedOperationId: link == PaymentLedgerLink.none
          ? null
          : linkedOperationId,
      reason: null,
    ),
  );
}

void _checkLink({
  required PaymentLedgerLink link,
  required OperationId? linkedOperationId,
  required OperationRevision? linkedExpense,
  required Currency? currency,
  required List<PaymentRecord> otherPayments,
  required List<FieldError> errors,
}) {
  const field = 'linkedOperationId';
  switch (link) {
    case PaymentLedgerLink.none:
      if (linkedOperationId != null) {
        errors.add(const FieldError(field, FieldErrorCode.notAllowedForMode));
      }
      return;
    case PaymentLedgerLink.createdExpense || PaymentLedgerLink.existingExpense:
      if (linkedOperationId == null) {
        errors.add(const FieldError(field, FieldErrorCode.required));
        return;
      }
  }
  final taken = otherPayments.any(
    (p) =>
        p.isConfirmed &&
        p.ledgerLink != PaymentLedgerLink.none &&
        p.linkedOperationId == linkedOperationId,
  );
  if (taken) {
    errors.add(const FieldError(field, FieldErrorCode.invalidLink));
    return;
  }
  if (link != PaymentLedgerLink.existingExpense) return;
  final expense = linkedExpense;
  if (expense == null ||
      expense.operationId != linkedOperationId ||
      !expense.isActive ||
      expense.type != EntryType.expense ||
      expense.movements.length != 1) {
    errors.add(const FieldError(field, FieldErrorCode.invalidLink));
    return;
  }
  if (currency != null &&
      expense.movements.single.amount.currency != currency) {
    errors.add(const FieldError(field, FieldErrorCode.currencyMismatch));
  }
}

/// A correction of the current payment [prior]; a reason is required.
Validated<PaymentRecord> revisePayment({
  required PaymentRecord prior,
  required String reason,
  String? amountText,
  EffectiveDate? effectiveDate,
  String? note,
}) {
  final errors = <FieldError>[];
  final amount = amountText == null
      ? prior.amount
      : _parseAmount(amountText, prior.amount.currency, errors);
  if (!prior.isConfirmed) {
    errors.add(const FieldError('paymentId', FieldErrorCode.alreadyVoided));
  }
  if (reason.trim().isEmpty) {
    errors.add(const FieldError('reason', FieldErrorCode.required));
  }
  if (errors.isNotEmpty) return Invalid(List.unmodifiable(errors));
  return Valid(
    PaymentRecord(
      paymentId: prior.paymentId,
      revision: prior.revision + 1,
      priorRevision: prior.revision,
      state: PaymentState.confirmed,
      amount: amount!,
      effectiveDate: effectiveDate ?? prior.effectiveDate,
      note: note ?? prior.note,
      ledgerLink: prior.ledgerLink,
      linkedOperationId: prior.linkedOperationId,
      reason: reason.trim(),
    ),
  );
}

/// Voids the current payment [prior]; it stays visible with its history.
Validated<PaymentRecord> voidPayment({
  required PaymentRecord prior,
  required String reason,
}) {
  final errors = <FieldError>[
    if (!prior.isConfirmed)
      const FieldError('paymentId', FieldErrorCode.alreadyVoided),
    if (reason.trim().isEmpty)
      const FieldError('reason', FieldErrorCode.required),
  ];
  if (errors.isNotEmpty) return Invalid(errors);
  return Valid(
    PaymentRecord(
      paymentId: prior.paymentId,
      revision: prior.revision + 1,
      priorRevision: prior.revision,
      state: PaymentState.voided,
      amount: prior.amount,
      effectiveDate: prior.effectiveDate,
      note: prior.note,
      ledgerLink: prior.ledgerLink,
      linkedOperationId: prior.linkedOperationId,
      reason: reason.trim(),
    ),
  );
}

enum AllocationState { active, withdrawn }

/// DEB-03: the payment predates the snapshot's anniversary.
enum AllocationReviewNote { advancePayment }

/// One immutable allocation revision.
final class PaymentAllocation {
  const PaymentAllocation({
    required this.id,
    required this.paymentId,
    required this.snapshotId,
    required this.amount,
    required this.state,
    required this.priorId,
    required this.reviewNote,
  });

  final String id;
  final String paymentId;
  final String snapshotId;
  final Money amount;
  final AllocationState state;

  /// The allocation this one withdraws.
  final String? priorId;
  final AllocationReviewNote? reviewNote;
}

/// Active allocations: not withdrawn and not superseded.
List<PaymentAllocation> activeAllocations(List<PaymentAllocation> records) {
  final superseded = {for (final r in records) ?r.priorId};
  return [
    for (final r in records)
      if (r.state == AllocationState.active && !superseded.contains(r.id)) r,
  ];
}

/// Validates allocating part of the current [payment] to [snapshot].
Validated<PaymentAllocation> validateAllocation({
  required String id,
  required PaymentRecord payment,
  required AssessmentSnapshot snapshot,
  required String amountText,
  required List<PaymentAllocation> allocations,
  bool confirmAdvancePayment = false,
}) {
  final errors = <FieldError>[];
  if (!isValidStableId(id) || allocations.any((a) => a.id == id)) {
    errors.add(const FieldError('id', FieldErrorCode.invalidStableId));
  }
  if (!payment.isConfirmed) {
    errors.add(const FieldError('paymentId', FieldErrorCode.invalidLink));
  }
  if (payment.amount.currency != snapshot.currency) {
    errors.add(const FieldError('snapshotId', FieldErrorCode.currencyMismatch));
  } else if (snapshot.amountKind == AmountKind.none) {
    errors.add(
      const FieldError('snapshotId', FieldErrorCode.notAllowedForMode),
    );
  }
  if (errors.isNotEmpty) return Invalid(List.unmodifiable(errors));

  final amount = _parseAmount(amountText, payment.amount.currency, errors);
  if (amount != null) {
    final used = activeAllocations(allocations)
        .where((a) => a.paymentId == payment.paymentId)
        .fold(BigInt.zero, (sum, a) => sum + a.amount.wideMinorUnits);
    if (used + amount.wideMinorUnits > payment.amount.wideMinorUnits) {
      errors.add(const FieldError('amount', FieldErrorCode.exceedsRemaining));
    }
  }
  final advance = payment.effectiveDate.date.isBefore(snapshot.asOfDate);
  if (advance && !confirmAdvancePayment) {
    errors.add(
      const FieldError('advancePaymentConfirmation', FieldErrorCode.required),
    );
  }
  if (errors.isNotEmpty) return Invalid(List.unmodifiable(errors));
  return Valid(
    PaymentAllocation(
      id: id,
      paymentId: payment.paymentId,
      snapshotId: snapshot.id,
      amount: amount!,
      state: AllocationState.active,
      priorId: null,
      reviewNote: advance ? AllocationReviewNote.advancePayment : null,
    ),
  );
}

/// Withdraws the active [allocation]; the original stays in history.
Validated<PaymentAllocation> withdrawAllocation({
  required PaymentAllocation allocation,
  required String id,
}) {
  if (!isValidStableId(id) || allocation.state != AllocationState.active) {
    return const Invalid([FieldError('id', FieldErrorCode.invalidLink)]);
  }
  return Valid(
    PaymentAllocation(
      id: id,
      paymentId: allocation.paymentId,
      snapshotId: allocation.snapshotId,
      amount: allocation.amount,
      state: AllocationState.withdrawn,
      priorId: allocation.id,
      reviewNote: allocation.reviewNote,
    ),
  );
}

/// Allocations to one snapshot. Every figure is provisional; the
/// allocation rules are not approved (D-03).
final class AllocationSummary {
  AllocationSummary({
    required this.allocatedTotal,
    required this.remainingAfterYourAllocations,
    required List<PaymentAllocation> allocatedFromVoidPayment,
  }) : allocatedFromVoidPayment = List.unmodifiable(allocatedFromVoidPayment);

  /// Active allocations from confirmed payments.
  final Money allocatedTotal;

  /// Snapshot amount minus [allocatedTotal]; null without an amount. A
  /// negative value is shown as "allocated more than the estimate".
  final Money? remainingAfterYourAllocations;

  /// Allocations from voided payments: listed for review, not counted.
  final List<PaymentAllocation> allocatedFromVoidPayment;

  bool get allocatedMoreThanEstimate =>
      remainingAfterYourAllocations?.isNegative ?? false;

  bool get isProvisional => true;

  bool get allocationRulesApproved => false;
}

/// Invariant 8 of the data model for [snapshot].
AllocationSummary summarizeAllocations(
  AssessmentSnapshot snapshot,
  List<PaymentAllocation> allocations,
  List<PaymentRecord> payments,
) {
  final heads = {for (final p in currentPayments(payments)) p.paymentId: p};
  var total = BigInt.zero;
  final fromVoid = <PaymentAllocation>[];
  for (final a in activeAllocations(allocations)) {
    if (a.snapshotId != snapshot.id) continue;
    final payment = heads[a.paymentId];
    if (payment == null || !payment.isConfirmed) {
      fromVoid.add(a);
      continue;
    }
    total += a.amount.wideMinorUnits;
  }
  final currency = snapshot.currency;
  final allocated = Money.fromMinor(currency, total);
  final zakat = snapshot.zakatMinor;
  final remaining = zakat == null || snapshot.amountKind == AmountKind.none
      ? null
      : Money.fromMinor(currency, BigInt.from(zakat) - total);
  return AllocationSummary(
    allocatedTotal: switch (allocated) {
      MoneyOk(:final value) => value,
      MoneyFailure() => throw StateError('allocation total overflow'),
    },
    remainingAfterYourAllocations: switch (remaining) {
      null => null,
      MoneyOk(:final value) => value,
      MoneyFailure() => throw StateError('remaining overflow'),
    },
    allocatedFromVoidPayment: fromVoid,
  );
}
