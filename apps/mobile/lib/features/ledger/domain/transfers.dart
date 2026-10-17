/// Linked own-account transfers, fees, FX evidence and untracked endpoints.
///
/// A transfer is one operation: both principal legs and any fee commit,
/// correct and void together. Principal is never income or spending; a fee
/// is a separate expense movement inside the same operation. Cross-currency
/// transfers keep both entered amounts and their exact implied rate. An
/// untracked owned endpoint is resolved by revising the same operation, never
/// by adding a second movement. Pure Dart: no Flutter, database or network.
library;

import '../../../core/money/currency_registry.dart';
import '../../../core/money/money.dart';
import '../../../core/money/rate_evidence.dart';
import '../../../core/time/effective_date.dart';
import 'accounts.dart';
import 'aggregation.dart';
import 'ledger_command.dart';
import 'ledger_models.dart';

List<Object?> _endpointFields(TransferEndpoint endpoint) => switch (endpoint) {
  TrackedEndpoint(:final accountId) => ['tracked', accountId.value],
  UntrackedEndpoint(:final label) => ['untracked', label],
};

List<Object?>? _rateFields(RateEvidence? evidence) => evidence == null
    ? null
    : [
        evidence.id,
        evidence.rate.base,
        evidence.rate.quote,
        evidence.rate.quotePerBase,
        evidence.asOf,
        evidence.origin,
        evidence.source,
      ];

/// Payload of a transfer between owned accounts. Amounts are positive
/// magnitudes; [destinationAmount] is required only for unlike currencies.
final class TransferPayload extends CommandPayload {
  const TransferPayload({
    required this.source,
    required this.destination,
    required this.sourceAmount,
    required this.effectiveDate,
    this.destinationAmount,
    this.fee,
    this.feeAccountId,
    this.feeCategoryId,
    this.suppliedRate,
    this.note,
    this.confirmRebaseAccounts = const {},
    this.entrySource = EntrySource.manual,
  });

  final TransferEndpoint source;
  final TransferEndpoint destination;
  final Money sourceAmount;
  final Money? destinationAmount;
  final EffectiveDate effectiveDate;

  /// A separately confirmed fee, recorded as an expense of [feeAccountId]
  /// (default: the tracked source, else the tracked destination).
  final Money? fee;
  final AccountId? feeAccountId;
  final String? feeCategoryId;
  final RateEvidence? suppliedRate;
  final String? note;

  /// Accounts whose later opening value the user confirmed already includes
  /// this transfer's leg dated before it. Only those legs are absorbed.
  final Set<AccountId> confirmRebaseAccounts;

  /// How the transfer was supplied: `slip` for a confirmed capture (005).
  final EntrySource entrySource;

  @override
  OperationKind get kind => OperationKind.transfer;

  @override
  List<Object?> get canonicalFields => [
    _endpointFields(source),
    _endpointFields(destination),
    sourceAmount,
    destinationAmount,
    effectiveDate,
    fee,
    feeAccountId?.value,
    feeCategoryId,
    _rateFields(suppliedRate),
    note,
    [for (final id in confirmRebaseAccounts) id.value]..sort(),
    // Only a non-manual source is encoded, so every existing transfer
    // keeps its digest (receipts and retries still match).
    if (entrySource != EntrySource.manual) entrySource,
  ];
}

/// Negates a positive int64 magnitude, which cannot overflow.
Money _neg(Money amount) => (amount.negated() as MoneyOk<Money>).value;

/// Validates a new transfer.
CommandPlan planTransfer(LedgerCommand command, LedgerContext context) {
  final payload = command.payload;
  if (payload is! TransferPayload) {
    throw ArgumentError.value(payload.kind, 'command', 'not a transfer');
  }
  return buildTransferRevision(
    payload,
    context,
    RevisionTarget.newOperation(command),
  );
}

/// Builds the single revision holding both legs and the fee for [target].
CommandPlan buildTransferRevision(
  TransferPayload payload,
  LedgerContext context,
  RevisionTarget target,
) {
  final source = payload.source;
  final destination = payload.destination;
  if (source is UntrackedEndpoint && destination is UntrackedEndpoint) {
    return rejectFields([
      const FieldError('destination', FieldErrorCode.invalidEndpoint),
    ]);
  }
  if (source is TrackedEndpoint &&
      destination is TrackedEndpoint &&
      source.accountId == destination.accountId) {
    return rejectFields([
      const FieldError('destination', FieldErrorCode.sameAccount),
    ]);
  }
  for (final (field, endpoint) in [
    ('source', source),
    ('destination', destination),
  ]) {
    if (endpoint is TrackedEndpoint &&
        !context.accounts.containsKey(endpoint.accountId)) {
      return rejectFields([FieldError(field, FieldErrorCode.unknownAccount)]);
    }
  }

  final sourceAmount = payload.sourceAmount;
  if (!sourceAmount.isPositive) {
    return rejectFields([
      const FieldError('sourceAmount', FieldErrorCode.mustBePositive),
    ]);
  }
  if (source is TrackedEndpoint &&
      context.accounts[source.accountId]!.currency != sourceAmount.currency) {
    return rejectFields([
      const FieldError('sourceAmount', FieldErrorCode.currencyMismatch),
    ]);
  }
  final destinationCurrency = destination is TrackedEndpoint
      ? context.accounts[destination.accountId]!.currency
      : (payload.destinationAmount?.currency ?? sourceAmount.currency);
  final amounts = _pairedAmounts(
    sourceAmount,
    payload.destinationAmount,
    destinationCurrency,
  );
  final Money destinationAmount;
  final FxRate? impliedRate;
  switch (amounts) {
    case _PairRejected(:final plan):
      return plan;
    case _Paired(:final amount, :final rate):
      destinationAmount = amount;
      impliedRate = rate;
  }

  final supplied = payload.suppliedRate;
  if (supplied != null && sourceAmount.currency == destinationCurrency) {
    return rejectFields([
      const FieldError('suppliedRate', FieldErrorCode.notAllowedForMode),
    ]);
  }
  if (supplied != null) {
    final pair = {supplied.rate.base.code, supplied.rate.quote.code};
    if (!pair.containsAll([
      sourceAmount.currency.code,
      destinationCurrency.code,
    ])) {
      return rejectFields([
        const FieldError('suppliedRate', FieldErrorCode.currencyMismatch),
      ]);
    }
    if (supplied.asOf != payload.effectiveDate.date) {
      return rejectFields([
        const FieldError('suppliedRate', FieldErrorCode.invalidDate),
      ]);
    }
  }

  final movements = <Movement>[
    if (source is TrackedEndpoint)
      Movement(
        accountId: source.accountId,
        amount: _neg(sourceAmount),
        role: MovementRole.principal,
      ),
    if (destination is TrackedEndpoint)
      Movement(
        accountId: destination.accountId,
        amount: destinationAmount,
        role: MovementRole.principal,
      ),
  ];

  final fee = payload.fee;
  AccountId? feeAccountId;
  if (fee != null) {
    feeAccountId =
        payload.feeAccountId ??
        switch (source) {
          TrackedEndpoint(:final accountId) => accountId,
          UntrackedEndpoint() => (destination as TrackedEndpoint).accountId,
        };
    final feeAccount = context.accounts[feeAccountId];
    if (feeAccount == null) {
      return rejectFields([
        const FieldError('feeAccountId', FieldErrorCode.unknownAccount),
      ]);
    }
    // The fee is paid from one side of this transfer, never a third
    // account.
    final endpoints = {
      for (final e in [source, destination])
        if (e is TrackedEndpoint) e.accountId,
    };
    if (!endpoints.contains(feeAccountId)) {
      return rejectFields([
        const FieldError('feeAccountId', FieldErrorCode.invalidEndpoint),
      ]);
    }
    if (fee.currency != feeAccount.currency) {
      return rejectFields([
        const FieldError('fee', FieldErrorCode.currencyMismatch),
      ]);
    }
    if (!fee.isPositive) {
      return rejectFields([
        const FieldError('fee', FieldErrorCode.mustBePositive),
      ]);
    }
    movements.add(
      Movement(
        accountId: feeAccountId,
        amount: _neg(fee),
        role: MovementRole.fee,
      ),
    );
  }

  final date = checkPostingDate(payload.effectiveDate, today: context.today);
  if (date is DraftOnlyDate) return rejectForReview(date.issues);
  final blocked = [
    ..._postingIssues(movements, payload.effectiveDate, context),
    ...openingOrderIssues(
      movements: movements,
      date: payload.effectiveDate,
      context: context,
      self: target.operationId,
      allowBeforeFor: payload.confirmRebaseAccounts,
    ),
  ];
  if (blocked.isNotEmpty) return rejectForReview(blocked);

  return PlannedRevisions([
    OperationRevision(
      operationId: target.operationId,
      revision: target.revision,
      parentRevision: target.parentRevision,
      commandId: target.commandId,
      type: EntryType.transfer,
      state: RecordState.confirmed,
      effectiveDate: payload.effectiveDate,
      movements: movements,
      source: payload.entrySource,
      recordedAtUtc: context.recordedAtUtc,
      categoryId: payload.feeCategoryId,
      note: payload.note,
      reason: target.reason,
      transfer: TransferDetails(
        source: source,
        destination: destination,
        sourceAmount: sourceAmount,
        destinationAmount: destinationAmount,
        impliedRate: impliedRate,
        suppliedRate: supplied,
        fee: fee,
        feeAccountId: feeAccountId,
      ),
    ),
  ]);
}

sealed class _Pairing {
  const _Pairing();
}

final class _Paired extends _Pairing {
  const _Paired(this.amount, this.rate);

  final Money amount;
  final FxRate? rate;
}

final class _PairRejected extends _Pairing {
  const _PairRejected(this.plan);

  final PlanRejected plan;
}

/// The destination magnitude and, for unlike currencies, the exact rate
/// implied by both authoritative amounts (source per one destination unit).
_Pairing _pairedAmounts(
  Money sourceAmount,
  Money? destinationAmount,
  Currency destinationCurrency, {
  String field = 'destinationAmount',
}) {
  _PairRejected invalid(FieldErrorCode code) =>
      _PairRejected(rejectFields([FieldError(field, code)]));
  if (destinationAmount == null) {
    if (destinationCurrency == sourceAmount.currency) {
      return _Paired(sourceAmount, null);
    }
    return _PairRejected(
      rejectForReview([const ReviewIssue(ReviewIssueCode.missingFx)]),
    );
  }
  if (destinationAmount.currency != destinationCurrency) {
    return invalid(FieldErrorCode.currencyMismatch);
  }
  if (!destinationAmount.isPositive) {
    return invalid(FieldErrorCode.mustBePositive);
  }
  if (destinationAmount.currency == sourceAmount.currency) {
    if (destinationAmount != sourceAmount) {
      return invalid(FieldErrorCode.principalMismatch);
    }
    return _Paired(destinationAmount, null);
  }
  final rate = FxRate.implied(
    baseAmount: destinationAmount,
    quoteAmount: sourceAmount,
  );
  return switch (rate) {
    MoneyOk(:final value) => _Paired(destinationAmount, value),
    MoneyFailure(:final code) => invalid(fieldErrorFromMoney(code)),
  };
}

List<ReviewIssue> _postingIssues(
  List<Movement> movements,
  EffectiveDate date,
  LedgerContext context,
) {
  final issues = <ReviewIssue>[];
  for (final movement in movements) {
    final posting = checkPostingTarget(
      accountId: movement.accountId,
      effectiveDate: date.date,
      groups: context.groups,
      aggregationRevisions: context.aggregationRevisions,
    );
    if (posting is PostingBlocked && !issues.contains(posting.issue)) {
      issues.add(posting.issue);
    }
  }
  return issues;
}

/// Dated evidence of the exact rate implied by a cross-currency transfer
/// revision, usable for reporting on that date only. Null for same-currency
/// transfers.
RateEvidence? impliedRateEvidence(
  OperationRevision revision, {
  required String id,
  required String source,
}) {
  final rate = revision.transfer?.impliedRate;
  if (rate == null) return null;
  return RateEvidence(
    id: id,
    rate: rate,
    asOf: revision.effectiveDate.date,
    origin: RateOrigin.impliedFromTransfer,
    source: source,
    recordedAtUtc: revision.recordedAtUtc,
  );
}

/// Links the untracked side of an existing transfer to a tracked account by
/// revising the same operation.
final class ResolveTransferPayload extends CommandPayload {
  const ResolveTransferPayload({
    required this.operationId,
    required this.baseRevision,
    required this.accountId,
    required this.reason,
    this.counterpartAmount,
    this.confirmRebase = false,
  });

  final OperationId operationId;

  /// The transfer revision the user reviewed.
  final int baseRevision;
  final AccountId accountId;
  final String reason;

  /// The amount on the linked side, required when its currency differs.
  final Money? counterpartAmount;

  /// Explicit confirmation that the linked account's opening, dated after
  /// the transfer, already includes it. The opening stays the anchor, so the
  /// linked leg is never added on top of it.
  final bool confirmRebase;

  @override
  OperationKind get kind => OperationKind.resolveTransfer;

  @override
  List<Object?> get canonicalFields => [
    operationId.value,
    baseRevision,
    accountId.value,
    reason,
    counterpartAmount,
    confirmRebase,
  ];
}

/// Evidence that a newly linked account's balance accounts for a transfer.
sealed class EndpointEvidence {
  const EndpointEvidence();
}

/// An opening that precedes the transfer (see [isBeforeOpening]): the
/// transfer adds to it.
final class OpeningPredates extends EndpointEvidence {
  const OpeningPredates();
}

/// The transfer precedes the account's only opening, which therefore already
/// includes it.
final class OpeningIncludes extends EndpointEvidence {
  const OpeningIncludes(this.opening);

  final OperationRevision opening;
}

/// No opening; [covered] when a confirmed observation of the account is
/// dated after the transfer or explicitly includes it.
final class NoOpening extends EndpointEvidence {
  const NoOpening({required this.covered});

  final bool covered;
}

/// Ambiguous: several openings exist.
final class OpeningAmbiguous extends EndpointEvidence {
  const OpeningAmbiguous();
}

/// Same day as the opening with unknown order: the opening's coverage must
/// include or exclude the transfer first.
final class OpeningOrderUnknown extends EndpointEvidence {
  const OpeningOrderUnknown(this.opening);

  final OperationRevision opening;
}

/// Decides what establishes [account]'s balance relative to a transfer
/// dated [transferDate].
EndpointEvidence endpointEvidence({
  required Account account,
  required EffectiveDate transferDate,
  required LedgerContext context,
  required OperationId transferId,
}) {
  final openings = [
    for (final revision in context.current)
      if (revision.isActive &&
          revision.operationId != transferId &&
          revision.movements.any(
            (m) => m.accountId == account.id && m.role == MovementRole.opening,
          ))
        revision,
  ];
  if (openings.length > 1) return const OpeningAmbiguous();
  if (openings.length == 1) {
    final opening = openings.single;
    return switch (openingOrder(transferId, transferDate, opening)) {
      OpeningOrder.before => OpeningIncludes(opening),
      OpeningOrder.after => const OpeningPredates(),
      OpeningOrder.unknown => OpeningOrderUnknown(opening),
    };
  }
  final covered = context.current.any((r) {
    final observed = r.observation;
    if (!r.isActive || observed == null || observed.accountId != account.id) {
      return false;
    }
    if (observed.coverage.included.contains(transferId)) {
      return !r.effectiveDate.date.isBefore(transferDate.date);
    }
    return compareChronology(transferDate, r.effectiveDate) ==
            ChronologyRelation.before ||
        r.effectiveDate.date.isAfter(transferDate.date);
  });
  return NoOpening(covered: covered);
}

/// Validates linking an untracked endpoint. Without an earlier opening or a
/// covering observation the resolution stays pending. An opening that
/// already includes the transfer needs explicit confirmation and then stays
/// the anchor. A transfer with active linked reversals stays pending too:
/// they would have to be linked in the same step.
CommandPlan planResolveTransfer(LedgerCommand command, LedgerContext context) {
  final payload = command.payload;
  if (payload is! ResolveTransferPayload) {
    throw ArgumentError.value(payload.kind, 'command', 'not a resolution');
  }
  final tip = context.tipOf(payload.operationId);
  final details = tip?.transfer;
  if (tip == null || details == null || !tip.isActive || details.isComplete) {
    return rejectFields([
      const FieldError('operationId', FieldErrorCode.invalidLink),
    ]);
  }
  if (tip.revision != payload.baseRevision) {
    return const PlanRejected(Conflict(ConflictReason.staleRevision));
  }
  final reason = payload.reason.trim();
  if (reason.isEmpty) {
    return rejectFields([const FieldError('reason', FieldErrorCode.required)]);
  }
  final account = context.accounts[payload.accountId];
  if (account == null) {
    return rejectFields([
      const FieldError('accountId', FieldErrorCode.unknownAccount),
    ]);
  }
  final reversals = [
    for (final r in context.current)
      if (r.isActive && r.linkedOperationId == tip.operationId)
        r.operationId.value,
  ]..sort();
  if (reversals.isNotEmpty) {
    return rejectForReview([
      ReviewIssue(ReviewIssueCode.dependentRecords, reversals),
    ]);
  }
  final linkingDestination = details.destination is UntrackedEndpoint;
  final other = linkingDestination ? details.source : details.destination;
  if (other is TrackedEndpoint && other.accountId == account.id) {
    return rejectFields([
      const FieldError('accountId', FieldErrorCode.sameAccount),
    ]);
  }

  // The amount on the side being linked, in the linked account's currency.
  var sideAmount = linkingDestination
      ? details.destinationAmount
      : details.sourceAmount;
  final counterpart = payload.counterpartAmount;
  if (counterpart != null) {
    if (counterpart.currency != account.currency) {
      return rejectFields([
        const FieldError('counterpartAmount', FieldErrorCode.currencyMismatch),
      ]);
    }
    if (!counterpart.isPositive) {
      return rejectFields([
        const FieldError('counterpartAmount', FieldErrorCode.mustBePositive),
      ]);
    }
    final otherAmount = linkingDestination
        ? details.sourceAmount
        : details.destinationAmount;
    if (counterpart.currency == otherAmount.currency &&
        counterpart != otherAmount) {
      return rejectFields([
        const FieldError('counterpartAmount', FieldErrorCode.principalMismatch),
      ]);
    }
    sideAmount = counterpart;
  } else if (sideAmount.currency != account.currency) {
    return rejectForReview([const ReviewIssue(ReviewIssueCode.missingFx)]);
  }

  final newSourceAmount = linkingDestination
      ? details.sourceAmount
      : sideAmount;
  final newDestinationAmount = linkingDestination
      ? sideAmount
      : details.destinationAmount;
  FxRate? impliedRate;
  if (newSourceAmount.currency != newDestinationAmount.currency) {
    final rate = FxRate.implied(
      baseAmount: newDestinationAmount,
      quoteAmount: newSourceAmount,
    );
    if (rate is! MoneyOk<FxRate>) {
      return rejectFields([
        const FieldError('counterpartAmount', FieldErrorCode.invalidFormat),
      ]);
    }
    impliedRate = rate.value;
  }

  final signed = linkingDestination ? sideAmount : _neg(sideAmount);
  final evidence = endpointEvidence(
    account: account,
    transferDate: tip.effectiveDate,
    context: context,
    transferId: tip.operationId,
  );
  switch (evidence) {
    case OpeningPredates() || NoOpening(covered: true):
      break;
    case OpeningOrderUnknown(:final opening):
      return rejectForReview([
        ReviewIssue(ReviewIssueCode.unresolvedCoverage, [
          opening.operationId.value,
          tip.operationId.value,
        ]),
      ]);
    case NoOpening() || OpeningAmbiguous():
      return rejectForReview([
        ReviewIssue(ReviewIssueCode.transferResolutionPending, [
          tip.operationId.value,
          account.id.value,
        ]),
      ]);
    case OpeningIncludes(:final opening):
      if (!payload.confirmRebase) {
        return rejectForReview([
          ReviewIssue(ReviewIssueCode.rebaseConfirmationRequired, [
            opening.operationId.value,
          ]),
        ]);
      }
  }

  final linked = Movement(
    accountId: account.id,
    amount: signed,
    role: MovementRole.principal,
  );
  final movements = linkingDestination
      ? [
          ...tip.movements.where((m) => m.role == MovementRole.principal),
          linked,
        ]
      : [
          linked,
          ...tip.movements.where((m) => m.role == MovementRole.principal),
        ];
  final resolved = tip.successor(
    commandId: command.id,
    recordedAtUtc: context.recordedAtUtc,
    reason: reason,
    movements: [
      ...movements,
      ...tip.movements.where((m) => m.role != MovementRole.principal),
    ],
    transfer: details.copyWith(
      source: linkingDestination ? null : TrackedEndpoint(account.id),
      destination: linkingDestination ? TrackedEndpoint(account.id) : null,
      sourceAmount: newSourceAmount,
      destinationAmount: newDestinationAmount,
      impliedRate: impliedRate,
    ),
  );
  return PlannedRevisions([resolved]);
}

/// Reverses (part of) a transfer with a dated, linked paired transfer.
/// [amount] leaves the original destination in its currency; [returnedAmount]
/// arrives back at the original source and is required for unlike
/// currencies.
final class TransferReversalPayload extends CommandPayload {
  const TransferReversalPayload({
    required this.originalOperationId,
    required this.amount,
    required this.effectiveDate,
    this.returnedAmount,
    this.note,
  });

  final OperationId originalOperationId;
  final Money amount;
  final Money? returnedAmount;
  final EffectiveDate effectiveDate;
  final String? note;

  @override
  OperationKind get kind => OperationKind.postReversal;

  @override
  List<Object?> get canonicalFields => [
    originalOperationId.value,
    amount,
    returnedAmount,
    effectiveDate,
    note,
  ];
}

OperationRevision? _reversibleTransfer(OperationId id, LedgerContext context) {
  final tip = context.tipOf(id);
  if (tip == null ||
      !tip.isActive ||
      tip.type != EntryType.transfer ||
      tip.transfer == null ||
      tip.transfer!.sale != null) {
    return null;
  }
  return tip;
}

/// The original destination principal not yet reversed, or null when [id]
/// is not an active transfer. [excluding] omits one reversal.
Money? remainingTransferPrincipal(
  OperationId id,
  LedgerContext context, {
  OperationId? excluding,
}) {
  final original = _reversibleTransfer(id, context);
  if (original == null) return null;
  final principal = original.transfer!.destinationAmount;
  var remaining = principal.wideMinorUnits;
  for (final revision in context.current) {
    if (revision.isActive &&
        revision.operationId != excluding &&
        revision.type == EntryType.reversal &&
        revision.linkedOperationId == id &&
        revision.transfer != null) {
      remaining -= revision.transfer!.sourceAmount.wideMinorUnits;
    }
  }
  return switch (Money.fromMinor(principal.currency, remaining)) {
    MoneyOk(:final value) => value,
    MoneyFailure() => null,
  };
}

/// Validates a new transfer reversal.
CommandPlan planTransferReversal(LedgerCommand command, LedgerContext context) {
  final payload = command.payload;
  if (payload is! TransferReversalPayload) {
    throw ArgumentError.value(payload.kind, 'command', 'not a reversal');
  }
  return buildTransferReversalRevision(
    payload,
    context,
    RevisionTarget.newOperation(command),
  );
}

/// Builds a paired reversal revision for [target].
CommandPlan buildTransferReversalRevision(
  TransferReversalPayload payload,
  LedgerContext context,
  RevisionTarget target,
) {
  final original = _reversibleTransfer(payload.originalOperationId, context);
  if (original == null) {
    return rejectFields([
      const FieldError('originalOperationId', FieldErrorCode.invalidLink),
    ]);
  }
  final details = original.transfer!;
  final amount = payload.amount;
  if (amount.currency != details.destinationAmount.currency) {
    return rejectFields([
      const FieldError('amount', FieldErrorCode.currencyMismatch),
    ]);
  }
  if (!amount.isPositive) {
    return rejectFields([
      const FieldError('amount', FieldErrorCode.mustBePositive),
    ]);
  }
  if (payload.effectiveDate.date.isBefore(original.effectiveDate.date)) {
    return rejectFields([
      const FieldError('effectiveDate', FieldErrorCode.beforeOriginal),
    ]);
  }
  final remaining = remainingTransferPrincipal(
    original.operationId,
    context,
    excluding: target.operationId,
  );
  if (remaining == null || amount.compareTo(remaining) > 0) {
    return rejectFields([
      const FieldError('amount', FieldErrorCode.exceedsRemaining),
    ]);
  }
  final Money returned;
  final FxRate? impliedRate;
  switch (_pairedAmounts(
    amount,
    payload.returnedAmount,
    details.sourceAmount.currency,
    field: 'returnedAmount',
  )) {
    case _PairRejected(:final plan):
      return plan;
    case _Paired(:final amount, :final rate):
      returned = amount;
      impliedRate = rate;
  }

  final date = checkPostingDate(payload.effectiveDate, today: context.today);
  if (date is DraftOnlyDate) return rejectForReview(date.issues);

  final movements = <Movement>[
    if (details.destination case TrackedEndpoint(:final accountId))
      Movement(
        accountId: accountId,
        amount: _neg(amount),
        role: MovementRole.principal,
      ),
    if (details.source case TrackedEndpoint(:final accountId))
      Movement(
        accountId: accountId,
        amount: returned,
        role: MovementRole.principal,
      ),
  ];
  final blocked = [
    ..._postingIssues(movements, payload.effectiveDate, context),
    ...openingOrderIssues(
      movements: movements,
      date: payload.effectiveDate,
      context: context,
      self: target.operationId,
    ),
  ];
  if (blocked.isNotEmpty) return rejectForReview(blocked);

  return PlannedRevisions([
    OperationRevision(
      operationId: target.operationId,
      revision: target.revision,
      parentRevision: target.parentRevision,
      commandId: target.commandId,
      type: EntryType.reversal,
      state: RecordState.confirmed,
      effectiveDate: payload.effectiveDate,
      movements: movements,
      source: EntrySource.manual,
      recordedAtUtc: context.recordedAtUtc,
      note: payload.note,
      reason: target.reason,
      linkedOperationId: original.operationId,
      transfer: TransferDetails(
        source: details.destination,
        destination: details.source,
        sourceAmount: amount,
        destinationAmount: returned,
        impliedRate: impliedRate,
      ),
    ),
  ]);
}
