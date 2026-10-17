/// Planning commands, receipts, results, the planning state a command is
/// validated against, and the pure planner (004 data model, "Command
/// lifecycle"; contracts, `submit`).
///
/// Planning commands mirror 002: a stable command ID shared by retries, the
/// planning revision the user saw (and, for `saveSnapshot`, the ledger
/// revision), and a typed payload. The planner validates a command against
/// the planning state and the confirmed ledger inside the write transaction
/// and returns the rows to append, or an explicit result. Results are never
/// partial and carry no amounts or platform text. Every saved estimate is a
/// provisional planning value under an unapproved policy, never a
/// certified obligation. Pure Dart: no Flutter, database or network.
library;

import 'dart:convert';

import '../../../core/crypto/sha256.dart';
import '../../../core/money/currency_registry.dart';
import '../../../core/time/effective_date.dart';
import '../../ledger/data/ledger_repository.dart' show LedgerSnapshot;
import '../../ledger/domain/ledger_command.dart';
import '../../ledger/domain/ledger_models.dart';
import 'benchmark_records.dart';
import 'payments.dart';
import 'planning_models.dart';
import 'policy_evaluator.dart';
import 'policy_input_assembler.dart' show PlanningInputs;
import 'snapshots.dart';
import 'start_assertions.dart';

/// The command kinds of the data model, stored in the planning receipt.
enum PlanningCommandKind {
  recordBenchmarkPrice,
  replaceBenchmarkPrice,
  retireBenchmarkPrice,
  assertStartDate,
  reviseStartAssertion,
  withdrawStartAssertion,
  saveSnapshot,
  withdrawSnapshot,
  recordPayment,
  recordPaymentWithExpense,
  revisePayment,
  voidPayment,
  allocatePayment,
  withdrawAllocation,
}

/// Typed payload of one planning command.
abstract base class PlanningPayload implements Canonical {
  const PlanningPayload();

  PlanningCommandKind get kind;
}

/// One planning submission.
final class PlanningCommand {
  const PlanningCommand({
    required this.id,
    required this.expectedPlanningRevision,
    required this.payload,
    this.expectedLedgerRevision,
  });

  final CommandId id;

  /// The planning revision the user saw.
  final int expectedPlanningRevision;

  /// `saveSnapshot` only: the ledger revision the estimate was built from.
  final LedgerRevision? expectedLedgerRevision;
  final PlanningPayload payload;

  /// Canonical payload identity used to recognize retries; the expected
  /// revisions are excluded, as in 002.
  String get payloadDigest => canonicalEncode([payload.kind, payload]);
}

/// Durable proof that a planning command committed.
final class PlanningReceipt {
  const PlanningReceipt({
    required this.commandId,
    required this.kind,
    required this.payloadDigest,
    required this.resultingPlanningRevision,
    this.ledgerCommandId,
  });

  final CommandId commandId;
  final PlanningCommandKind kind;
  final String payloadDigest;
  final int resultingPlanningRevision;

  /// The 002 command committed in the same transaction (combined command).
  final CommandId? ledgerCommandId;
}

/// Outcome of a planning submission; never a partial success. Same shape
/// as the 002 `CommandResult`.
sealed class PlanningCommandResult {
  const PlanningCommandResult();
}

final class PlanningCommitted extends PlanningCommandResult {
  const PlanningCommitted(this.receipt, {this.ledgerReceipt});

  final PlanningReceipt receipt;

  /// The 002 receipt of the combined payment-and-expense command.
  final CommandReceipt? ledgerReceipt;
}

/// A retry of an already committed command; the original receipts.
final class PlanningAlreadyCommitted extends PlanningCommandResult {
  const PlanningAlreadyCommitted(this.receipt, {this.ledgerReceipt});

  final PlanningReceipt receipt;
  final CommandReceipt? ledgerReceipt;
}

final class PlanningNeedsReview extends PlanningCommandResult {
  PlanningNeedsReview(List<PlanningInputIssue> issues)
    : issues = List.unmodifiable(issues);

  final List<PlanningInputIssue> issues;
}

final class PlanningValidationFailed extends PlanningCommandResult {
  PlanningValidationFailed(List<FieldError> errors)
    : errors = List.unmodifiable(errors);

  final List<FieldError> errors;

  @override
  String toString() => 'PlanningValidationFailed($errors)';
}

final class PlanningConflict extends PlanningCommandResult {
  const PlanningConflict(this.reason);

  final ConflictReason reason;

  @override
  String toString() => 'PlanningConflict(${reason.name})';
}

/// Combined command only: the 002 expense was not posted (its own result,
/// for example a validation failure); nothing was written.
final class PlanningLedgerRejected extends PlanningCommandResult {
  const PlanningLedgerRejected(this.ledgerResult);

  final CommandResult ledgerResult;
}

/// The availability guard disables planning in this build (an unapproved
/// policy outside the synthetic-data prototype); nothing was written.
final class PlanningDisabled extends PlanningCommandResult {
  const PlanningDisabled();
}

/// The encrypted dataset could not be read or written; nothing changed.
final class PlanningStorageUnavailable extends PlanningCommandResult {
  const PlanningStorageUnavailable();
}

// ---------------------------------------------------------------------------
// Payloads

Object? _entered(EnteredDate? date) => switch (date) {
  null => null,
  GregorianEntry(:final date) => ['gregorian', date],
  HijriEntry(:final date) => ['hijri', date.toIso()],
};

final class RecordBenchmarkPricePayload extends PlanningPayload {
  const RecordBenchmarkPricePayload({
    required this.priceId,
    required this.priceDate,
    required this.priceText,
    required this.unit,
    required this.source,
    this.currencyCode = 'THB',
  });

  final String priceId;
  final CalendarDate? priceDate;
  final String priceText;
  final String currencyCode;
  final BenchmarkUnitCode? unit;
  final String source;

  @override
  PlanningCommandKind get kind => PlanningCommandKind.recordBenchmarkPrice;

  @override
  List<Object?> get canonicalFields => [
    priceId,
    priceDate,
    priceText,
    currencyCode,
    unit,
    source,
  ];
}

/// A correction: a new record that replaces the active [replacesId].
final class ReplaceBenchmarkPricePayload extends PlanningPayload {
  const ReplaceBenchmarkPricePayload({
    required this.priceId,
    required this.replacesId,
    required this.reason,
    required this.priceDate,
    required this.priceText,
    required this.unit,
    required this.source,
    this.currencyCode = 'THB',
  });

  final String priceId;
  final String replacesId;
  final String reason;
  final CalendarDate? priceDate;
  final String priceText;
  final String currencyCode;
  final BenchmarkUnitCode? unit;
  final String source;

  @override
  PlanningCommandKind get kind => PlanningCommandKind.replaceBenchmarkPrice;

  @override
  List<Object?> get canonicalFields => [
    priceId,
    replacesId,
    reason,
    priceDate,
    priceText,
    currencyCode,
    unit,
    source,
  ];
}

final class RetireBenchmarkPricePayload extends PlanningPayload {
  const RetireBenchmarkPricePayload({
    required this.priceId,
    required this.reason,
  });

  final String priceId;
  final String reason;

  @override
  PlanningCommandKind get kind => PlanningCommandKind.retireBenchmarkPrice;

  @override
  List<Object?> get canonicalFields => [priceId, reason];
}

/// A new start assertion ([priorId] null) or a revision of the active one.
final class AssertStartDatePayload extends PlanningPayload {
  const AssertStartDatePayload({
    required this.assertionId,
    required this.assertionKind,
    required this.start,
    required this.evidenceSource,
    required this.reason,
    this.end,
    this.priorId,
  });

  final String assertionId;
  final AssertionKind assertionKind;
  final EnteredDate? start;
  final EnteredDate? end;
  final AssertionEvidenceSource? evidenceSource;
  final String reason;
  final String? priorId;

  @override
  PlanningCommandKind get kind => priorId == null
      ? PlanningCommandKind.assertStartDate
      : PlanningCommandKind.reviseStartAssertion;

  @override
  List<Object?> get canonicalFields => [
    assertionId,
    assertionKind,
    _entered(start),
    _entered(end),
    evidenceSource,
    reason,
    priorId,
  ];
}

final class WithdrawStartAssertionPayload extends PlanningPayload {
  const WithdrawStartAssertionPayload({
    required this.assertionId,
    required this.priorId,
    required this.reason,
  });

  final String assertionId;
  final String priorId;
  final String reason;

  @override
  PlanningCommandKind get kind => PlanningCommandKind.withdrawStartAssertion;

  @override
  List<Object?> get canonicalFields => [assertionId, priorId, reason];
}

/// Saves the previewed estimate exactly as previewed.
final class SaveSnapshotPayload extends PlanningPayload {
  const SaveSnapshotPayload(this.snapshot);

  final AssessmentSnapshot snapshot;

  @override
  PlanningCommandKind get kind => PlanningCommandKind.saveSnapshot;

  @override
  List<Object?> get canonicalFields => snapshotCanonicalFields(snapshot);
}

/// Every stored field of [s], in a fixed order (payload identity).
List<Object?> snapshotCanonicalFields(AssessmentSnapshot s) => [
  s.id,
  s.supersedesId,
  s.asOfDate,
  s.anniversary,
  s.conventionId,
  s.policyId,
  s.policyStatus,
  s.ledgerRevision.value,
  s.planningRevision,
  s.currency,
  s.inputsDigest,
  s.inputsEncoding,
  s.explanation,
  s.result.canonical,
  [
    for (final c in s.contributions)
      [
        c.accountId.value,
        c.position,
        c.accountNameAtSave,
        c.accountType,
        c.currency,
        c.ownedMinor,
        c.ownedKnown,
        c.selectionMode,
        c.specifiedMinor,
        c.selectionFreshness,
        c.contributionMinor,
        c.contributionStatus,
        c.fxEvidenceId,
        c.fxRate,
        c.wasRounded,
        c.lastValuationDate,
        c.anniversaryConfirmation,
      ],
  ],
  [
    for (final b in s.benchmarksUsed)
      [
        b.pointDate,
        b.priceDate,
        b.price,
        b.unitMassMg,
        b.purity,
        b.source,
        b.userSupplied,
      ],
  ],
  [
    for (final r in s.receipts)
      [r.operationId.value, r.effectiveDate, r.amount],
  ],
];

final class WithdrawSnapshotPayload extends PlanningPayload {
  const WithdrawSnapshotPayload({
    required this.annotationId,
    required this.snapshotId,
    required this.reason,
  });

  final String annotationId;
  final String snapshotId;
  final String reason;

  @override
  PlanningCommandKind get kind => PlanningCommandKind.withdrawSnapshot;

  @override
  List<Object?> get canonicalFields => [annotationId, snapshotId, reason];
}

/// A payment declaration with no link or a link to an existing expense.
final class RecordPaymentPayload extends PlanningPayload {
  const RecordPaymentPayload({
    required this.paymentId,
    required this.amountText,
    required this.currencyCode,
    required this.effectiveDate,
    this.note,
    this.link = PaymentLedgerLink.none,
    this.linkedOperationId,
  });

  final String paymentId;
  final String amountText;
  final String currencyCode;
  final EffectiveDate effectiveDate;
  final String? note;
  final PaymentLedgerLink link;
  final OperationId? linkedOperationId;

  @override
  PlanningCommandKind get kind => PlanningCommandKind.recordPayment;

  @override
  List<Object?> get canonicalFields => [
    paymentId,
    amountText,
    currencyCode,
    effectiveDate,
    note,
    link,
    linkedOperationId?.value,
  ];
}

/// The planning half of "also record this as spending": the 002 expense
/// command [expenseCommandId] commits in the same transaction and its
/// operation becomes the linked expense.
final class RecordPaymentWithExpensePayload extends PlanningPayload {
  const RecordPaymentWithExpensePayload({
    required this.paymentId,
    required this.amountText,
    required this.currencyCode,
    required this.effectiveDate,
    required this.expenseCommandId,
    this.note,
  });

  final String paymentId;
  final String amountText;
  final String currencyCode;
  final EffectiveDate effectiveDate;
  final CommandId expenseCommandId;
  final String? note;

  /// A new 002 operation's ID is its command ID.
  OperationId get expenseOperationId => OperationId(expenseCommandId.value);

  @override
  PlanningCommandKind get kind => PlanningCommandKind.recordPaymentWithExpense;

  @override
  List<Object?> get canonicalFields => [
    paymentId,
    amountText,
    currencyCode,
    effectiveDate,
    expenseCommandId.value,
    note,
  ];
}

final class RevisePaymentPayload extends PlanningPayload {
  const RevisePaymentPayload({
    required this.paymentId,
    required this.baseRevision,
    required this.reason,
    this.amountText,
    this.effectiveDate,
    this.note,
  });

  final String paymentId;
  final int baseRevision;
  final String reason;
  final String? amountText;
  final EffectiveDate? effectiveDate;
  final String? note;

  @override
  PlanningCommandKind get kind => PlanningCommandKind.revisePayment;

  @override
  List<Object?> get canonicalFields => [
    paymentId,
    baseRevision,
    reason,
    amountText,
    effectiveDate,
    note,
  ];
}

final class VoidPaymentPayload extends PlanningPayload {
  const VoidPaymentPayload({
    required this.paymentId,
    required this.baseRevision,
    required this.reason,
  });

  final String paymentId;
  final int baseRevision;
  final String reason;

  @override
  PlanningCommandKind get kind => PlanningCommandKind.voidPayment;

  @override
  List<Object?> get canonicalFields => [paymentId, baseRevision, reason];
}

final class AllocatePaymentPayload extends PlanningPayload {
  const AllocatePaymentPayload({
    required this.allocationId,
    required this.paymentId,
    required this.snapshotId,
    required this.amountText,
    this.confirmAdvancePayment = false,
  });

  final String allocationId;
  final String paymentId;
  final String snapshotId;
  final String amountText;
  final bool confirmAdvancePayment;

  @override
  PlanningCommandKind get kind => PlanningCommandKind.allocatePayment;

  @override
  List<Object?> get canonicalFields => [
    allocationId,
    paymentId,
    snapshotId,
    amountText,
    confirmAdvancePayment,
  ];
}

final class WithdrawAllocationPayload extends PlanningPayload {
  const WithdrawAllocationPayload({
    required this.withdrawalId,
    required this.allocationId,
  });

  final String withdrawalId;
  final String allocationId;

  @override
  PlanningCommandKind get kind => PlanningCommandKind.withdrawAllocation;

  @override
  List<Object?> get canonicalFields => [withdrawalId, allocationId];
}

// ---------------------------------------------------------------------------
// Stored planning state

/// A stored benchmark price with its correction reason and audit time.
final class StoredBenchmarkPrice {
  const StoredBenchmarkPrice({
    required this.record,
    required this.replacementReason,
    required this.recordedAtUtc,
  });

  final BenchmarkPriceRecord record;

  /// Why [BenchmarkPriceRecord.replacesId] was replaced.
  final String? replacementReason;
  final DateTime recordedAtUtc;
}

/// A saved estimate as stored. [snapshot] is decoded exactly as saved.
final class StoredSnapshot {
  const StoredSnapshot({
    required this.snapshot,
    required this.storedPolicyStatus,
    required this.knownToBuild,
    required this.recordedAtUtc,
    this.withdrawnReason,
  });

  final AssessmentSnapshot snapshot;

  /// The stored `policy_status` text (`unapproved` or `approved`).
  final String storedPolicyStatus;

  /// False when this build does not implement the snapshot's policy ID
  /// (`policyUnknownToBuild`); it is shown as saved, never re-evaluated.
  final bool knownToBuild;
  final DateTime recordedAtUtc;
  final String? withdrawnReason;

  String get id => snapshot.id;

  bool get isWithdrawn => withdrawnReason != null;
}

/// Every planning record at one planning revision.
final class PlanningState {
  PlanningState({
    required this.revision,
    List<StoredBenchmarkPrice> prices = const [],
    List<BenchmarkRetirement> retirements = const [],
    List<StartAssertionRecord> assertions = const [],
    List<StoredSnapshot> snapshots = const [],
    List<PaymentRecord> payments = const [],
    List<PaymentAllocation> allocations = const [],
  }) : prices = List.unmodifiable(prices),
       retirements = List.unmodifiable(retirements),
       assertions = List.unmodifiable(assertions),
       snapshots = List.unmodifiable(snapshots),
       payments = List.unmodifiable(payments),
       allocations = List.unmodifiable(allocations);

  final int revision;
  final List<StoredBenchmarkPrice> prices;
  final List<BenchmarkRetirement> retirements;
  final List<StartAssertionRecord> assertions;
  final List<StoredSnapshot> snapshots;

  /// Every payment revision.
  final List<PaymentRecord> payments;
  final List<PaymentAllocation> allocations;

  late final List<BenchmarkPriceRecord> priceRecords = [
    for (final p in prices) p.record,
  ];

  /// The planning inputs of an evaluation: active benchmark prices, the
  /// active exact-date start assertion and the payment-linked expenses.
  PlanningInputs get inputs => PlanningInputs(
    benchmarks: activeBenchmarkPrices(priceRecords, retirements),
    assertion: evaluatorAssertion(assertions),
    paymentLinkedExpenses: paymentLinkedExpenses(payments),
  );

  StoredSnapshot? snapshotById(String id) {
    for (final s in snapshots) {
      if (s.id == id) return s;
    }
    return null;
  }

  /// The snapshot that revises [id], if any.
  StoredSnapshot? supersederOf(String id) {
    for (final s in snapshots) {
      if (s.snapshot.supersedesId == id) return s;
    }
    return null;
  }

  PaymentRecord? currentPayment(String paymentId) {
    PaymentRecord? head;
    for (final p in payments) {
      if (p.paymentId != paymentId) continue;
      if (head == null || p.revision > head.revision) head = p;
    }
    return head;
  }
}

// ---------------------------------------------------------------------------
// Planned writes

/// A benchmark price to append, with the correction reason of a
/// replacement.
final class BenchmarkPriceWrite {
  const BenchmarkPriceWrite(this.record, {this.replacementReason});

  final BenchmarkPriceRecord record;
  final String? replacementReason;
}

/// A snapshot to append, with the stored record behind each benchmark used
/// (aligned with `snapshot.benchmarksUsed`).
final class SnapshotWrite {
  SnapshotWrite(this.snapshot, List<BenchmarkPriceRecord> benchmarkRecords)
    : benchmarkRecords = List.unmodifiable(benchmarkRecords);

  final AssessmentSnapshot snapshot;
  final List<BenchmarkPriceRecord> benchmarkRecords;
}

/// A withdrawal annotation of a saved snapshot.
final class SnapshotAnnotation {
  const SnapshotAnnotation({
    required this.id,
    required this.snapshotId,
    required this.reason,
  });

  final String id;
  final String snapshotId;
  final String reason;
}

/// Everything one planning command appends; committed together or not at
/// all.
final class PlanningChanges {
  PlanningChanges({
    List<BenchmarkPriceWrite> prices = const [],
    List<BenchmarkRetirement> retirements = const [],
    List<StartAssertionRecord> assertions = const [],
    List<SnapshotWrite> snapshots = const [],
    List<SnapshotAnnotation> annotations = const [],
    List<PaymentRecord> payments = const [],
    List<PaymentAllocation> allocations = const [],
  }) : prices = List.unmodifiable(prices),
       retirements = List.unmodifiable(retirements),
       assertions = List.unmodifiable(assertions),
       snapshots = List.unmodifiable(snapshots),
       annotations = List.unmodifiable(annotations),
       payments = List.unmodifiable(payments),
       allocations = List.unmodifiable(allocations);

  final List<BenchmarkPriceWrite> prices;
  final List<BenchmarkRetirement> retirements;
  final List<StartAssertionRecord> assertions;
  final List<SnapshotWrite> snapshots;
  final List<SnapshotAnnotation> annotations;
  final List<PaymentRecord> payments;
  final List<PaymentAllocation> allocations;
}

/// A planner's decision for one command.
sealed class PlanningPlan {
  const PlanningPlan();
}

final class PlanningWrite extends PlanningPlan {
  const PlanningWrite(this.changes);

  final PlanningChanges changes;
}

final class PlanningReject extends PlanningPlan {
  const PlanningReject(this.result);

  final PlanningCommandResult result;
}

/// Validates one planning command against the planning state and the
/// confirmed ledger, inside the write transaction. Must be pure.
typedef PlanningPlanner = PlanningPlan Function(
  PlanningState state,
  LedgerSnapshot ledger,
);

PlanningPlan _invalid(List<FieldError> errors) =>
    PlanningReject(PlanningValidationFailed(errors));

PlanningPlan _field(String field, FieldErrorCode code) =>
    _invalid([FieldError(field, code)]);

/// The production planner for [command].
PlanningPlan planPlanningCommand(
  PlanningCommand command,
  PlanningState state,
  LedgerSnapshot ledger, {
  CurrencyRegistry currencies = CurrencyRegistry.bundled,
}) {
  final today = ledger.context.today;
  switch (command.payload) {
    case RecordBenchmarkPricePayload p:
      return _price(
        state,
        today,
        currencies,
        id: p.priceId,
        date: p.priceDate,
        text: p.priceText,
        currency: p.currencyCode,
        unit: p.unit,
        source: p.source,
      );
    case ReplaceBenchmarkPricePayload p:
      if (p.reason.trim().isEmpty) {
        return _field('reason', FieldErrorCode.required);
      }
      return _price(
        state,
        today,
        currencies,
        id: p.priceId,
        date: p.priceDate,
        text: p.priceText,
        currency: p.currencyCode,
        unit: p.unit,
        source: p.source,
        replacesId: p.replacesId,
        reason: p.reason.trim(),
      );
    case RetireBenchmarkPricePayload p:
      return switch (validateBenchmarkRetirement(
        priceId: p.priceId,
        reason: p.reason,
        records: state.priceRecords,
        retirements: state.retirements,
      )) {
        Valid(:final value) => PlanningWrite(
          PlanningChanges(retirements: [value]),
        ),
        Invalid(:final errors) => _invalid(errors),
      };
    case AssertStartDatePayload p:
      return _assertion(
        validateStartAssertion(
          id: p.assertionId,
          kind: p.assertionKind,
          start: p.start,
          end: p.end,
          evidenceSource: p.evidenceSource,
          reason: p.reason,
          today: today,
          history: state.assertions,
          priorId: p.priorId,
        ),
      );
    case WithdrawStartAssertionPayload p:
      return _assertion(
        withdrawStartAssertion(
          id: p.assertionId,
          priorId: p.priorId,
          reason: p.reason,
          history: state.assertions,
        ),
      );
    case SaveSnapshotPayload p:
      return _saveSnapshot(command, p.snapshot, state);
    case WithdrawSnapshotPayload p:
      final errors = <FieldError>[
        if (!isValidStableId(p.annotationId))
          const FieldError('annotationId', FieldErrorCode.invalidStableId),
        if (p.reason.trim().isEmpty)
          const FieldError('reason', FieldErrorCode.required),
      ];
      final saved = state.snapshotById(p.snapshotId);
      if (saved == null) {
        errors.add(const FieldError('snapshotId', FieldErrorCode.invalidLink));
      } else if (saved.isWithdrawn) {
        errors.add(
          const FieldError('snapshotId', FieldErrorCode.alreadyVoided),
        );
      }
      if (errors.isNotEmpty) return _invalid(errors);
      return PlanningWrite(
        PlanningChanges(
          annotations: [
            SnapshotAnnotation(
              id: p.annotationId,
              snapshotId: p.snapshotId,
              reason: p.reason.trim(),
            ),
          ],
        ),
      );
    case RecordPaymentPayload p:
      final linked = p.linkedOperationId;
      return _payment(
        validatePayment(
          paymentId: p.paymentId,
          amountText: p.amountText,
          currencyCode: p.currencyCode,
          effectiveDate: p.effectiveDate,
          today: today,
          note: p.note,
          link: p.link == PaymentLedgerLink.createdExpense
              ? PaymentLedgerLink.existingExpense
              : p.link,
          linkedOperationId: linked,
          linkedExpense: linked == null ? null : ledger.context.tipOf(linked),
          payments: state.payments,
          currencies: currencies,
        ),
      );
    case RecordPaymentWithExpensePayload p:
      return _payment(
        validatePayment(
          paymentId: p.paymentId,
          amountText: p.amountText,
          currencyCode: p.currencyCode,
          effectiveDate: p.effectiveDate,
          today: today,
          note: p.note,
          link: PaymentLedgerLink.createdExpense,
          linkedOperationId: p.expenseOperationId,
          payments: state.payments,
          currencies: currencies,
        ),
      );
    case RevisePaymentPayload p:
      final prior = state.currentPayment(p.paymentId);
      if (prior == null) return _field('paymentId', FieldErrorCode.invalidLink);
      if (prior.revision != p.baseRevision) {
        return const PlanningReject(
          PlanningConflict(ConflictReason.staleRevision),
        );
      }
      if (p.effectiveDate?.isFutureOn(today) ?? false) {
        return _field('effectiveDate', FieldErrorCode.invalidDate);
      }
      return _payment(
        revisePayment(
          prior: prior,
          reason: p.reason,
          amountText: p.amountText,
          effectiveDate: p.effectiveDate,
          note: p.note,
        ),
      );
    case VoidPaymentPayload p:
      final prior = state.currentPayment(p.paymentId);
      if (prior == null) return _field('paymentId', FieldErrorCode.invalidLink);
      if (prior.revision != p.baseRevision) {
        return const PlanningReject(
          PlanningConflict(ConflictReason.staleRevision),
        );
      }
      return _payment(voidPayment(prior: prior, reason: p.reason));
    case AllocatePaymentPayload p:
      final payment = state.currentPayment(p.paymentId);
      final saved = state.snapshotById(p.snapshotId);
      if (payment == null) {
        return _field('paymentId', FieldErrorCode.invalidLink);
      }
      if (saved == null) {
        return _field('snapshotId', FieldErrorCode.invalidLink);
      }
      if (saved.isWithdrawn) {
        return _field('snapshotId', FieldErrorCode.notAllowedForMode);
      }
      return switch (validateAllocation(
        id: p.allocationId,
        payment: payment,
        snapshot: saved.snapshot,
        amountText: p.amountText,
        allocations: state.allocations,
        confirmAdvancePayment: p.confirmAdvancePayment,
      )) {
        Valid(:final value) => PlanningWrite(
          PlanningChanges(allocations: [value]),
        ),
        Invalid(:final errors) => _invalid(errors),
      };
    case WithdrawAllocationPayload p:
      final active = activeAllocations(state.allocations)
          .where((a) => a.id == p.allocationId)
          .firstOrNull;
      if (active == null) {
        return _field('allocationId', FieldErrorCode.invalidLink);
      }
      if (state.allocations.any((a) => a.id == p.withdrawalId)) {
        return _field('withdrawalId', FieldErrorCode.invalidStableId);
      }
      return switch (withdrawAllocation(
        allocation: active,
        id: p.withdrawalId,
      )) {
        Valid(:final value) => PlanningWrite(
          PlanningChanges(allocations: [value]),
        ),
        Invalid(:final errors) => _invalid(errors),
      };
    default:
      return _field('payload', FieldErrorCode.invalidFormat);
  }
}

PlanningPlan _price(
  PlanningState state,
  CalendarDate today,
  CurrencyRegistry currencies, {
  required String id,
  required CalendarDate? date,
  required String text,
  required String currency,
  required BenchmarkUnitCode? unit,
  required String source,
  String? replacesId,
  String? reason,
}) => switch (validateBenchmarkPrice(
  id: id,
  priceDate: date,
  priceText: text,
  currencyCode: currency,
  unit: unit,
  source: source,
  today: today,
  existing: state.priceRecords,
  retirements: state.retirements,
  replacesId: replacesId,
  currencies: currencies,
)) {
  Valid(:final value) => PlanningWrite(
    PlanningChanges(
      prices: [BenchmarkPriceWrite(value, replacementReason: reason)],
    ),
  ),
  Invalid(:final errors) => _invalid(errors),
};

PlanningPlan _assertion(AssertionCheck check) => switch (check) {
  AssertionAccepted(:final record) => PlanningWrite(
    PlanningChanges(assertions: [record]),
  ),
  AssertionRejected(:final errors) => _invalid(errors),
  AssertionOutOfRange(:final issue) => PlanningReject(
    PlanningNeedsReview([issue]),
  ),
};

PlanningPlan _payment(Validated<PaymentRecord> validated) =>
    switch (validated) {
      Valid(:final value) => PlanningWrite(PlanningChanges(payments: [value])),
      Invalid(:final errors) => _invalid(errors),
    };

/// Revalidates a previewed snapshot on submit: it must have been built at
/// the expected revisions, reproduce from its own stored inputs (invariant
/// 2), use only active benchmark records, and link to a saved original.
PlanningPlan _saveSnapshot(
  PlanningCommand command,
  AssessmentSnapshot s,
  PlanningState state,
) {
  final errors = <FieldError>[];
  if (!isValidStableId(s.id) || state.snapshotById(s.id) != null) {
    errors.add(const FieldError('snapshotId', FieldErrorCode.invalidStableId));
  }
  if (s.planningRevision != command.expectedPlanningRevision ||
      s.ledgerRevision != command.expectedLedgerRevision) {
    errors.add(
      const FieldError('expectedRevision', FieldErrorCode.doesNotMatchLedger),
    );
  }
  if (policyById(s.policyId) == null) {
    errors.add(const FieldError('policyId', FieldErrorCode.invalidLink));
  }
  final supersedes = s.supersedesId;
  if (supersedes == null) {
    final open = state.snapshots.any(
      (o) =>
          o.snapshot.asOfDate == s.asOfDate &&
          !o.isWithdrawn &&
          state.supersederOf(o.id) == null,
    );
    if (open) {
      errors.add(const FieldError('supersedesId', FieldErrorCode.required));
    }
  } else {
    final original = state.snapshotById(supersedes);
    if (original == null ||
        state.supersederOf(supersedes) != null ||
        original.snapshot.asOfDate != s.asOfDate) {
      errors.add(const FieldError('supersedesId', FieldErrorCode.invalidLink));
    }
  }
  if (errors.isNotEmpty) return _invalid(errors);
  if (sha256Hex(utf8.encode(s.inputsEncoding)) != s.inputsDigest ||
      reevaluateSnapshot(s) is! Reproduced) {
    return _field('inputsDigest', FieldErrorCode.doesNotMatchLedger);
  }
  final active = [
    for (final r in state.priceRecords)
      if (benchmarkStatus(r, state.priceRecords, state.retirements) ==
          BenchmarkRecordStatus.active)
        r,
  ];
  final used = <BenchmarkPriceRecord>[];
  for (final b in s.benchmarksUsed) {
    final record = active
        .where(
          (r) =>
              r.priceDate == b.priceDate &&
              r.price == b.price &&
              r.unitMassMg == b.unitMassMg &&
              r.purity == b.purity &&
              r.source == b.source,
        )
        .firstOrNull;
    if (record == null) {
      return _field('benchmarks', FieldErrorCode.invalidLink);
    }
    used.add(record);
  }
  return PlanningWrite(PlanningChanges(snapshots: [SnapshotWrite(s, used)]));
}
