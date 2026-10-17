/// Localized text for the stable, non-financial codes the lower layers
/// return. Every switch is exhaustive, so a new code fails to compile until
/// it has Thai and English text. Codes carry no amounts or record content.
library;

import '../../../app/storage_lifecycle.dart';
import '../../../l10n/app_localizations.dart';
import '../../../platform/dataset_bootstrap.dart';
import '../../../platform/dataset_deletion.dart';
import '../data/migrations.dart';
import '../domain/ledger_command.dart';
import '../domain/ledger_models.dart';

/// Why the dataset is unavailable: the schema outcome when the encrypted
/// open succeeded but the ledger checks failed, otherwise the bootstrap
/// reason.
String unavailableReasonText(AppLocalizations l10n, StorageStatus status) {
  final schema = status.schema;
  if (schema != null) return schemaOutcomeText(l10n, schema);
  final reason = status.reason;
  return reason == null ? l10n.reasonUnknown : datasetReasonText(l10n, reason);
}

String datasetReasonText(
  AppLocalizations l10n,
  DatasetUnavailableReason reason,
) => switch (reason) {
  DatasetUnavailableReason.markerInvalid => l10n.reasonMarkerInvalid,
  DatasetUnavailableReason.orphanDatabase => l10n.reasonOrphanDatabase,
  DatasetUnavailableReason.orphanKey => l10n.reasonOrphanKey,
  DatasetUnavailableReason.interruptedInitialization =>
    l10n.reasonInterruptedInitialization,
  DatasetUnavailableReason.databaseMissing => l10n.reasonDatabaseMissing,
  DatasetUnavailableReason.deletionPending => l10n.reasonDeletionPending,
  DatasetUnavailableReason.keyAbsent => l10n.reasonKeyAbsent,
  DatasetUnavailableReason.keyLocked => l10n.reasonKeyLocked,
  DatasetUnavailableReason.keyCorrupt => l10n.reasonKeyCorrupt,
  DatasetUnavailableReason.keyStoreFailure => l10n.reasonKeyStoreFailure,
  DatasetUnavailableReason.cipherUnavailable => l10n.reasonCipherUnavailable,
  DatasetUnavailableReason.decryptionFailed => l10n.reasonDecryptionFailed,
  DatasetUnavailableReason.databaseCorrupt => l10n.reasonDatabaseCorrupt,
  DatasetUnavailableReason.ioFailure => l10n.reasonIoFailure,
  DatasetUnavailableReason.alreadyOpen => l10n.reasonAlreadyOpen,
};

String schemaOutcomeText(AppLocalizations l10n, LedgerOpenOutcome outcome) =>
    switch (outcome) {
      LedgerOpenOutcome.ready => l10n.schemaReady,
      LedgerOpenOutcome.schemaTooNew => l10n.schemaTooNew,
      LedgerOpenOutcome.migrationFailed => l10n.schemaMigrationFailed,
      LedgerOpenOutcome.unknownSchema => l10n.schemaUnknown,
      LedgerOpenOutcome.identityMismatch => l10n.schemaIdentityMismatch,
      LedgerOpenOutcome.integrityFailure => l10n.schemaIntegrityFailure,
      LedgerOpenOutcome.ioFailure => l10n.schemaIoFailure,
    };

String deletionOutcomeText(AppLocalizations l10n, DeletionOutcome outcome) =>
    switch (outcome) {
      DeletionOutcome.complete => l10n.deletionOutcomeComplete,
      DeletionOutcome.deletionPending => l10n.deletionOutcomePending,
      DeletionOutcome.recoveryConflict => l10n.deletionOutcomeConflict,
      DeletionOutcome.storageUnavailable =>
        l10n.deletionOutcomeStorageUnavailable,
    };

String conflictReasonText(AppLocalizations l10n, ConflictReason reason) =>
    switch (reason) {
      ConflictReason.staleRevision => l10n.conflictStaleRevision,
      ConflictReason.commandIdReused => l10n.conflictCommandIdReused,
    };

String reviewIssueText(
  AppLocalizations l10n,
  ReviewIssueCode code,
) => switch (code) {
  ReviewIssueCode.ambiguousDate => l10n.issueAmbiguousDate,
  ReviewIssueCode.futureDate => l10n.issueFutureDate,
  ReviewIssueCode.unknownBalance => l10n.issueUnknownBalance,
  ReviewIssueCode.missingSelection => l10n.issueMissingSelection,
  ReviewIssueCode.undecidedSelection => l10n.issueUndecidedSelection,
  ReviewIssueCode.staleSelection => l10n.issueStaleSelection,
  ReviewIssueCode.conflictingSelection => l10n.issueConflictingSelection,
  ReviewIssueCode.missingFx => l10n.issueMissingFx,
  ReviewIssueCode.conflictingFx => l10n.issueConflictingFx,
  ReviewIssueCode.conflictingMembership => l10n.issueConflictingMembership,
  ReviewIssueCode.representationNotChosen => l10n.issueRepresentationNotChosen,
  ReviewIssueCode.representationSwitchUnreconciled =>
    l10n.issueRepresentationSwitchUnreconciled,
  ReviewIssueCode.representationCurrencyMismatch =>
    l10n.issueRepresentationCurrencyMismatch,
  ReviewIssueCode.conflictingRepresentation =>
    l10n.issueConflictingRepresentation,
  ReviewIssueCode.inactiveRepresentation => l10n.issueInactiveRepresentation,
  ReviewIssueCode.cashFlowClassificationPending =>
    l10n.issueCashFlowClassificationPending,
  ReviewIssueCode.amountOverflow => l10n.issueAmountOverflow,
  ReviewIssueCode.incompleteTransfer => l10n.issueIncompleteTransfer,
  ReviewIssueCode.transferResolutionPending =>
    l10n.issueTransferResolutionPending,
  ReviewIssueCode.rebaseConfirmationRequired =>
    l10n.issueRebaseConfirmationRequired,
  ReviewIssueCode.negativeBalance => l10n.issueNegativeBalance,
  ReviewIssueCode.chronologyUncertain => l10n.issueChronologyUncertain,
  ReviewIssueCode.unresolvedCoverage => l10n.issueUnresolvedCoverage,
  ReviewIssueCode.coverageCycle => l10n.issueCoverageCycle,
  ReviewIssueCode.coverageContradiction => l10n.issueCoverageContradiction,
  ReviewIssueCode.feeConfirmationRequired => l10n.issueFeeConfirmationRequired,
  ReviewIssueCode.missingRemovedValue => l10n.issueMissingRemovedValue,
  ReviewIssueCode.dependentRecords => l10n.issueDependentRecords,
  ReviewIssueCode.beforeOpening => l10n.issueBeforeOpening,
  ReviewIssueCode.conflictingOpening => l10n.issueConflictingOpening,
  ReviewIssueCode.ownershipBasisChanged => l10n.issueOwnershipBasisChanged,
};

String fieldErrorText(AppLocalizations l10n, FieldErrorCode code) =>
    switch (code) {
      FieldErrorCode.required => l10n.fieldRequired,
      FieldErrorCode.invalidFormat => l10n.fieldInvalidFormat,
      FieldErrorCode.invalidDate => l10n.fieldInvalidDate,
      FieldErrorCode.invalidStableId => l10n.fieldInvalidStableId,
      FieldErrorCode.excessPrecision => l10n.fieldExcessPrecision,
      FieldErrorCode.overflow => l10n.fieldOverflow,
      FieldErrorCode.currencyMismatch => l10n.fieldCurrencyMismatch,
      FieldErrorCode.unsupportedCurrency => l10n.fieldUnsupportedCurrency,
      FieldErrorCode.unsupportedAccountType => l10n.fieldUnsupportedAccountType,
      FieldErrorCode.notAllowedForAccountType =>
        l10n.fieldNotAllowedForAccountType,
      FieldErrorCode.currencyImmutable => l10n.fieldCurrencyImmutable,
      FieldErrorCode.mustBePositive => l10n.fieldMustBePositive,
      FieldErrorCode.mustBeNonNegative => l10n.fieldMustBeNonNegative,
      FieldErrorCode.exceedsOwnedBalance => l10n.fieldExceedsOwnedBalance,
      FieldErrorCode.notAllowedForMode => l10n.fieldNotAllowedForMode,
      FieldErrorCode.invalidShare => l10n.fieldInvalidShare,
      FieldErrorCode.unknownBalance => l10n.fieldUnknownBalance,
      FieldErrorCode.noChange => l10n.fieldNoChange,
      FieldErrorCode.invalidGroup => l10n.fieldInvalidGroup,
      FieldErrorCode.invalidAdjustment => l10n.fieldInvalidAdjustment,
      FieldErrorCode.unknownAccount => l10n.fieldUnknownAccount,
      FieldErrorCode.invalidLink => l10n.fieldInvalidLink,
      FieldErrorCode.exceedsRemaining => l10n.fieldExceedsRemaining,
      FieldErrorCode.beforeOriginal => l10n.fieldBeforeOriginal,
      FieldErrorCode.invalidRecurrence => l10n.fieldInvalidRecurrence,
      FieldErrorCode.sameAccount => l10n.fieldSameAccount,
      FieldErrorCode.principalMismatch => l10n.fieldPrincipalMismatch,
      FieldErrorCode.invalidEndpoint => l10n.fieldInvalidEndpoint,
      FieldErrorCode.doesNotMatchLedger => l10n.fieldDoesNotMatchLedger,
      FieldErrorCode.alreadyVoided => l10n.fieldAlreadyVoided,
      FieldErrorCode.openingExists => l10n.fieldOpeningExists,
    };
