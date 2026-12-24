/// Preview of a manual investment valuation.
///
/// The new total replaces the ledger value at its effective date. The
/// difference is a valuation adjustment, never cash income or expense, and
/// nothing is estimated between snapshots. Pure Dart: no Flutter, database or
/// network dependency.
library;

import '../../../core/money/money.dart';
import '../../../core/time/effective_date.dart';
import 'accounts.dart';
import 'ledger_models.dart';
import 'observations.dart';
import 'replay.dart';

/// What a record represents, keeping entries, imports and adjustments apart.
enum RecordOrigin {
  manualEntry,
  imported,
  valuationAdjustment,
  reconciliationAdjustment,
  ownershipAdjustment,
}

/// The origin of [revision]. Adjustments are identified by their entry type,
/// whatever supplied their content.
RecordOrigin recordOriginOf(OperationRevision revision) =>
    switch (revision.type) {
      EntryType.valuation => RecordOrigin.valuationAdjustment,
      EntryType.reconciliation => RecordOrigin.reconciliationAdjustment,
      EntryType.ownershipAdjustment => RecordOrigin.ownershipAdjustment,
      _ => switch (revision.source) {
        EntrySource.manual || EntrySource.template => RecordOrigin.manualEntry,
        EntrySource.pasted || EntrySource.slip => RecordOrigin.imported,
      },
    };

/// The effect a valuation would have, before the user confirms it.
final class InvestmentValuationPreview {
  InvestmentValuationPreview._({
    required this.accountId,
    required this.newTotal,
    required this.effectiveDate,
    required this.coverage,
    required this.resolved,
    required this.ledgerValue,
    required this.adjustment,
    required List<ReviewIssue> coverageIssues,
  }) : coverageIssues = List.unmodifiable(coverageIssues);

  final AccountId accountId;
  final Money newTotal;
  final EffectiveDate effectiveDate;
  final ObservationCoverage coverage;

  /// False while same-day order needs review; no amounts are claimed then.
  final bool resolved;

  /// Ledger value covered by this valuation, or null when unknown.
  final Money? ledgerValue;

  /// `newTotal - ledgerValue`, or null when it cannot be known.
  final Money? adjustment;
  final List<ReviewIssue> coverageIssues;

  /// The command payload that confirms exactly this valuation.
  ObservationPayload toPayload() => ObservationPayload(
    accountId: accountId,
    target: newTotal,
    kind: ObservationKind.valuation,
    effectiveDate: effectiveDate,
    coverage: coverage,
  );
}

/// Compares [newTotal] with the ledger value of an investment [account] after
/// its posted movements up to [effectiveDate]. [operationId] is the unused ID
/// of the valuation being prepared. Nothing is written.
Validated<InvestmentValuationPreview> previewInvestmentValuation({
  required Account account,
  required Iterable<OperationRevision> history,
  required OperationId operationId,
  required Money? newTotal,
  required EffectiveDate? effectiveDate,
  required CalendarDate today,
  ObservationCoverage? coverage,
}) {
  if (newTotal == null || effectiveDate == null) {
    return Invalid([
      if (newTotal == null) const FieldError('target', FieldErrorCode.required),
      if (effectiveDate == null)
        const FieldError('effectiveDate', FieldErrorCode.required),
    ]);
  }
  if (account.type != AccountType.investment) {
    return const Invalid([
      FieldError('accountId', FieldErrorCode.notAllowedForAccountType),
    ]);
  }
  if (newTotal.currency != account.currency) {
    return const Invalid([
      FieldError('target', FieldErrorCode.currencyMismatch),
    ]);
  }
  if (newTotal.isNegative) {
    return const Invalid([
      FieldError('target', FieldErrorCode.mustBeNonNegative),
    ]);
  }
  if (effectiveDate.isFutureOn(today)) {
    return const Invalid([
      FieldError('effectiveDate', FieldErrorCode.invalidDate),
    ]);
  }
  if (history.any((r) => r.operationId == operationId)) {
    return const Invalid([
      FieldError('operationId', FieldErrorCode.invalidLink),
    ]);
  }
  final choice = coverage ?? ObservationCoverage();
  final proposed = OperationRevision(
    operationId: operationId,
    revision: 1,
    commandId: CommandId(operationId.value),
    type: EntryType.valuation,
    state: RecordState.confirmed,
    effectiveDate: effectiveDate,
    movements: const [],
    source: EntrySource.manual,
    // Audit metadata of an unsaved preview; never used as chronology.
    recordedAtUtc: DateTime.utc(1970),
    observation: ObservationDetails(
      accountId: account.id,
      target: newTotal,
      kind: ObservationKind.valuation,
      coverage: choice,
    ),
  );
  final revisions = [...history, proposed];
  final derived = LedgerReplay.run(
    accounts: [account],
    revisions: revisions,
  ).adjustmentFor(operationId);
  return Valid(
    InvestmentValuationPreview._(
      accountId: account.id,
      newTotal: newTotal,
      effectiveDate: effectiveDate,
      coverage: choice,
      resolved: derived?.resolved ?? false,
      ledgerValue: derived?.coveredBalance,
      adjustment: derived?.delta,
      coverageIssues: analyzeCoverage(currentRevisions(revisions))
          .issuesFor(operationId),
    ),
  );
}
