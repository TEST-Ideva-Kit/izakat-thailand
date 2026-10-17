/// Atomic full and partial investment sales.
///
/// A sale is one operation bundling three effects: a valuation observation
/// of the investment just before the sale, the paired transfer of gross
/// proceeds to an owned cash account, and any fee as a separate expense.
/// The observation target is `recorded pre-sale balance - removed value +
/// gross proceeds`, so the derived adjustment equals the realized gain or
/// loss on the removed portion and the remaining recorded value is kept.
/// Gain is never cash income. Units, cost basis and prices are not recorded
/// or guessed. Pure Dart: no Flutter, database or network dependency.
library;

import '../../../core/money/money.dart';
import '../../../core/money/rate_evidence.dart';
import '../../../core/time/effective_date.dart';
import 'accounts.dart';
import 'aggregation.dart';
import 'ledger_command.dart';
import 'ledger_models.dart';
import 'observations.dart';
import 'replay.dart';

/// Payload of a sale from [investmentAccountId] into [cashAccountId].
///
/// Amounts in the investment currency: [recordedPreSaleBalance],
/// [removedValue] and [grossProceeds]. Amounts in the cash currency:
/// [netProceeds], [fee] and, for unlike currencies, [cashProceeds] (gross
/// received before the fee).
final class SalePayload extends CommandPayload {
  SalePayload({
    required this.saleKind,
    required this.investmentAccountId,
    required this.cashAccountId,
    required this.recordedPreSaleBalance,
    required this.effectiveDate,
    this.removedValue,
    this.grossProceeds,
    this.netProceeds,
    this.fee,
    this.feeConfirmed = false,
    this.cashProceeds,
    ObservationCoverage? coverage,
    this.feeCategoryId,
    this.note,
  }) : coverage = coverage ?? ObservationCoverage();

  final SaleKind saleKind;
  final AccountId investmentAccountId;
  final AccountId cashAccountId;
  final Money recordedPreSaleBalance;
  final Money? removedValue;
  final Money? grossProceeds;
  final Money? netProceeds;
  final Money? fee;

  /// Explicit confirmation of [fee], required to derive gross from net.
  final bool feeConfirmed;
  final Money? cashProceeds;
  final EffectiveDate effectiveDate;

  /// Same-day investment movements included before the sale.
  final ObservationCoverage coverage;
  final String? feeCategoryId;
  final String? note;

  @override
  OperationKind get kind => OperationKind.recordSale;

  @override
  List<Object?> get canonicalFields => [
    saleKind,
    investmentAccountId.value,
    cashAccountId.value,
    recordedPreSaleBalance,
    removedValue,
    grossProceeds,
    netProceeds,
    fee,
    feeConfirmed,
    cashProceeds,
    effectiveDate,
    coverageFields(coverage),
    feeCategoryId,
    note,
  ];
}

/// Validates a new sale bundle.
CommandPlan planSale(LedgerCommand command, LedgerContext context) {
  final payload = command.payload;
  if (payload is! SalePayload) {
    throw ArgumentError.value(payload.kind, 'command', 'not a sale');
  }
  return buildSaleRevision(
    payload,
    context,
    RevisionTarget.newOperation(command),
  );
}

PlanRejected _field(String field, FieldErrorCode code) =>
    rejectFields([FieldError(field, code)]);

Money? _plus(Money a, Money b) => switch (a.plus(b)) {
  MoneyOk(:final value) => value,
  MoneyFailure() => null,
};

Money? _minus(Money a, Money b) => switch (a.minus(b)) {
  MoneyOk(:final value) => value,
  MoneyFailure() => null,
};

/// Builds the single sale revision for [target].
CommandPlan buildSaleRevision(
  SalePayload payload,
  LedgerContext context,
  RevisionTarget target,
) {
  final investment = context.accounts[payload.investmentAccountId];
  if (investment == null) {
    return _field('investmentAccountId', FieldErrorCode.unknownAccount);
  }
  final cash = context.accounts[payload.cashAccountId];
  if (cash == null) {
    return _field('cashAccountId', FieldErrorCode.unknownAccount);
  }
  if (cash.id == investment.id) {
    return _field('cashAccountId', FieldErrorCode.sameAccount);
  }
  if (investment.type != AccountType.investment) {
    return _field(
      'investmentAccountId',
      FieldErrorCode.notAllowedForAccountType,
    );
  }

  final preSale = payload.recordedPreSaleBalance;
  if (preSale.currency != investment.currency) {
    return _field('recordedPreSaleBalance', FieldErrorCode.currencyMismatch);
  }
  if (!preSale.isPositive) {
    return _field('recordedPreSaleBalance', FieldErrorCode.mustBePositive);
  }

  // Value removed from the recorded balance.
  final Money removed;
  switch (payload.saleKind) {
    case SaleKind.full:
      final stated = payload.removedValue;
      if (stated != null && stated != preSale) {
        return _field('removedValue', FieldErrorCode.notAllowedForMode);
      }
      removed = preSale;
    case SaleKind.partial:
      final stated = payload.removedValue;
      if (stated == null) {
        return rejectForReview([
          const ReviewIssue(ReviewIssueCode.missingRemovedValue),
        ]);
      }
      if (stated.currency != investment.currency) {
        return _field('removedValue', FieldErrorCode.currencyMismatch);
      }
      if (!stated.isPositive) {
        return _field('removedValue', FieldErrorCode.mustBePositive);
      }
      if (stated.compareTo(preSale) >= 0) {
        return _field('removedValue', FieldErrorCode.exceedsOwnedBalance);
      }
      removed = stated;
  }

  final fee = payload.fee;
  if (fee != null) {
    if (fee.currency != cash.currency) {
      return _field('fee', FieldErrorCode.currencyMismatch);
    }
    if (fee.isNegative) return _field('fee', FieldErrorCode.mustBeNonNegative);
  }
  final net = payload.netProceeds;
  if (net != null) {
    if (net.currency != cash.currency) {
      return _field('netProceeds', FieldErrorCode.currencyMismatch);
    }
    if (!net.isPositive) {
      return _field('netProceeds', FieldErrorCode.mustBePositive);
    }
  }

  // Gross received in the cash currency, derived from net only with an
  // explicitly confirmed fee.
  Money? cashGrossFromNet;
  if (net != null && fee != null && payload.feeConfirmed) {
    cashGrossFromNet = _plus(net, fee);
    if (cashGrossFromNet == null) {
      return _field('netProceeds', FieldErrorCode.overflow);
    }
  }
  final sameCurrency = investment.currency == cash.currency;
  Money? gross = payload.grossProceeds;
  Money? cashGross = sameCurrency ? gross : payload.cashProceeds;
  if (sameCurrency && gross == null) gross = cashGross = cashGrossFromNet;
  if (!sameCurrency && cashGross == null) cashGross = cashGrossFromNet;
  if (gross == null || cashGross == null) {
    if (net != null && cashGrossFromNet == null) {
      return rejectForReview([
        const ReviewIssue(ReviewIssueCode.feeConfirmationRequired),
      ]);
    }
    if (gross == null) {
      return _field('grossProceeds', FieldErrorCode.required);
    }
    return rejectForReview([const ReviewIssue(ReviewIssueCode.missingFx)]);
  }
  if (gross.currency != investment.currency) {
    return _field('grossProceeds', FieldErrorCode.currencyMismatch);
  }
  if (!gross.isPositive) {
    return _field('grossProceeds', FieldErrorCode.mustBePositive);
  }
  if (cashGross.currency != cash.currency) {
    return _field('cashProceeds', FieldErrorCode.currencyMismatch);
  }
  if (!cashGross.isPositive) {
    return _field('cashProceeds', FieldErrorCode.mustBePositive);
  }
  if (net != null) {
    final expected = fee == null ? cashGross : _minus(cashGross, fee);
    if (expected != net) {
      return _field('netProceeds', FieldErrorCode.principalMismatch);
    }
  }
  if (fee != null && fee.compareTo(cashGross) > 0) {
    return _field('fee', FieldErrorCode.exceedsRemaining);
  }
  FxRate? impliedRate;
  if (!sameCurrency) {
    final rate = FxRate.implied(baseAmount: cashGross, quoteAmount: gross);
    if (rate is! MoneyOk<FxRate>) {
      return _field('cashProceeds', FieldErrorCode.invalidFormat);
    }
    impliedRate = rate.value;
  }

  final remaining = _minus(preSale, removed)!;
  final observedTarget = _plus(remaining, gross);
  if (observedTarget == null) {
    return _field('grossProceeds', FieldErrorCode.overflow);
  }

  final date = checkPostingDate(payload.effectiveDate, today: context.today);
  if (date is DraftOnlyDate) return rejectForReview(date.issues);
  for (final account in [investment, cash]) {
    final posting = checkPostingTarget(
      accountId: account.id,
      effectiveDate: payload.effectiveDate.date,
      groups: context.groups,
      aggregationRevisions: context.aggregationRevisions,
    );
    if (posting is PostingBlocked) return rejectForReview([posting.issue]);
  }

  final movements = [
    Movement(
      accountId: investment.id,
      amount: (gross.negated() as MoneyOk<Money>).value,
      role: MovementRole.principal,
    ),
    Movement(
      accountId: cash.id,
      amount: cashGross,
      role: MovementRole.principal,
    ),
    if (fee != null && fee.isPositive)
      Movement(
        accountId: cash.id,
        amount: (fee.negated() as MoneyOk<Money>).value,
        role: MovementRole.fee,
      ),
  ];
  final revision = OperationRevision(
    operationId: target.operationId,
    revision: target.revision,
    parentRevision: target.parentRevision,
    commandId: target.commandId,
    type: EntryType.transfer,
    state: RecordState.confirmed,
    effectiveDate: payload.effectiveDate,
    movements: movements,
    source: EntrySource.manual,
    recordedAtUtc: context.recordedAtUtc,
    categoryId: payload.feeCategoryId,
    note: payload.note,
    reason: target.reason,
    observation: ObservationDetails(
      accountId: investment.id,
      target: observedTarget,
      kind: ObservationKind.valuation,
      coverage: payload.coverage,
    ),
    transfer: TransferDetails(
      source: TrackedEndpoint(investment.id),
      destination: TrackedEndpoint(cash.id),
      sourceAmount: gross,
      destinationAmount: cashGross,
      impliedRate: impliedRate,
      fee: fee != null && fee.isPositive ? fee : null,
      feeAccountId: fee != null && fee.isPositive ? cash.id : null,
      sale: SaleEvidence(
        kind: payload.saleKind,
        recordedPreSaleBalance: preSale,
        removedValue: removed,
        grossProceeds: gross,
        netProceeds: net,
        feeConfirmed: payload.feeConfirmed,
      ),
    ),
  );

  final links = coverageLinkErrors(
    payload.coverage,
    investment.id,
    target.operationId,
    context,
  );
  if (links.isNotEmpty) return rejectFields(links);
  final early = openingOrderIssues(
    movements: movements,
    date: payload.effectiveDate,
    context: context,
    self: target.operationId,
  );
  if (early.isNotEmpty) return rejectForReview(early);
  final coverageIssues = coverageIssuesFor(revision, context);
  if (coverageIssues.isNotEmpty) return rejectForReview(coverageIssues);
  final covered = LedgerReplay.of(context.withRevisions([revision]))
      .adjustmentFor(revision.operationId)
      ?.coveredBalance;
  if (covered == null) {
    return rejectForReview([
      ReviewIssue(ReviewIssueCode.unknownBalance, [investment.id.value]),
    ]);
  }
  if (covered != preSale) {
    return _field('recordedPreSaleBalance', FieldErrorCode.doesNotMatchLedger);
  }
  return PlannedRevisions([revision]);
}

/// The balance an observation or sale with [coverage] would cover on
/// [effectiveDate]: earlier history plus the same-day movements the coverage
/// places before it, exactly as the sale's `recordedPreSaleBalance` is
/// checked. [errors] lists invalid coverage links; [issues] lists coverage
/// still to resolve (subjects use [operationId], the pending command's
/// operation ID) or an unknown balance. Pure; nothing is written.
final class CoveredBalance {
  CoveredBalance(
    this.balance, {
    List<ReviewIssue> issues = const [],
    List<FieldError> errors = const [],
  }) : issues = List.unmodifiable(issues),
       errors = List.unmodifiable(errors);

  final AccountBalance balance;
  final List<ReviewIssue> issues;
  final List<FieldError> errors;
}

CoveredBalance coveredBalanceAt({
  required LedgerContext context,
  required AccountId accountId,
  required EffectiveDate effectiveDate,
  required ObservationCoverage coverage,
  required OperationId operationId,
}) {
  final account = context.accounts[accountId];
  if (account == null) {
    return CoveredBalance(
      const UnknownBalance(UnknownBalanceReason.noOpeningValue),
      errors: const [FieldError('accountId', FieldErrorCode.unknownAccount)],
    );
  }
  final links = coverageLinkErrors(coverage, accountId, operationId, context);
  if (links.isNotEmpty) {
    return CoveredBalance(
      const UnknownBalance(UnknownBalanceReason.unresolvedCoverage),
      errors: links,
    );
  }
  final probe = OperationRevision(
    operationId: operationId,
    revision: 1,
    commandId: CommandId(operationId.value),
    type: EntryType.valuation,
    state: RecordState.confirmed,
    effectiveDate: effectiveDate,
    movements: const [],
    source: EntrySource.manual,
    recordedAtUtc: context.recordedAtUtc,
    observation: ObservationDetails(
      accountId: accountId,
      target: Money.zero(account.currency),
      kind: ObservationKind.valuation,
      coverage: coverage,
    ),
  );
  final others = LedgerContext(
    accounts: context.accounts.values,
    revisions: context.revisions.where((r) => r.operationId != operationId),
    today: context.today,
    recordedAtUtc: context.recordedAtUtc,
    groups: context.groups,
    aggregationRevisions: context.aggregationRevisions,
  );
  final issues = coverageIssuesFor(probe, others);
  if (issues.isNotEmpty) {
    return CoveredBalance(
      const UnknownBalance(UnknownBalanceReason.unresolvedCoverage),
      issues: issues,
    );
  }
  final adjustment = LedgerReplay.of(others.withRevisions([probe]))
      .adjustmentFor(operationId);
  final covered = adjustment?.coveredBalance;
  if (adjustment == null || !adjustment.resolved || covered == null) {
    return CoveredBalance(
      const UnknownBalance(UnknownBalanceReason.noOpeningValue),
      issues: [
        ReviewIssue(ReviewIssueCode.unknownBalance, [accountId.value]),
      ],
    );
  }
  return CoveredBalance(KnownBalance(covered, adjustment.coveredContributors));
}
