// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'JaiZakat';

  @override
  String get appSubtitle => 'Personal money ledger';

  @override
  String get prototypeNotice =>
      'Prototype for synthetic test data only. Do not enter real financial information.';

  @override
  String get noCalculationNotice =>
      'Ledger screens only record what you enter. Zakat planning is provisional and does not decide what is zakatable.';

  @override
  String get localStorageNotice =>
      'Your records stay on this device, encrypted, and work offline. No registration or account is needed.';

  @override
  String get languageMenuTooltip => 'Language';

  @override
  String get languageSystem => 'Device language';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageThai => 'ไทย';

  @override
  String get aboutTooltip => 'About this prototype';

  @override
  String get aboutTitle => 'About this prototype';

  @override
  String get aboutStorageHeading => 'Local storage';

  @override
  String get aboutScopeHeading => 'What this prototype does';

  @override
  String get statusOpening => 'Opening your local data…';

  @override
  String get statusCreating => 'Creating your encrypted local ledger…';

  @override
  String get statusResuming => 'Resuming setup…';

  @override
  String get statusRecovering => 'Working on your local data…';

  @override
  String get closedTitle => 'Your data is closed';

  @override
  String get closedBody =>
      'Your data was closed to protect it. Reopen it when you are ready.';

  @override
  String get reopenAction => 'Reopen';

  @override
  String get welcomeTitle => 'Welcome';

  @override
  String get welcomeBody =>
      'Start a new encrypted ledger on this device. Nothing is stored until you choose to start.';

  @override
  String get createDatasetAction => 'Start a new local ledger';

  @override
  String get unavailableTitle => 'Your data can\'t be opened right now';

  @override
  String get unavailablePreserved =>
      'Your existing data has not been deleted or replaced.';

  @override
  String get unavailableAssistance =>
      'The app can\'t confirm which data this is, so it won\'t delete anything here. Your files are kept.';

  @override
  String get retryAction => 'Try again';

  @override
  String get resumeSetupAction => 'Resume setup';

  @override
  String get resetAction => 'Delete local data and start over';

  @override
  String get resetConfirmTitle => 'Delete local data?';

  @override
  String get resetConfirmBody =>
      'This permanently removes the encrypted ledger and its key from this device. It can\'t be undone. A new ledger is created only if you choose to start one afterwards.';

  @override
  String orphanKeysConfirmBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'This removes $count leftover encryption keys from this device. No ledger data is opened.',
      one: 'This removes 1 leftover encryption key from this device. No ledger data is opened.',
    );
    return '$_temp0';
  }

  @override
  String get removeKeysAction => 'Remove leftover keys';

  @override
  String get deletionPendingTitle => 'Deletion not finished';

  @override
  String get deletionPendingBody =>
      'A deletion of local data that you confirmed was interrupted. It must finish before the app can be used.';

  @override
  String get finishDeletionAction => 'Finish deleting';

  @override
  String get finishDeletionConfirmBody =>
      'Finish removing the local data you chose to delete? It can\'t be undone.';

  @override
  String get cancelAction => 'Cancel';

  @override
  String get confirmDeleteAction => 'Delete';

  @override
  String get actionFailed => 'That action couldn\'t be completed. Try again.';

  @override
  String get privacyCoverLabel =>
      'Content hidden while the app is in the background';

  @override
  String get foregroundFailedTitle => 'Couldn\'t reopen safely';

  @override
  String get foregroundFailedBody =>
      'Your content stays hidden until your data can be checked again.';

  @override
  String get showRecoveryAction => 'Show recovery options';

  @override
  String get startupFailedBody =>
      'Local storage couldn\'t be reached. Close and reopen the app. Nothing was created or deleted.';

  @override
  String get deletionOutcomeComplete => 'Local data was deleted.';

  @override
  String get deletionOutcomePending =>
      'Deletion isn\'t finished yet. Try again.';

  @override
  String get deletionOutcomeConflict =>
      'Nothing was deleted because the data didn\'t match what you confirmed.';

  @override
  String get deletionOutcomeStorageUnavailable =>
      'Storage couldn\'t be read. Nothing was deleted.';

  @override
  String get reasonMarkerInvalid =>
      'The record that identifies your local data is unreadable or unrecognized.';

  @override
  String get reasonOrphanDatabase =>
      'Ledger files were found without the record that identifies them.';

  @override
  String get reasonOrphanKey =>
      'Leftover encryption keys were found without any ledger data.';

  @override
  String get reasonInterruptedInitialization =>
      'Setting up your ledger was interrupted before it finished.';

  @override
  String get reasonDatabaseMissing => 'The ledger file is missing.';

  @override
  String get reasonDeletionPending => 'A confirmed deletion was interrupted.';

  @override
  String get reasonKeyAbsent =>
      'The encryption key for your ledger is missing.';

  @override
  String get reasonKeyLocked =>
      'Secure storage is locked. Unlock your device, then try again.';

  @override
  String get reasonKeyCorrupt =>
      'The encryption key for your ledger is damaged.';

  @override
  String get reasonKeyStoreFailure => 'Secure storage couldn\'t be read.';

  @override
  String get reasonCipherUnavailable =>
      'Encryption isn\'t available in this app build or on this device.';

  @override
  String get reasonDecryptionFailed =>
      'The ledger couldn\'t be decrypted with the stored key.';

  @override
  String get reasonDatabaseCorrupt => 'The ledger file is damaged.';

  @override
  String get reasonIoFailure => 'Device storage couldn\'t be read.';

  @override
  String get reasonAlreadyOpen => 'The ledger is already open in the app.';

  @override
  String get reasonUnknown => 'The ledger couldn\'t be opened.';

  @override
  String get schemaReady => 'The ledger is ready.';

  @override
  String get schemaTooNew =>
      'This ledger was saved by a newer version of the app. Update the app, then try again.';

  @override
  String get schemaMigrationFailed =>
      'Updating the ledger format failed. The previous format was kept.';

  @override
  String get schemaUnknown => 'The ledger file isn\'t in a recognized format.';

  @override
  String get schemaIdentityMismatch =>
      'The ledger file belongs to a different local dataset.';

  @override
  String get schemaIntegrityFailure => 'The ledger failed its integrity check.';

  @override
  String get schemaIoFailure => 'The ledger file couldn\'t be read or written.';

  @override
  String get conflictStaleRevision =>
      'Something changed since you opened this. Review the latest records and try again.';

  @override
  String get conflictCommandIdReused =>
      'This request was already used for a different change. Start the change again.';

  @override
  String get issueAmbiguousDate =>
      'The date could be read more than one way. Choose the intended date.';

  @override
  String get issueFutureDate =>
      'This date is in the future, so it stays a draft.';

  @override
  String get issueUnknownBalance => 'The balance is unknown.';

  @override
  String get issueMissingSelection => 'No inclusion choice has been made.';

  @override
  String get issueUndecidedSelection => 'Inclusion is still undecided.';

  @override
  String get issueStaleSelection =>
      'The chosen amount is out of date because the balance changed. Confirm it again.';

  @override
  String get issueConflictingSelection =>
      'More than one inclusion choice applies.';

  @override
  String get issueMissingFx => 'An exchange rate for this date is missing.';

  @override
  String get issueConflictingFx => 'Exchange rates for this date conflict.';

  @override
  String get issueConflictingMembership =>
      'An account belongs to more than one portfolio group.';

  @override
  String get issueRepresentationNotChosen =>
      'Choose whether to count the portfolio total or its holdings.';

  @override
  String get issueRepresentationSwitchUnreconciled =>
      'Switching how the portfolio is counted needs a reconciliation first.';

  @override
  String get issueRepresentationCurrencyMismatch =>
      'The portfolio and its holdings use different currencies.';

  @override
  String get issueConflictingRepresentation =>
      'More than one way of counting the portfolio is active.';

  @override
  String get issueInactiveRepresentation =>
      'This view of the portfolio isn\'t the active one.';

  @override
  String get issueCashFlowClassificationPending =>
      'Choose whether this money is income, spending or neither.';

  @override
  String get issueAmountOverflow => 'The amount is too large to record.';

  @override
  String get issueIncompleteTransfer =>
      'A transfer involves an account that isn\'t tracked, so totals are incomplete.';

  @override
  String get issueTransferResolutionPending =>
      'Linking the transfer needs an opening value or a balance check first.';

  @override
  String get issueRebaseConfirmationRequired =>
      'The linked account\'s opening value may already include this transfer. Confirm it.';

  @override
  String get issueNegativeBalance =>
      'This change would leave a negative balance.';

  @override
  String get issueChronologyUncertain =>
      'This depends on the order of same-day records. Review the order.';

  @override
  String get issueUnresolvedCoverage =>
      'Some same-day records aren\'t marked as included in this balance check or not.';

  @override
  String get issueCoverageCycle =>
      'The before and after choices for these records contradict each other.';

  @override
  String get issueCoverageContradiction =>
      'The before and after choices contradict the recorded dates or times.';

  @override
  String get issueFeeConfirmationRequired =>
      'Confirm the fee to work out the amount before fees.';

  @override
  String get issueMissingRemovedValue =>
      'Enter the recorded value of the part that was sold.';

  @override
  String get issueDependentRecords =>
      'Linked refunds or reversals would no longer fit the original record.';

  @override
  String get issueBeforeOpening =>
      'This record is dated before the account\'s opening value.';

  @override
  String get issueConflictingOpening =>
      'The account has more than one opening value.';

  @override
  String get fieldRequired => 'This field is required.';

  @override
  String get fieldInvalidFormat => 'The format isn\'t valid.';

  @override
  String get fieldInvalidDate => 'This isn\'t a valid date.';

  @override
  String get fieldInvalidStableId => 'The record reference isn\'t valid.';

  @override
  String get fieldExcessPrecision =>
      'Too many decimal places for this currency.';

  @override
  String get fieldOverflow => 'The amount is too large.';

  @override
  String get fieldCurrencyMismatch => 'The currency doesn\'t match.';

  @override
  String get fieldUnsupportedCurrency => 'This currency isn\'t supported.';

  @override
  String get fieldUnsupportedAccountType =>
      'This account type isn\'t supported.';

  @override
  String get fieldNotAllowedForAccountType =>
      'This isn\'t allowed for this account type.';

  @override
  String get fieldCurrencyImmutable =>
      'An account\'s currency can\'t be changed after posting.';

  @override
  String get fieldMustBePositive => 'Enter an amount greater than zero.';

  @override
  String get fieldMustBeNonNegative => 'The amount can\'t be negative.';

  @override
  String get fieldExceedsOwnedBalance =>
      'The amount is more than the part you own.';

  @override
  String get fieldNotAllowedForMode =>
      'This isn\'t allowed for the chosen inclusion option.';

  @override
  String get fieldInvalidShare => 'The ownership share isn\'t valid.';

  @override
  String get fieldUnknownBalance => 'The balance is unknown.';

  @override
  String get fieldNoChange => 'Nothing was changed.';

  @override
  String get fieldInvalidGroup => 'The portfolio group isn\'t valid.';

  @override
  String get fieldInvalidAdjustment => 'The adjustment isn\'t valid.';

  @override
  String get fieldUnknownAccount => 'The account wasn\'t found.';

  @override
  String get fieldInvalidLink => 'The linked record isn\'t valid.';

  @override
  String get fieldExceedsRemaining => 'The amount is more than what remains.';

  @override
  String get fieldBeforeOriginal => 'The date is before the original record.';

  @override
  String get fieldInvalidRecurrence => 'The repeat setting isn\'t valid.';

  @override
  String get fieldSameAccount => 'Choose two different accounts.';

  @override
  String get fieldPrincipalMismatch =>
      'The amounts don\'t add up to the principal.';

  @override
  String get fieldInvalidEndpoint =>
      'The account for this side of the transfer isn\'t valid.';

  @override
  String get fieldDoesNotMatchLedger => 'This doesn\'t match the ledger.';

  @override
  String get fieldAlreadyVoided => 'This record was already voided.';

  @override
  String get fieldOpeningExists =>
      'The account already has an opening value. Use an ownership adjustment or a balance check instead.';

  @override
  String get accountTypeCash => 'Cash';

  @override
  String get accountTypeBank => 'Bank account';

  @override
  String get accountTypeEWallet => 'E-wallet (spendable money)';

  @override
  String get accountTypeInvestment => 'Investment';

  @override
  String get selectionModeFull => 'Full balance';

  @override
  String get selectionModeSpecified => 'A specified amount';

  @override
  String get selectionModeExcluded => 'Exclude';

  @override
  String get selectionModeUndecided => 'Not decided yet';

  @override
  String selectionStatusFull(String amount) {
    return 'Full balance: $amount';
  }

  @override
  String selectionStatusSpecified(String amount) {
    return 'Specified amount: $amount';
  }

  @override
  String get selectionStatusExcluded => 'Excluded by your choice';

  @override
  String get selectionStatusUndecided => 'Not decided yet';

  @override
  String selectionStatusStale(String amount) {
    return 'Out of date: the balance changed since you chose $amount. Confirm it again.';
  }

  @override
  String get selectionStatusUnknownBalance =>
      'Chosen, but the balance is unknown';

  @override
  String get selectionStatusNone => 'No choice made yet';

  @override
  String get selectionStatusConflicting =>
      'Conflicting choices on the same date. Review them.';

  @override
  String get balanceUnknownNoOpening => 'Unknown: no opening value yet';

  @override
  String get balanceUnknownOverflow => 'Unknown: the amount is too large';

  @override
  String get balanceUnknownCurrency => 'Unknown: currencies don\'t match';

  @override
  String get balanceUnknownCoverage =>
      'Unknown: the order of same-day records needs review';

  @override
  String get balanceUnknownConflictingOpening =>
      'Unknown: more than one opening value';

  @override
  String ownedBalanceText(String balance) {
    return 'Owned: $balance';
  }

  @override
  String ownedBalanceOn(String date, String balance) {
    return 'Owned balance on $date: $balance';
  }

  @override
  String issueForSubject(String subject, String issue) {
    return '$subject: $issue';
  }

  @override
  String get loading => 'Loading…';

  @override
  String get storageReadFailed =>
      'Your data can\'t be read right now. Nothing is shown as zero.';

  @override
  String get commandStorageUnavailable =>
      'Couldn\'t save because your data isn\'t available right now. Nothing was changed.';

  @override
  String get changeDateAction => 'change date';

  @override
  String get setupTitle => 'Your accounts';

  @override
  String get setupAccountsHeading => 'Accounts';

  @override
  String get setupEmpty => 'No accounts yet.';

  @override
  String get setupNoVerification =>
      'The app never connects to or checks your bank, fund or broker. Account names, kinds and tickers are your own descriptions.';

  @override
  String get addAccountAction => 'Add account';

  @override
  String investmentDescription(String details) {
    return '$details (your description, not verified)';
  }

  @override
  String get accountScreenTitle => 'New account';

  @override
  String get accountNameLabel => 'Account name';

  @override
  String get accountTypeLabel => 'Account type';

  @override
  String get currencyLabel => 'Currency';

  @override
  String get investmentSubtypeLabel =>
      'Kind (optional, for example a retirement fund)';

  @override
  String get tickerLabel => 'Ticker or code (optional)';

  @override
  String get investmentDetailsNote =>
      'Description only. The app does not verify holdings, prices or tickers.';

  @override
  String get openingHeading => 'Amount you own';

  @override
  String get openingAmountLabel => 'Owned amount';

  @override
  String get openingDateLabel => 'Value as of';

  @override
  String get sharedAccountLabel => 'Shared account: work out my share';

  @override
  String get wholeValueLabel => 'Whole account value';

  @override
  String get ownershipShareLabel => 'Your share';

  @override
  String derivedOwnedText(String amount) {
    return 'Your owned amount: $amount';
  }

  @override
  String get derivedRoundedText =>
      'Rounded once to the currency\'s smallest unit.';

  @override
  String confirmOwnedLabel(String amount) {
    return 'I confirm my owned amount is $amount';
  }

  @override
  String get confirmOwnedRequired => 'Confirm your owned amount first.';

  @override
  String get selectionHeading => 'Include in your selected amounts?';

  @override
  String get selectionExplanation =>
      'This is your own choice. It is not a ruling on what is zakatable.';

  @override
  String get selectionRequired => 'Choose one option.';

  @override
  String get specifiedAmountLabel => 'Specified amount';

  @override
  String specifiedBoundsHint(String amount) {
    return 'From 0 up to $amount';
  }

  @override
  String get rationaleLabel => 'Note (optional)';

  @override
  String get saveAccountAction => 'Save account';

  @override
  String get accountPartiallySaved =>
      'The account was saved, but not all of its details. Fix the marked fields and save again.';

  @override
  String selectionEditorTitle(String account) {
    return 'Choice for $account';
  }

  @override
  String currentSelectionLabel(String status) {
    return 'Current choice: $status';
  }

  @override
  String get selectionDateLabel => 'Choice applies from';

  @override
  String get saveSelectionAction => 'Save choice';

  @override
  String get overviewTitle => 'Overview';

  @override
  String overviewAsOf(String date) {
    return 'As of $date';
  }

  @override
  String get overviewUpdating =>
      'Updating after your latest change. The figures shown are from before it.';

  @override
  String get overviewFiguresNotConfirmed =>
      'Could not refresh. These are the last figures read and may be out of date; they are not confirmed complete.';

  @override
  String get entrySavedAnnouncement => 'Entry saved.';

  @override
  String get formCheckFields =>
      'Not saved. Check the fields marked with an error.';

  @override
  String get wealthHeading => 'Recorded wealth';

  @override
  String get wealthComplete => 'All counted balances are known.';

  @override
  String get wealthIncomplete =>
      'Incomplete: only known amounts are shown. Unknown amounts are not counted as zero.';

  @override
  String get wealthNoAccounts => 'No accounts yet.';

  @override
  String get noAmountKnown => 'No amount known yet';

  @override
  String reportingTotal(String currency, String amount, String date) {
    return 'Total in $currency: $amount, using your exchange rates dated $date';
  }

  @override
  String reportingIncomplete(String currency, String date, String codes) {
    return 'Can\'t total in $currency: no exchange rate dated $date for $codes. Each currency is shown separately.';
  }

  @override
  String get reportingOverflow => 'The converted total is too large to show.';

  @override
  String get selectedHeading => 'Selected amounts';

  @override
  String get selectedLabel => 'Based on the assets and amounts you selected.';

  @override
  String get selectedSubtotalLabel => 'Selected subtotal';

  @override
  String get selectedKnownSubtotalLabel =>
      'Known selected subtotal (incomplete)';

  @override
  String get selectedComplete => 'Every counted account has a current choice.';

  @override
  String get selectedIncomplete =>
      'Incomplete: these need your choice or review.';

  @override
  String excludedByChoice(String names) {
    return 'Excluded by your choice (not an exemption ruling): $names';
  }

  @override
  String get accountsHeading => 'Accounts';

  @override
  String get countedText => 'Counted';

  @override
  String get alternativeText =>
      'Alternative view of a portfolio: not counted, so nothing is counted twice';

  @override
  String get notCountedText =>
      'Not counted until the portfolio counting choice is made';

  @override
  String get manageAccountsAction => 'Manage accounts';

  @override
  String get portfolioGroupsAction => 'Portfolio groups';

  @override
  String get groupsTitle => 'Portfolio groups';

  @override
  String get groupsIntro =>
      'If one account is a portfolio total and others are its individual holdings, group them so the same money is counted once. You choose which view counts.';

  @override
  String get groupsEmpty => 'No portfolio groups.';

  @override
  String groupName(String name) {
    return 'Portfolio: $name';
  }

  @override
  String groupMembers(String total, String holdings) {
    return 'Total: $total. Holdings: $holdings.';
  }

  @override
  String get representationTotal => 'Count the portfolio total';

  @override
  String get representationHoldings => 'Count the individual holdings';

  @override
  String get representationNone =>
      'No counting choice yet, so totals are incomplete.';

  @override
  String representationActive(String choice, String date) {
    return 'Now: $choice, since $date';
  }

  @override
  String get switchDateLabel => 'Choice applies from';

  @override
  String get chooseRepresentationAction => 'Save counting choice';

  @override
  String switchMismatch(
    String date,
    String total,
    String holdings,
    String difference,
  ) {
    return 'At the close of $date the views differ: portfolio total $total, holdings $holdings, difference $difference. Explain the difference to switch.';
  }

  @override
  String get adjustmentAccountLabel =>
      'Which account the difference belongs to';

  @override
  String get adjustmentAmountLabel =>
      'Adjustment (use a minus sign for a decrease)';

  @override
  String get adjustmentReasonLabel => 'Reason';

  @override
  String get newGroupHeading => 'New portfolio group';

  @override
  String get groupTotalLabel => 'Portfolio total account';

  @override
  String get groupHoldingsLabel => 'Holding accounts';

  @override
  String get createGroupAction => 'Create group';

  @override
  String get entryTitle => 'New entry';

  @override
  String get entryDraftNote =>
      'Your entry is kept as an encrypted draft on this device until you save it. A draft never changes a balance.';

  @override
  String get entryTypeLabel => 'Type';

  @override
  String get entryTypeIncome => 'Income';

  @override
  String get entryTypeExpense => 'Expense';

  @override
  String get entryTypeRefund => 'Refund';

  @override
  String get entryTypeReversal => 'Reversal';

  @override
  String get entryTypeTransfer => 'Transfer';

  @override
  String get entryTypeOpening => 'Opening value';

  @override
  String get entryTypeValuation => 'Valuation';

  @override
  String get entryTypeReconciliation => 'Balance check';

  @override
  String get entryTypeOwnershipAdjustment => 'Ownership adjustment';

  @override
  String get entryAmountLabel => 'Amount';

  @override
  String get entryAccountLabel => 'Account';

  @override
  String get entryNoAccounts => 'Add an account first.';

  @override
  String get entryDateLabel => 'Date';

  @override
  String get entryCategoryLabel => 'Category';

  @override
  String get entryNoCategory => 'No category';

  @override
  String get postEntryAction => 'Save entry';

  @override
  String get keepDraftAction => 'Keep as draft';

  @override
  String get discardDraftAction => 'Discard draft';

  @override
  String get draftUnreadable =>
      'This draft can\'t be read by this version of the app. You can discard it; nothing else is affected.';

  @override
  String get refundOffsetsLabel => 'What does this refund offset?';

  @override
  String get refundOffsetsExpense => 'An expense';

  @override
  String get refundOffsetsUnknown =>
      'Not sure yet (it stays a draft and is never counted as income)';

  @override
  String get refundFromHistoryHint =>
      'To refund a specific expense, open it in History.';

  @override
  String get dateTextLabel => 'Or type or paste a date (optional)';

  @override
  String get dateTextHelper => 'For example 2026-04-03 or 03/04/2026';

  @override
  String get dateUnrecognized =>
      'Use year-month-day or day/month/year with a 4-digit year.';

  @override
  String dateReadsAs(String date, String order, String calendar) {
    return 'Reads as $date ($order, $calendar)';
  }

  @override
  String get dateCandidatesHeading => 'Which date do you mean?';

  @override
  String get dateNeedsChoice => 'Choose the date you mean before saving.';

  @override
  String dateCandidateReading(String order, String calendar) {
    return 'Read as $order, $calendar';
  }

  @override
  String get dateSuggestedNotConfirmed =>
      'Suggested by your language setting; not chosen until you pick it';

  @override
  String get dateOrderDayMonthYear => 'day/month/year';

  @override
  String get dateOrderMonthDayYear => 'month/day/year';

  @override
  String get dateOrderYearMonthDay => 'year-month-day';

  @override
  String get dateCalendarGregorian => 'Common Era (CE) year';

  @override
  String get dateCalendarBuddhistEra => 'Buddhist Era (BE) year';

  @override
  String get templatesTitle => 'Drafts and templates';

  @override
  String get templatesIntro =>
      'Drafts and templates never change a balance. A template only fills in a draft that you check and save yourself.';

  @override
  String get draftsHeading => 'Drafts';

  @override
  String get draftsEmpty => 'No drafts.';

  @override
  String get draftNoAccount => 'no account yet';

  @override
  String get draftNoAmount => 'no amount yet';

  @override
  String draftDateToConfirm(String text) {
    return 'date to confirm: $text';
  }

  @override
  String get draftOther => 'A saved change waiting for review';

  @override
  String get resumeDraftAction => 'Continue';

  @override
  String get dueHeading => 'Arrived from your templates';

  @override
  String get dueEmpty => 'Nothing has arrived from your templates.';

  @override
  String dueOccurrence(String template, String date) {
    return '$template for $date';
  }

  @override
  String get createDraftAction => 'Create draft';

  @override
  String get dismissAction => 'Dismiss';

  @override
  String get templatesHeading => 'Templates';

  @override
  String get templatesEmpty => 'No templates.';

  @override
  String get newTemplateAction => 'New template';

  @override
  String get editTemplateAction => 'Edit template';

  @override
  String get archiveTemplateAction => 'Archive template';

  @override
  String monthlyOn(int day, String date) {
    return 'Monthly on day $day from $date';
  }

  @override
  String get templateNeverPosts => 'A template never saves an entry by itself.';

  @override
  String get templateNameLabel => 'Template name';

  @override
  String get templateAmountLabel => 'Default amount (optional)';

  @override
  String get templateMonthlyLabel => 'Repeats monthly';

  @override
  String get templateDayLabel => 'Day of the month';

  @override
  String get templateStartsLabel => 'Starts on';

  @override
  String get saveTemplateAction => 'Save template';

  @override
  String get categoriesHeading => 'Categories';

  @override
  String get categoriesEmpty => 'No categories.';

  @override
  String get categoryNameLabel => 'New category name';

  @override
  String get addCategoryAction => 'Add category';

  @override
  String get historyTitle => 'History';

  @override
  String get historyFiltersHeading => 'Filters';

  @override
  String get historyFromLabel => 'From';

  @override
  String get historyToLabel => 'To';

  @override
  String get historyAccountsLabel => 'Accounts';

  @override
  String get historyTypesLabel => 'Types';

  @override
  String get historyCategoriesLabel => 'Categories';

  @override
  String get historyClearFilters => 'Clear account, type and category filters';

  @override
  String get historyEntriesHeading => 'Entries';

  @override
  String get historyEmpty => 'No entries match.';

  @override
  String get historyLoadMore => 'Show more';

  @override
  String get historyReloaded =>
      'The ledger changed, so the list was reloaded from the start.';

  @override
  String historyMovement(String account, String amount) {
    return '$account: $amount';
  }

  @override
  String get historyLinked => 'Linked to an earlier entry';

  @override
  String historyCategory(String name) {
    return 'Category: $name';
  }

  @override
  String get refundOrReverseAction => 'Refund or reverse';

  @override
  String get reverseAction => 'Reverse';

  @override
  String get cashFlowHeading => 'Income and expenses';

  @override
  String cashFlowScope(String from, String to) {
    return 'All accounts, $from to $to';
  }

  @override
  String get cashFlowExcludes =>
      'Opening values, transfers between your accounts and valuation adjustments are not included.';

  @override
  String get cashFlowNone => 'No income or expenses in this period.';

  @override
  String cashFlowLine(String label, String amount) {
    return '$label: $amount';
  }

  @override
  String get cashFlowIncome => 'Income';

  @override
  String get cashFlowIncomeReversals => 'Income reversed';

  @override
  String get cashFlowNetIncome => 'Net income';

  @override
  String get cashFlowExpense => 'Expenses';

  @override
  String get cashFlowRefunds => 'Refunds';

  @override
  String get cashFlowExpenseReversals => 'Expenses reversed';

  @override
  String get cashFlowNetExpense => 'Net expenses (after refunds and reversals)';

  @override
  String get cashFlowPending =>
      'Some entries are not counted until they are classified:';

  @override
  String get refundTitle => 'Refund or reversal';

  @override
  String refundOriginal(String type, String amount, String date) {
    return 'Original: $type $amount on $date';
  }

  @override
  String refundRemaining(String amount) {
    return 'Still open to refund or reverse: $amount';
  }

  @override
  String get refundRemainingUnknown => 'The remaining amount is unknown.';

  @override
  String get refundNotPossible => 'This entry can\'t be refunded or reversed.';

  @override
  String get refundKindLabel => 'What is this?';

  @override
  String get refundKindRefundHint =>
      'Money back for this expense; it lowers net expenses and is not income.';

  @override
  String get refundKindReversalHint =>
      'Undoes part of this entry on the same account.';

  @override
  String get overviewNewEntry => 'New entry';

  @override
  String get overviewHistory => 'History';

  @override
  String get overviewDrafts => 'Drafts and templates';

  @override
  String historyEntryTitle(String type, String date) {
    return '$type · $date';
  }

  @override
  String get issueOwnershipBasisChanged =>
      'The balance this ownership adjustment was confirmed against has changed because an earlier record was corrected. Review and correct the adjustment.';

  @override
  String get transferTitle => 'Transfer between your accounts';

  @override
  String get transferExplanation =>
      'Moving money between your own accounts is not income or spending. Both sides are saved together. Only a fee is an expense.';

  @override
  String get transferFromLabel => 'From';

  @override
  String get transferToLabel => 'To';

  @override
  String get transferUntrackedSide =>
      'An account I own that is not tracked here';

  @override
  String get transferUntrackedHint =>
      'The transfer stays incomplete, and whole wealth is marked incomplete, until you link that account.';

  @override
  String get transferUntrackedLabel => 'Name of the untracked account';

  @override
  String get transferAmountLabel => 'Amount';

  @override
  String get transferSentAmountLabel => 'Amount sent';

  @override
  String get transferReceivedAmountLabel => 'Amount received';

  @override
  String transferImpliedRate(String rate) {
    return 'Rate from these amounts: $rate';
  }

  @override
  String get transferRateEvidenceHint =>
      'Optional: a rate you were quoted, kept only as dated evidence. Both amounts above stay authoritative.';

  @override
  String transferRateLabel(String source, String destination) {
    return 'Quoted rate: $source per 1 $destination';
  }

  @override
  String get transferFeeHeading => 'Fee';

  @override
  String get transferFeeHint =>
      'A fee is recorded as a separate expense with this transfer.';

  @override
  String get transferFeeLabel => 'Fee (optional)';

  @override
  String transferFeePaidFrom(String account) {
    return 'Paid from $account';
  }

  @override
  String get reviewChangesAction => 'Review changes';

  @override
  String get confirmTransferAction => 'Confirm transfer';

  @override
  String get previewHeading => 'What this will change';

  @override
  String get previewCannotSubmit =>
      'This can\'t be saved yet. See the reasons above.';

  @override
  String previewBalance(String account, String before, String after) {
    return '$account: $before → $after';
  }

  @override
  String previewWealth(String before, String after) {
    return 'Recorded wealth: $before → $after';
  }

  @override
  String previewSelected(String before, String after) {
    return 'Known selected subtotal: $before → $after';
  }

  @override
  String previewSelection(String account, String before, String after) {
    return '$account choice: $before → $after';
  }

  @override
  String previewNewIssue(String issue) {
    return 'Needs review: $issue';
  }

  @override
  String fxRateLine(String rate, String quote, String base) {
    return '$rate $quote per 1 $base';
  }

  @override
  String get fxTitle => 'Exchange rates';

  @override
  String get fxIntro =>
      'Rates you enter apply only to their exact date. A missing rate is never taken from another date; totals are then shown per currency.';

  @override
  String get fxRecordsHeading => 'Recorded rates';

  @override
  String get fxEmpty => 'No rates recorded.';

  @override
  String fxRecordLine(String rate, String date) {
    return '$rate on $date';
  }

  @override
  String fxSourceLine(String source) {
    return 'Source: $source';
  }

  @override
  String get fxInUse => 'Used for totals on this date';

  @override
  String get fxReplaced => 'Replaced; kept for your records';

  @override
  String fxRetired(String reason) {
    return 'Retired: $reason';
  }

  @override
  String get fxWithTransfer => 'Recorded with a transfer';

  @override
  String get fxReplaceAction => 'Replace';

  @override
  String get fxRetireAction => 'Retire';

  @override
  String get fxRetireTitle => 'Retire this rate?';

  @override
  String get fxRetireBody =>
      'It stops being used for totals but stays stored for your records.';

  @override
  String get fxNewHeading => 'Add a rate';

  @override
  String get fxReplaceHeading => 'Replace the rate';

  @override
  String get fxBaseLabel => '1 unit of';

  @override
  String get fxQuoteLabel => 'Is worth';

  @override
  String fxRateLabel(String quote, String base) {
    return '$quote per 1 $base';
  }

  @override
  String get fxCurrencyPending => '…';

  @override
  String get fxDateLabel => 'Rate date';

  @override
  String get fxSourceLabel => 'Where the rate came from';

  @override
  String get fxSaveAction => 'Save rate';

  @override
  String get untrackedTitle => 'Incomplete transfers';

  @override
  String get untrackedIntro =>
      'These transfers involve an account you own that is not tracked here, so whole wealth is incomplete. Link the account to complete the same transfer; nothing is added twice.';

  @override
  String get untrackedEmpty => 'No incomplete transfers.';

  @override
  String untrackedIncoming(String from, String to, String amount) {
    return '$from → $to: $amount';
  }

  @override
  String untrackedOutgoing(String from, String to, String amount) {
    return '$from → $to: $amount';
  }

  @override
  String get untrackedLinkHeading => 'Link the untracked side to';

  @override
  String get untrackedCounterpartLabel => 'Amount on that account';

  @override
  String get untrackedRebaseLabel =>
      'This account\'s opening value, dated after the transfer, already includes it';

  @override
  String get untrackedLinkAction => 'Link account';

  @override
  String get overviewTransfer => 'Transfer';

  @override
  String get overviewFx => 'Exchange rates';

  @override
  String get overviewUntracked => 'Incomplete transfers';

  @override
  String get observationTitle => 'Update a value';

  @override
  String get observationExplanation =>
      'Enter the total you now own. The app works out the adjustment from your recorded history; the total is not added as new money and is not income.';

  @override
  String get observationKindLabel => 'What is this total?';

  @override
  String get observationValuation =>
      'A current value (for example an investment)';

  @override
  String get observationReconciliation => 'A statement balance (to reconcile)';

  @override
  String get observationDateLabel => 'Value as of';

  @override
  String observationLedgerBalance(String date, String balance) {
    return 'Recorded balance at the close of $date: $balance';
  }

  @override
  String get observationTargetLabel => 'New total you own';

  @override
  String observationDerived(String amount) {
    return 'Adjustment the app will record: $amount';
  }

  @override
  String get observationNotIncome =>
      'A value change is not income and is not counted as spending.';

  @override
  String get observationSaveAction => 'Save value';

  @override
  String get coverageHeading =>
      'Which same-day records does this total include?';

  @override
  String get coverageExplanation =>
      'Their order on that day is not known, so tell the app whether each one is already in the total. Nothing is saved as reconciled until you answer.';

  @override
  String get coverageIncluded => 'Already included in the total';

  @override
  String get coverageExcluded => 'Happened after the total';

  @override
  String get saleTitle => 'Record a sale';

  @override
  String get saleExplanation =>
      'A sale records the value just before it, moves the proceeds to your cash account and records any fee as an expense, all together. Units, prices and cost are not needed.';

  @override
  String get saleInvestmentLabel => 'Investment sold';

  @override
  String get saleCashLabel => 'Proceeds go to';

  @override
  String saleRecordedValue(String date, String balance) {
    return 'Recorded value at the close of $date: $balance';
  }

  @override
  String get saleKindLabel => 'How much was sold?';

  @override
  String get saleFull => 'All of it';

  @override
  String get salePartial => 'Part of it';

  @override
  String get saleRemovedLabel => 'Recorded value of the part sold';

  @override
  String get saleGrossLabel => 'Proceeds before fees';

  @override
  String get saleCashProceedsLabel => 'Proceeds received before fees';

  @override
  String get saleNetLabel => 'Or proceeds after fees';

  @override
  String get saleFeeLabel => 'Fee';

  @override
  String get saleFeeConfirmLabel =>
      'I confirm this fee (needed to work out proceeds before fees)';

  @override
  String get saleGainNote =>
      'Any gain or loss on the sale is a value change, not income.';

  @override
  String get saleSaveAction => 'Save sale';

  @override
  String get reviewTitle => 'Review your choices';

  @override
  String get reviewIntro =>
      'These accounts have no current choice for your selected amounts. An out-of-date specified amount is never adjusted for you and is not counted until you confirm a choice.';

  @override
  String get reviewEmpty => 'Every account has a current choice.';

  @override
  String get reviewStaleNotCounted =>
      'Not counted in the current selected subtotal.';

  @override
  String reviewKeepAction(String amount) {
    return 'Confirm $amount again';
  }

  @override
  String get reviewFullAction => 'Use the full balance';

  @override
  String get reviewChangeAction => 'Choose something else';

  @override
  String get overviewObservation => 'Update a value';

  @override
  String get overviewSale => 'Record a sale';

  @override
  String get overviewReview => 'Review choices';

  @override
  String get historyRangeInvalid =>
      '“To” is earlier than “From”. Choose a later end date.';

  @override
  String get auditTitle => 'Record details';

  @override
  String get auditCurrentHeading => 'Current version';

  @override
  String get auditVoidedState => 'Voided: not counted in balances or totals.';

  @override
  String get auditHistoryHeading => 'Version history';

  @override
  String auditVersionOriginal(String number) {
    return 'Version $number: original';
  }

  @override
  String auditVersionCorrection(String number) {
    return 'Version $number: correction';
  }

  @override
  String auditVersionVoid(String number) {
    return 'Version $number: void';
  }

  @override
  String auditReason(String reason) {
    return 'Reason: $reason';
  }

  @override
  String auditEffectiveDate(String date, String zone) {
    return 'Effective date: $date (time zone $zone)';
  }

  @override
  String auditRecordedAt(String date) {
    return 'Recorded on $date (when it was saved, not when it happened)';
  }

  @override
  String get auditDateOnly =>
      'Date only: the order within the day is not known.';

  @override
  String get auditDependentsHeading => 'Linked refunds and reversals';

  @override
  String auditTarget(String amount) {
    return 'Confirmed total: $amount (stays as you confirmed it)';
  }

  @override
  String auditAdjustment(String amount) {
    return 'Derived adjustment: $amount (a value change, not income)';
  }

  @override
  String get auditAdjustmentUnknown =>
      'The adjustment isn\'t known until the same-day order is resolved.';

  @override
  String get correctAction => 'Correct';

  @override
  String get voidAction => 'Void';

  @override
  String get correctionTitle => 'Correct record';

  @override
  String get voidTitle => 'Void record';

  @override
  String get correctionExplanation =>
      'A correction replaces the details from their effective date. Later balances are recalculated, and the original version stays in the history with your reason.';

  @override
  String get voidExplanation =>
      'Voiding cancels a record that should never have been entered: it stops counting in balances and totals and stays in the history with your reason. If money really came back later, record a refund or reversal instead.';

  @override
  String get correctionReasonLabel => 'Reason for this change (required)';

  @override
  String get correctionTargetLabel => 'Confirmed total';

  @override
  String get correctionNotEditable =>
      'This kind of record can\'t be edited here. You can void it and record it again.';

  @override
  String previewAffectedFrom(String account, String from) {
    return '$account: balances from $from are recalculated';
  }

  @override
  String previewAffectedRange(String account, String from, String until) {
    return '$account: balances from $from until $until are recalculated';
  }

  @override
  String previewAdjustment(String before, String after, String target) {
    return 'Valuation adjustment changes from $before to $after; the confirmed total $target stays';
  }

  @override
  String previewAdjustmentUnknown(String target) {
    return 'The valuation adjustment can\'t be worked out yet; the confirmed total $target stays';
  }

  @override
  String previewStaleSelection(String account) {
    return '$account: the specified amount goes out of date until you confirm it again';
  }

  @override
  String previewResolvedIssue(String text) {
    return 'Resolved: $text';
  }

  @override
  String get correctionPreviewReloaded =>
      'Your records changed since the preview. The preview was updated; review it again.';

  @override
  String get confirmCorrectionAction => 'Save correction';

  @override
  String get confirmVoidAction => 'Void this record';

  @override
  String get historyDetailsAction => 'Details';

  @override
  String get historyShowVoided => 'Show voided records';

  @override
  String get historyVoided => 'Voided';

  @override
  String get accountDetailsTitle => 'Account details';

  @override
  String get accountDetailsAction => 'Details and archive';

  @override
  String get accountArchivedState =>
      'Archived: hidden from new entries. Its balance still counts in your totals and its history stays.';

  @override
  String get accountActiveState => 'Active: offered for new entries.';

  @override
  String get accountHistoryHeading => 'Account changes';

  @override
  String accountVersion(String number, String name) {
    return 'Version $number: $name';
  }

  @override
  String get accountVersionArchived => 'Archived';

  @override
  String get archiveAction => 'Archive account';

  @override
  String get restoreAction => 'Restore account';

  @override
  String get archiveExplanation =>
      'Archiving hides the account from routine entry. Its balance keeps counting in your totals and its history stays.';

  @override
  String get ownershipHeading => 'Change your owned amount';

  @override
  String get ownershipExplanation =>
      'Use this when your share of the account changes, for example a joint account. It is a dated ownership change, not income or spending.';

  @override
  String get ownershipNewAmountLabel => 'Your owned amount after the change';

  @override
  String get ownershipSaveAction => 'Save ownership change';

  @override
  String get ownershipSaved => 'Ownership change saved.';

  @override
  String get setupArchived => 'Archived';

  @override
  String get overviewSettings => 'Settings and data';

  @override
  String get settingsTitle => 'Settings and data';

  @override
  String get settingsStorage =>
      'Your data is stored only on this device, encrypted, and excluded from device backups.';

  @override
  String get deleteDataHeading => 'Delete all data on this device';

  @override
  String get deleteDataExplanation =>
      'This permanently removes every account, entry, draft, setting, inbox slip and backup this app stored on this device, and its encryption key. It can\'t be undone.';

  @override
  String get deleteDataDistinct =>
      'This is not the same as voiding a record or archiving an account, which keep your history.';

  @override
  String get deletionSeparateCopies =>
      'Backups or files you exported, copies you shared with other apps or people, and original photos are stored separately and are not deleted.';

  @override
  String get deleteDataAction => 'Delete all data';

  @override
  String get deleteDataConfirmTitle => 'Delete all data?';

  @override
  String get deleteDataUnderstand => 'I understand this can\'t be undone';

  @override
  String get auditMissing =>
      'This record can\'t be found. It may have been changed elsewhere; go back and open it again.';

  @override
  String get accountEditSelectionAction => 'Change the counted amount';

  @override
  String draftUnfinished(String what) {
    return '$what: not finished';
  }

  @override
  String salePreSaleValue(String date, String amount) {
    return 'Value before the sale on $date, from your records (with the same-day movements you placed before it): $amount';
  }

  @override
  String get reviewKeepTooHigh =>
      'This amount is more than the current balance, so it can\'t be confirmed again. Use the full balance or change the amount.';

  @override
  String previewWealthKnown(String before, String after) {
    return 'Known recorded wealth (incomplete, unknown amounts not counted): $before → $after';
  }

  @override
  String fieldLengthCounter(String current, String max) {
    return '$current/$max';
  }

  @override
  String get correctionRateHeading => 'Exchange rate you supplied';

  @override
  String get correctionRateKeep => 'Keep this rate';

  @override
  String get correctionRateEdit => 'Enter the rate for the record\'s date';

  @override
  String get correctionRateRemove =>
      'Remove the rate (the rate implied by the two amounts stays)';

  @override
  String correctionRateDated(String date) {
    return 'This rate is dated $date and applies only to that date. For the new date, enter that day\'s rate or remove it.';
  }

  @override
  String ownershipOwnedOn(String date, String balance) {
    return 'Owned on $date: $balance';
  }

  @override
  String get correctionMaybeSaved =>
      'Saving couldn\'t be confirmed, so it may already be saved. Check the record\'s history, or try again: it is never saved twice.';

  @override
  String get zakatPlanningEntryTitle => 'Zakat planning';

  @override
  String get zakatPlanningEntrySubtitle =>
      'Provisional estimates from the amounts you select';

  @override
  String get zakatPlanningTitle => 'Zakat planning';

  @override
  String get zakatPlanningBannerTitle => 'Provisional · Unapproved policy';

  @override
  String get zakatPlanningSelectedScopeLabel =>
      'Based on the assets and amounts you selected.';

  @override
  String get zakatPlanningProvisionalLabel =>
      'Provisional planning estimate — not a ruling and not a certified obligation.';

  @override
  String zakatPlanningUnapprovedPolicyLabel(String policyId) {
    return 'Policy $policyId: not approved by a qualified Shafi\'i reviewer.';
  }

  @override
  String get zakatPlanningDisabledExplanation =>
      'Zakat planning is turned off in this build because its policy has not been approved by a qualified Shafi\'i reviewer. Your ledger works as usual.';

  @override
  String zakatPlanningUnavailable(String code) {
    return 'Zakat planning is unavailable right now (code: $code). Your ledger keeps working.';
  }

  @override
  String get zakatPlanningUpdating => 'Updating with your latest records…';

  @override
  String zakatPlanningAsOf(String date) {
    return 'As of $date';
  }

  @override
  String get zakatPlanningHomeIntro =>
      'Plan with the history you recorded. Every figure here is a provisional planning estimate.';

  @override
  String get zakatPlanningTasksHeading => 'To do';

  @override
  String get zakatPlanningTaskAnniversaryReached =>
      'Anniversary reached—review values';

  @override
  String zakatPlanningTrackingIndicator(String status) {
    return 'Tracking: $status';
  }

  @override
  String zakatPlanningEvidenceIndicator(String evidence) {
    return 'Evidence: $evidence';
  }

  @override
  String zakatPlanningResultIndicator(String result) {
    return 'Result: $result';
  }

  @override
  String get zakatPlanningStatusBelowNisab => 'Below nisab';

  @override
  String get zakatPlanningStatusHawlRunning => 'Hawl running';

  @override
  String get zakatPlanningStatusAnniversaryReached => 'Anniversary reached';

  @override
  String get zakatPlanningStatusNeedsReview => 'Needs review';

  @override
  String get zakatPlanningResultProvisional => 'Provisional estimate';

  @override
  String get zakatPlanningResultNone => 'No estimate yet';

  @override
  String get zakatPlanningAmountIllustrative => 'Illustrative — needs review';

  @override
  String get zakatPlanningAmountNone => 'No amount';

  @override
  String get zakatPlanningEvidenceSupportedByRecords => 'Supported by records';

  @override
  String get zakatPlanningEvidenceUserAttested => 'User-attested';

  @override
  String get zakatPlanningEvidenceEstimated => 'Estimated';

  @override
  String get zakatPlanningEvidenceIncomplete => 'Incomplete';

  @override
  String get zakatPlanningEvidenceNone => 'Not available';

  @override
  String get zakatPlanningReasonsHeading => 'What needs review';

  @override
  String zakatPlanningWhatHelps(String help) {
    return 'What would help: $help';
  }

  @override
  String get zakatPlanningReasonStartUnknown => 'Start unknown';

  @override
  String get zakatPlanningHelpStartUnknown =>
      'Your first record already meets nisab, so your records don\'t show when it started. Tell us when the amount you selected first reached nisab, or record earlier history.';

  @override
  String get zakatPlanningReasonMissingBenchmark =>
      'No gold price within 30 days';

  @override
  String get zakatPlanningHelpMissingBenchmark =>
      'Enter a dated gold price from the 30 days before this date.';

  @override
  String get zakatPlanningReasonMissingFxRate => 'Exchange rate missing';

  @override
  String get zakatPlanningHelpMissingFxRate =>
      'Enter an exchange rate dated the same day for the foreign-currency amount.';

  @override
  String get zakatPlanningReasonUndecidedSelection => 'Selection not decided';

  @override
  String get zakatPlanningHelpUndecidedSelection =>
      'Decide whether this account counts, from the scope history.';

  @override
  String get zakatPlanningReasonStaleSelection =>
      'Specified amount may be out of date';

  @override
  String get zakatPlanningHelpStaleSelection =>
      'The balance changed after you specified an amount. Confirm the amount again.';

  @override
  String get zakatPlanningReasonScopeChangeOnly =>
      'Changed only by your selection';

  @override
  String get zakatPlanningHelpScopeChangeOnly =>
      'The comparison changed only because you changed what counts. Check that this matches your money.';

  @override
  String get zakatPlanningReasonIncompleteTransfer => 'Transfer not completed';

  @override
  String get zakatPlanningHelpIncompleteTransfer =>
      'A transfer has an untracked side. Link it, or say where the money went.';

  @override
  String get zakatPlanningReasonDeclaredInvestment =>
      'Includes declared investments';

  @override
  String get zakatPlanningHelpDeclaredInvestment =>
      'Investment values are your own estimates. Record a dated valuation to check them.';

  @override
  String get zakatPlanningReasonBenchmarkOnlyCrossing =>
      'Changed only by the gold price';

  @override
  String get zakatPlanningHelpBenchmarkOnlyCrossing =>
      'Only the gold price moved the comparison. Check the prices entered around this date.';

  @override
  String get zakatPlanningReasonFxOnlyCrossing =>
      'Changed only by the exchange rate';

  @override
  String get zakatPlanningHelpFxOnlyCrossing =>
      'Only an exchange rate moved the comparison. Check the rates entered around this date.';

  @override
  String get zakatPlanningReasonAdjustmentTiming => 'Valuation timing';

  @override
  String get zakatPlanningHelpAdjustmentTiming =>
      'A valuation changed the base. Record when the value actually changed.';

  @override
  String get zakatPlanningReasonRestrictedOrDisputed =>
      'Restricted or disputed money';

  @override
  String get zakatPlanningHelpRestrictedOrDisputed =>
      'Some money is restricted or disputed. A reviewer needs to decide how it counts.';

  @override
  String get zakatPlanningReasonChronologyUnknown =>
      'Order within the day unknown';

  @override
  String get zakatPlanningHelpChronologyUnknown =>
      'Several entries share a date and their order could change the result. Add the time of each entry.';

  @override
  String get zakatPlanningReasonAssertionConflict =>
      'Your start date conflicts with your records';

  @override
  String get zakatPlanningHelpAssertionConflict =>
      'Your records show a point below nisab after the date you gave. Check both, then revise or withdraw your start date.';

  @override
  String get zakatPlanningReasonUnsupportedTransition =>
      'A record can\'t be used here';

  @override
  String get zakatPlanningHelpUnsupportedTransition =>
      'This kind of record has no reviewed planning rule yet. Check the record\'s history.';

  @override
  String get zakatPlanningReasonNegativeBalance => 'Negative balance';

  @override
  String get zakatPlanningHelpNegativeBalance =>
      'A selected balance is below zero and is not deducted. Check the account\'s records.';

  @override
  String get zakatPlanningReasonAnniversaryBeforeRecords =>
      'Anniversary before your first record';

  @override
  String get zakatPlanningHelpAnniversaryBeforeRecords =>
      'The anniversary of your start date falls before your records begin, so it can\'t be checked. Record earlier history.';

  @override
  String get zakatPlanningReasonConflictingFxRates =>
      'Conflicting exchange rates';

  @override
  String get zakatPlanningHelpConflictingFxRates =>
      'More than one rate is recorded for this day. Keep one.';

  @override
  String get zakatPlanningIssueRepresentationUnresolved =>
      'Portfolio view not chosen';

  @override
  String get zakatPlanningHelpRepresentationUnresolved =>
      'Choose whether a portfolio counts as its total or its holdings, and reconcile a switch.';

  @override
  String get zakatPlanningIssueLedgerReviewOpen => 'Ledger item to review';

  @override
  String get zakatPlanningHelpLedgerReviewOpen =>
      'A counted account has an open review item, such as an unknown balance. Resolve it in the ledger.';

  @override
  String get zakatPlanningIssueDateOutOfRange =>
      'Date outside the supported calendar range';

  @override
  String get zakatPlanningHelpDateOutOfRange => 'Use dates from 1900 to 2199.';

  @override
  String get zakatPlanningIssueUnmappedOperation =>
      'A record has no planning rule';

  @override
  String get zakatPlanningHelpUnmappedOperation =>
      'This kind of record can\'t be expressed in the planning input. Check the record\'s history.';

  @override
  String get zakatPlanningIssueAnniversaryValueUnconfirmed =>
      'Investment value not confirmed for this date';

  @override
  String get zakatPlanningHelpAnniversaryValueUnconfirmed =>
      'Record a value for this date, or confirm that the recorded value stands.';

  @override
  String get zakatPlanningIssuePolicyUnknownToBuild =>
      'Policy version not known to this build';

  @override
  String get zakatPlanningHelpPolicyUnknownToBuild =>
      'This estimate is shown as it was saved and is not evaluated again.';

  @override
  String zakatPlanningClassification(String classification) {
    return 'Comparison: $classification';
  }

  @override
  String get zakatPlanningClassificationBelow => 'Below the threshold';

  @override
  String get zakatPlanningClassificationMeets => 'Meets the threshold';

  @override
  String get zakatPlanningClassificationUnknown => 'Can\'t be compared';

  @override
  String get zakatPlanningClassificationAmbiguous => 'Unclear within the day';

  @override
  String get zakatPlanningEventInterruption => 'Hawl interrupted';

  @override
  String get zakatPlanningEventReachedAnniversary => 'Anniversary reached';

  @override
  String get zakatPlanningEventStart => 'Hawl start';

  @override
  String get zakatPlanningEventReview => 'Point to review';

  @override
  String get zakatPlanningEventProjectedAnniversary =>
      'Projected anniversary (provisional)';

  @override
  String get zakatPlanningHijriMonth1 => 'Muharram';

  @override
  String get zakatPlanningHijriMonth2 => 'Safar';

  @override
  String get zakatPlanningHijriMonth3 => 'Rabi al-Awwal';

  @override
  String get zakatPlanningHijriMonth4 => 'Rabi al-Thani';

  @override
  String get zakatPlanningHijriMonth5 => 'Jumada al-Awwal';

  @override
  String get zakatPlanningHijriMonth6 => 'Jumada al-Thani';

  @override
  String get zakatPlanningHijriMonth7 => 'Rajab';

  @override
  String get zakatPlanningHijriMonth8 => 'Shaban';

  @override
  String get zakatPlanningHijriMonth9 => 'Ramadan';

  @override
  String get zakatPlanningHijriMonth10 => 'Shawwal';

  @override
  String get zakatPlanningHijriMonth11 => 'Dhu al-Qadah';

  @override
  String get zakatPlanningHijriMonth12 => 'Dhu al-Hijjah';

  @override
  String zakatPlanningHijriDate(String day, String month, String year) {
    return '$day $month $year AH';
  }

  @override
  String zakatPlanningDualDate(String gregorian, String hijri) {
    return '$gregorian · $hijri';
  }

  @override
  String zakatPlanningConvention(String conventionId) {
    return 'Hijri calendar: $conventionId';
  }

  @override
  String get zakatPlanningTimelineTitle => 'Timeline and comparisons';

  @override
  String get zakatPlanningEventsHeading => 'Hawl timeline';

  @override
  String get zakatPlanningNoEvents => 'No hawl start in your records yet.';

  @override
  String get zakatPlanningPointsHeading => 'Comparisons with nisab';

  @override
  String get zakatPlanningNoPoints => 'No comparison points yet.';

  @override
  String zakatPlanningSelectedBase(String amount) {
    return 'Selected base: $amount';
  }

  @override
  String zakatPlanningKnownSubtotal(String amount) {
    return 'Known subtotal only: $amount';
  }

  @override
  String zakatPlanningUnconverted(String amounts) {
    return 'Not converted: $amounts';
  }

  @override
  String get zakatPlanningBaseUnknown => 'Selected base unknown';

  @override
  String zakatPlanningThreshold(String amount) {
    return 'Nisab threshold: $amount';
  }

  @override
  String get zakatPlanningThresholdMissing =>
      'No nisab threshold: enter a dated gold price';

  @override
  String zakatPlanningBenchmarkUsed(String date, String days) {
    return 'Gold price of $date, $days days old';
  }

  @override
  String get zakatPlanningUnobservedPrices =>
      'Price movements between the gold prices you entered were not assessed.';

  @override
  String get zakatPlanningEnterFxAction => 'Enter an exchange rate';

  @override
  String get zakatPlanningAccountsHeading => 'Accounts not fully counted';

  @override
  String zakatPlanningAccountExcluded(String name) {
    return '$name: excluded';
  }

  @override
  String zakatPlanningAccountUndecided(String name) {
    return '$name: not decided';
  }

  @override
  String zakatPlanningAccountStale(String name) {
    return '$name: specified amount may be out of date';
  }

  @override
  String get zakatPlanningAccountsAllCounted =>
      'Every account counts as you selected.';

  @override
  String zakatPlanningSavedOn(String date, String amount) {
    return 'Saved for $date: $amount';
  }

  @override
  String get zakatPlanningPricesTitle => 'Gold prices';

  @override
  String get zakatPlanningScopeTitle => 'Scope history';

  @override
  String get zakatPlanningStartDateTitle => 'Start date';

  @override
  String get zakatPlanningEstimatesTitle => 'Saved estimates';

  @override
  String get zakatPlanningPaymentsTitle => 'Payments';

  @override
  String get zakatPlanningReviewTitle => 'Anniversary review';

  @override
  String get zakatPlanningPricesIntro =>
      'Enter the gold price you looked up, with its date and source. Prices are never fetched or filled in for you.';

  @override
  String get zakatPlanningPriceNewHeading => 'New gold price';

  @override
  String zakatPlanningPriceReplaceHeading(String date) {
    return 'Replace the price of $date';
  }

  @override
  String get zakatPlanningPriceUnitHeading => 'Price quoted per';

  @override
  String get zakatPlanningUnitFineGram => 'Gram of fine gold (99.99%)';

  @override
  String get zakatPlanningUnitThaiBar =>
      'Baht-weight of 96.5% gold bar (15.244 g)';

  @override
  String get zakatPlanningUnitShortFineGram => 'gram of fine gold';

  @override
  String get zakatPlanningUnitShortThaiBar => 'baht-weight of 96.5% bar';

  @override
  String get zakatPlanningOrnamentWarning =>
      'Use a bar price. Don\'t enter an ornament (jewellery) price as a bar price.';

  @override
  String get zakatPlanningPriceLabel => 'Price';

  @override
  String get zakatPlanningPriceSourceLabel =>
      'Source (where you saw this price)';

  @override
  String get zakatPlanningReasonLabel => 'Reason';

  @override
  String get zakatPlanningReasonRequired => 'Give a reason.';

  @override
  String zakatPlanningThresholdPreview(String date, String amount) {
    return 'Nisab threshold on $date: $amount (85 g of fine gold)';
  }

  @override
  String get zakatPlanningPriceFutureDate =>
      'The price date can\'t be in the future.';

  @override
  String get zakatPlanningPriceDateInvalid =>
      'Use a date that has no other price in use.';

  @override
  String get zakatPlanningUnitRequired => 'Choose the unit of the price.';

  @override
  String get zakatPlanningSavePriceAction => 'Save price';

  @override
  String get zakatPlanningReplaceAction => 'Replace';

  @override
  String get zakatPlanningRetireAction => 'Retire';

  @override
  String get zakatPlanningRetireTitle => 'Retire this price?';

  @override
  String get zakatPlanningRetireBody =>
      'It stays in the history and no longer counts.';

  @override
  String get zakatPlanningCancelAction => 'Cancel';

  @override
  String get zakatPlanningPriceHistoryHeading => 'Price history';

  @override
  String zakatPlanningPriceLine(String date, String price, String unit) {
    return '$date: $price per $unit';
  }

  @override
  String zakatPlanningPriceSource(String source) {
    return 'Source: $source';
  }

  @override
  String get zakatPlanningInUse => 'In use';

  @override
  String zakatPlanningReplaced(String reason) {
    return 'Replaced: $reason';
  }

  @override
  String zakatPlanningRetired(String reason) {
    return 'Retired: $reason';
  }

  @override
  String get zakatPlanningNoPrices => 'No gold price entered yet.';

  @override
  String get zakatPlanningSaved => 'Saved.';

  @override
  String get zakatPlanningScopeIntro =>
      'Dated choices of what counts. Change them in the ledger\'s selection editor; planning keeps no copy.';

  @override
  String zakatPlanningScopeLine(String date, String mode) {
    return 'From $date: $mode';
  }

  @override
  String zakatPlanningScopeSpecified(String date, String amount) {
    return 'From $date: specified $amount';
  }

  @override
  String zakatPlanningScopeRationale(String rationale) {
    return 'Why: $rationale';
  }

  @override
  String get zakatPlanningScopeCurrent => 'Applies today';

  @override
  String get zakatPlanningScopeNone => 'No selection yet';

  @override
  String get zakatPlanningFreshnessFresh => 'Specified amount is up to date';

  @override
  String get zakatPlanningFreshnessStale =>
      'Specified amount may be out of date';

  @override
  String get zakatPlanningEditSelectionAction => 'Change selection';

  @override
  String get zakatPlanningNoAccounts => 'No accounts yet.';

  @override
  String get zakatPlanningStartQuestion =>
      'Do you know when the amount you selected first reached nisab?';

  @override
  String get zakatPlanningRecordsStartHeading => 'Start found in your records';

  @override
  String get zakatPlanningInferredStart => 'From your records';

  @override
  String get zakatPlanningInferredNone => 'Your records don\'t show a start.';

  @override
  String get zakatPlanningYourStartHeading => 'Your start date';

  @override
  String get zakatPlanningAssertionNone => 'You haven\'t given a start date.';

  @override
  String zakatPlanningAssertionExact(String date) {
    return 'Known date: $date';
  }

  @override
  String zakatPlanningAssertionRange(String from, String to) {
    return 'Between $from and $to';
  }

  @override
  String zakatPlanningAssertionSource(String source) {
    return 'How you know: $source';
  }

  @override
  String zakatPlanningAssertionReason(String reason) {
    return 'Reason: $reason';
  }

  @override
  String get zakatPlanningAssertionSuperseded => 'Revised later';

  @override
  String get zakatPlanningSourceRecorded => 'Records I have';

  @override
  String get zakatPlanningSourceRecollection => 'My recollection';

  @override
  String get zakatPlanningSourceEstimate => 'An estimate';

  @override
  String zakatPlanningWindow(String from, String to) {
    return 'Projected anniversary window (provisional): $from to $to';
  }

  @override
  String get zakatPlanningConflictRecord =>
      'Conflicting record: below nisab on';

  @override
  String get zakatPlanningKindHeading => 'What do you know?';

  @override
  String get zakatPlanningKindExact => 'A known date';

  @override
  String get zakatPlanningKindRange => 'A date range';

  @override
  String get zakatPlanningSourceHeading => 'How do you know it?';

  @override
  String get zakatPlanningCalendarHeading => 'Calendar';

  @override
  String get zakatPlanningCalendarGregorian => 'Gregorian';

  @override
  String get zakatPlanningCalendarHijri => 'Hijri';

  @override
  String get zakatPlanningRangeFromLabel => 'Earliest date';

  @override
  String get zakatPlanningRangeToLabel => 'Latest date';

  @override
  String get zakatPlanningHijriLabel => 'Hijri date (year-month-day)';

  @override
  String get zakatPlanningHijriHelper => 'For example 1447-05-29';

  @override
  String get zakatPlanningHijriInvalid =>
      'Not a Hijri date in the supported range.';

  @override
  String zakatPlanningHijriReadsAs(String hijri, String gregorian) {
    return 'Reads as $hijri = $gregorian';
  }

  @override
  String get zakatPlanningSaveStartAction => 'Save start date';

  @override
  String get zakatPlanningReviseStartAction => 'Save as a revision';

  @override
  String get zakatPlanningWithdrawStartAction => 'Withdraw start date';

  @override
  String get zakatPlanningWithdrawStartTitle => 'Withdraw your start date?';

  @override
  String get zakatPlanningWithdrawKeeps =>
      'Earlier versions stay in the history. Interruptions found in your records are never removed.';

  @override
  String get zakatPlanningHistoryHeading => 'History';

  @override
  String zakatPlanningWithdrawn(String reason) {
    return 'Withdrawn: $reason';
  }

  @override
  String get zakatPlanningReviewIntro =>
      'Values on the anniversary date, not today\'s.';

  @override
  String get zakatPlanningAnniversaryOf => 'Anniversary';

  @override
  String zakatPlanningItemOwned(String date, String balance) {
    return 'Owned on $date: $balance';
  }

  @override
  String zakatPlanningItemSelection(String mode) {
    return 'Selection: $mode';
  }

  @override
  String zakatPlanningItemContribution(String amount) {
    return 'Counts: $amount';
  }

  @override
  String zakatPlanningItemNotCounted(String status) {
    return 'Not counted: $status';
  }

  @override
  String get zakatPlanningContributionIncluded => 'Counted';

  @override
  String get zakatPlanningContributionExcluded => 'Excluded';

  @override
  String get zakatPlanningContributionUndecided => 'Not decided';

  @override
  String get zakatPlanningContributionStale =>
      'Specified amount may be out of date';

  @override
  String get zakatPlanningContributionUnknown => 'Balance unknown';

  @override
  String get zakatPlanningContributionMissingFx => 'Exchange rate missing';

  @override
  String zakatPlanningItemRate(String rate) {
    return 'Converted at $rate';
  }

  @override
  String zakatPlanningItemLastValuation(String date) {
    return 'Last valuation: $date';
  }

  @override
  String get zakatPlanningItemNoValuation => 'No valuation recorded';

  @override
  String get zakatPlanningItemObserved =>
      'Valued on this date in your records.';

  @override
  String get zakatPlanningItemConfirmed =>
      'You confirmed the recorded value for this date (user-attested).';

  @override
  String get zakatPlanningRecordValueAction => 'Record a value for this date';

  @override
  String get zakatPlanningUseRecordedAction => 'Use the recorded value';

  @override
  String zakatPlanningFormulaBaseTimesRate(
    String base,
    String rate,
    String amount,
  ) {
    return '$base × $rate = $amount';
  }

  @override
  String get zakatPlanningRounded =>
      'Rounded to the currency\'s smallest unit.';

  @override
  String zakatPlanningPolicyLine(String policyId) {
    return 'Policy $policyId (unapproved)';
  }

  @override
  String get zakatPlanningPreviewAction => 'Review the estimate to save';

  @override
  String get zakatPlanningPreviewHeading => 'Estimate to save';

  @override
  String get zakatPlanningPreviewBody =>
      'It is saved exactly as shown. Later records never change it.';

  @override
  String zakatPlanningDigest(String digest) {
    return 'Inputs fingerprint: $digest';
  }

  @override
  String get zakatPlanningSaveEstimateAction => 'Save this estimate';

  @override
  String get zakatPlanningStaleReload =>
      'Your records changed after this review, so nothing was saved. Reload the review and check it again.';

  @override
  String get zakatPlanningReloadAction => 'Reload';

  @override
  String get zakatPlanningEstimateSaved => 'Estimate saved.';

  @override
  String zakatPlanningEstimateFor(String date) {
    return 'Estimate for $date';
  }

  @override
  String zakatPlanningEstimateAmount(String kind, String amount) {
    return '$kind: $amount';
  }

  @override
  String zakatPlanningAllocated(String amount) {
    return 'Payments you allocated: $amount';
  }

  @override
  String zakatPlanningRemaining(String amount) {
    return 'Remaining after your allocations: $amount (provisional)';
  }

  @override
  String zakatPlanningAllocatedMore(String amount) {
    return 'You allocated $amount more than the estimate (provisional)';
  }

  @override
  String get zakatPlanningRevisedAvailable => 'A revised estimate is available';

  @override
  String get zakatPlanningCauseLedgerCorrection => 'A ledger record changed';

  @override
  String get zakatPlanningCauseSelectionChange => 'Your selection changed';

  @override
  String get zakatPlanningCauseBenchmarkChange => 'A gold price changed';

  @override
  String get zakatPlanningCauseFxChange => 'An exchange rate changed';

  @override
  String get zakatPlanningCauseAssertionChange => 'Your start date changed';

  @override
  String get zakatPlanningCausePolicyVersion => 'The policy version changed';

  @override
  String zakatPlanningRevisedAmount(String amount) {
    return 'Revised: $amount';
  }

  @override
  String get zakatPlanningSaveRevisionAction => 'Save the revision';

  @override
  String get zakatPlanningRevises => 'Revises an earlier estimate';

  @override
  String get zakatPlanningRevisedLater =>
      'Revised later; this original stays visible';

  @override
  String get zakatPlanningWithdrawEstimateAction => 'Withdraw';

  @override
  String get zakatPlanningWithdrawEstimateTitle => 'Withdraw this estimate?';

  @override
  String get zakatPlanningWithdrawEstimateBody =>
      'It stays visible with your reason.';

  @override
  String get zakatPlanningNoEstimates => 'No saved estimates yet.';

  @override
  String get zakatPlanningPaymentsIntro =>
      'Record what you paid. A payment is your own note; it is not proof that zakat was distributed or received.';

  @override
  String get zakatPlanningPaymentNewHeading => 'New payment';

  @override
  String get zakatPlanningPaymentAmountLabel => 'Amount';

  @override
  String get zakatPlanningPaymentCurrencyLabel => 'Currency';

  @override
  String get zakatPlanningPaymentDateLabel => 'Payment date';

  @override
  String get zakatPlanningPaymentNoteLabel => 'Note (optional)';

  @override
  String get zakatPlanningLinkHeading => 'Spending in your ledger';

  @override
  String get zakatPlanningLinkNone => 'Don\'t link to spending';

  @override
  String get zakatPlanningLinkExisting => 'Link to spending I already recorded';

  @override
  String get zakatPlanningLinkCreate => 'Also record this as spending';

  @override
  String get zakatPlanningLinkExpenseLabel => 'Recorded spending';

  @override
  String get zakatPlanningLinkAccountLabel => 'Spend from account';

  @override
  String get zakatPlanningNoExpenses =>
      'No recorded spending in this currency.';

  @override
  String zakatPlanningDatedAmount(String date, String amount) {
    return '$date: $amount';
  }

  @override
  String get zakatPlanningSavePaymentAction => 'Save payment';

  @override
  String get zakatPlanningNotReflected => 'Not reflected in your balances';

  @override
  String get zakatPlanningReflected => 'Recorded as spending in your ledger';

  @override
  String get zakatPlanningLinkedVoided => 'Linked spending was voided';

  @override
  String zakatPlanningVoided(String reason) {
    return 'Voided: $reason';
  }

  @override
  String zakatPlanningPaymentLine(String amount, String date) {
    return 'Paid $amount on $date';
  }

  @override
  String get zakatPlanningNoPayments => 'No payments recorded yet.';

  @override
  String get zakatPlanningAllocateAction => 'Allocate to a saved estimate';

  @override
  String zakatPlanningAllocateHeading(String amount) {
    return 'Allocate $amount';
  }

  @override
  String get zakatPlanningAllocationAmountLabel => 'Amount to allocate';

  @override
  String get zakatPlanningAdvanceNote =>
      'This payment is dated before the anniversary. It stays unallocated unless you confirm, and the allocation then needs review.';

  @override
  String get zakatPlanningAdvanceConfirm => 'Allocate it anyway (needs review)';

  @override
  String get zakatPlanningAdvanceRequired =>
      'Confirm the allocation of a payment dated before the anniversary.';

  @override
  String zakatPlanningForeignCurrency(String currency) {
    return 'No saved estimate is in $currency, and no conversion rule is approved, so this payment can\'t be allocated.';
  }

  @override
  String get zakatPlanningNoEstimateToAllocate =>
      'No saved estimate with an amount to allocate to.';

  @override
  String get zakatPlanningSaveAllocationAction => 'Save allocation';

  @override
  String zakatPlanningAllocationLine(String amount, String date) {
    return 'Allocated $amount to the estimate for $date';
  }

  @override
  String get zakatPlanningAllocationAdvance => 'Advance payment: needs review';

  @override
  String get captureInboxTitle => 'Slip inbox';

  @override
  String get slipFolderHelp =>
      'Choose a folder containing bank slips. JaiZakat reads supported images there on this device.';

  @override
  String get slipChooseFolder => 'Choose slip folder';

  @override
  String get slipAutomaticSetting => 'Read slips automatically';

  @override
  String get slipScanNow => 'Scan now';

  @override
  String get slipNotNow => 'Not now';

  @override
  String get slipScanPrompt => 'New slips found. Scan now?';

  @override
  String slipReadingCount(int count) {
    return 'Reading new slips ($count remaining)';
  }

  @override
  String slipScanResult(int posted, int pending) {
    return '$posted posted · $pending to review';
  }

  @override
  String get slipFolderUnavailable =>
      'Some images could not be read. You can still add a slip manually.';

  @override
  String get captureViewImage => 'View original slip';

  @override
  String get captureExtraDetails => 'Category and note';

  @override
  String captureNeedsReviewCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count slips to review',
      one: '1 slip to review',
    );
    return '$_temp0';
  }

  @override
  String get captureEarlierSlips => 'Earlier slips';

  @override
  String get captureInboxIntro =>
      'Slips wait here until you check them. Nothing is added to your records until you confirm.';

  @override
  String get captureInboxEmpty => 'No slips in the inbox.';

  @override
  String get captureAddPhotoAction => 'Add slip from photo';

  @override
  String get captureTakePhotoAction => 'Take a photo of a slip';

  @override
  String get captureEnterManuallyAction => 'Enter manually';

  @override
  String get captureImageUnavailable =>
      'Adding a slip from a photo isn\'t available on this phone. You can enter it manually.';

  @override
  String get captureImageCancelled => 'No photo was chosen. Nothing was added.';

  @override
  String get captureImagePermissionDenied =>
      'JaiZakat can\'t open your photos because access was not allowed. You can enter the slip manually.';

  @override
  String get captureImagePermissionLimited =>
      'JaiZakat can see only some of your photos, and no slip was chosen. You can enter it manually.';

  @override
  String get captureImagePermissionRevoked =>
      'Photo access was turned off. Slips already in the inbox are kept. You can enter the slip manually.';

  @override
  String get captureImageTooLarge =>
      'This image is larger than 15 MB and was not added.';

  @override
  String get captureImageFailed =>
      'The photo couldn\'t be read. Nothing was added.';

  @override
  String get captureImportEmpty => 'This image is empty and was not added.';

  @override
  String get captureImportUnsupportedType =>
      'Only JPEG, PNG, HEIC or WebP images can be added.';

  @override
  String get captureImportExisting =>
      'This image is already in the inbox, so that slip was opened.';

  @override
  String get captureStateAwaitingReview => 'To review';

  @override
  String get captureStateConfirming =>
      'Finishing — completes when your data is available again';

  @override
  String get captureStatePosted => 'Posted';

  @override
  String get captureStateDismissed => 'Dismissed';

  @override
  String captureItemLine(String label, String value) {
    return '$label: $value';
  }

  @override
  String get captureItemPossibleDuplicate => 'Possible duplicate';

  @override
  String get slipView => 'View slip';

  @override
  String slipSuggestedCurrency(Object code) {
    return 'SCB layout suggests $code · Tap to confirm';
  }

  @override
  String get slipSuggestedDate => 'Suggested from slip';

  @override
  String get slipToday => 'Today';

  @override
  String get slipCalendar => 'Choose date';

  @override
  String get captureReviewTitle => 'Check slip';

  @override
  String get captureReviewIntro =>
      'Check each value against the slip. Nothing is posted until you choose what it records, the account and the date, and confirm.';

  @override
  String get captureSourceManual => 'Entered manually, without an image.';

  @override
  String get captureOcrNotRun =>
      'Text has not been read from this image yet. Enter the values from the slip.';

  @override
  String get captureOcrRecognized => 'Check the values read from your slip.';

  @override
  String get captureOcrUnavailable =>
      'Reading text from images is not available in this build. Enter the values from the slip.';

  @override
  String get captureOcrUnsupportedImage =>
      'This image can\'t be read. Enter the values from the slip.';

  @override
  String get captureOcrFailed =>
      'Reading the text failed. Enter the values from the slip.';

  @override
  String get captureFieldsHeading => 'Other slip details';

  @override
  String get captureFieldAmount => 'Amount';

  @override
  String get captureFieldCurrency => 'Currency';

  @override
  String get captureFieldCurrencyHelper => 'Three-letter code, for example THB';

  @override
  String get captureFieldDate => 'Date';

  @override
  String get captureFieldTime => 'Time';

  @override
  String get captureFieldReference => 'Reference number';

  @override
  String get captureFieldCounterparty => 'Other party';

  @override
  String get captureFieldFee => 'Fee';

  @override
  String get captureFieldRead => 'Read from the slip';

  @override
  String get captureFieldNotRead => 'Not read';

  @override
  String get captureFieldAmbiguous => 'Several readings — choose one';

  @override
  String get captureFieldUserEntered => 'Entered by you';

  @override
  String get captureFieldUserCorrected => 'Corrected by you';

  @override
  String captureFieldOriginal(String value) {
    return 'Read from the slip as $value';
  }

  @override
  String get captureFieldNotReadHint => 'Type it from the slip';

  @override
  String get captureDateHeading => 'Payment date';

  @override
  String get captureDateSlipReadings => 'Readings of the slip date';

  @override
  String get captureDateOtherHint =>
      'Or type the date. A Buddhist Era year such as 2569 is accepted. A typed date replaces the slip date.';

  @override
  String get captureDirectionHeading => 'Transaction type';

  @override
  String get captureDirectionIncome => 'Income';

  @override
  String get captureDirectionSpending => 'Spending';

  @override
  String get captureDirectionTransfer => 'Own transfer';

  @override
  String get captureAccountHeading => 'Account';

  @override
  String get captureFromAccountHeading => 'From account';

  @override
  String get captureToAccountHeading => 'To account';

  @override
  String get captureNoAccounts => 'Add an account first.';

  @override
  String get captureCategoryHeading => 'Category (optional)';

  @override
  String get captureNoteLabel => 'Note (optional)';

  @override
  String get captureConfirmAction => 'Confirm and post';

  @override
  String get captureSaveAction => 'Save without posting';

  @override
  String get captureSaved =>
      'Slip fields saved. Account, category and note are only saved when you post.';

  @override
  String get captureEditRejected =>
      'A value couldn\'t be saved. Check it and try again.';

  @override
  String get captureDismissAction => 'Dismiss';

  @override
  String get captureDismissTitle => 'Dismiss this slip?';

  @override
  String get captureDismissBody =>
      'The slip stays in the inbox as dismissed, with its image, so the same image is recognised if you add it again. Nothing in your records changes.';

  @override
  String get captureDeleteAction => 'Delete slip';

  @override
  String get captureDeleteTitle => 'Delete this slip?';

  @override
  String get captureDeleteBody =>
      'This removes the slip, its image, the text read from it and its fingerprint from JaiZakat. Nothing in your records changes. The original photo elsewhere on your phone is not deleted.';

  @override
  String get captureDeletePostedRefused =>
      'This slip is linked to an entry. Void the entry in history first.';

  @override
  String get captureDeleteConfirmingRefused =>
      'This slip is still being posted. It can be deleted after that finishes.';

  @override
  String get capturePostedTitle => 'Posted to your records';

  @override
  String get capturePostedCorrections =>
      'To change it, correct or void the entry in history.';

  @override
  String get captureOpenEntryAction => 'Open the entry';

  @override
  String get captureDuplicateTitle => 'Possible duplicate';

  @override
  String get captureDuplicateIntro =>
      'This slip looks like a payment already in JaiZakat. Nothing was merged or removed.';

  @override
  String get captureDuplicateAmountDate =>
      'Same amount and currency, dated within one day';

  @override
  String get captureDuplicateReference => 'Same reference number';

  @override
  String get captureDuplicateOtherSlip => 'Another slip in the inbox';

  @override
  String get captureDuplicateOtherEntry => 'An entry in your records';

  @override
  String get captureOpenOtherSlipAction => 'Open the other slip';

  @override
  String get captureSeparateAction => 'This is a separate payment';

  @override
  String get captureSameAction => 'It\'s the same payment';

  @override
  String get captureDuplicateSeparateRecorded =>
      'Recorded as a separate payment.';

  @override
  String get captureDuplicateSameRecorded =>
      'Recorded as the same payment. You can dismiss this slip.';

  @override
  String get captureDuplicateDecide =>
      'Decide on each possible duplicate before posting.';

  @override
  String get captureIssueNotAwaitingReview =>
      'This slip can no longer be changed.';

  @override
  String get captureIssueDirectionRequired => 'Choose what the slip records.';

  @override
  String get captureIssueAccountRequired => 'Choose the account.';

  @override
  String get captureIssueTransferAccountsRequired =>
      'Choose both accounts of the transfer.';

  @override
  String get captureIssueTransferAccountsSame =>
      'Choose two different accounts.';

  @override
  String get captureIssueAmountRequired => 'Enter the amount.';

  @override
  String get captureIssueAmountInvalid =>
      'Enter an amount above zero, with no more decimals than the currency uses.';

  @override
  String get captureIssueCurrencyRequired => 'Enter the currency.';

  @override
  String get captureIssueCurrencyUnsupported =>
      'This currency isn\'t supported.';

  @override
  String get captureIssueDateRequired => 'Choose the payment date.';

  @override
  String get captureIssueDateMismatch =>
      'The date doesn\'t match the slip. Choose the payment date again.';

  @override
  String get capturePending =>
      'Your confirmation is saved and will finish when your data is available again. It will not be posted twice.';

  @override
  String get backupTitle => 'Encrypted backup';

  @override
  String get backupIntro =>
      'A backup is a copy of all your records, locked with a backup passphrase you choose.';

  @override
  String get backupForgottenWarning =>
      'Nobody, including JaiZakat, can recover a forgotten backup passphrase. Without it the backup can\'t be opened.';

  @override
  String get backupSeparateFromDeviceLock =>
      'The backup passphrase is separate from your fingerprint, face unlock and screen lock.';

  @override
  String get backupKeepCopyElsewhere =>
      'Backups are kept inside JaiZakat on this phone. To be protected if the phone is lost or reset, or if JaiZakat is removed, use “Save or share” to keep a copy somewhere else.';

  @override
  String get backupPolicyRules =>
      'Use 12 to 128 characters: letters, digits, spaces, punctuation or Thai. Don\'t start with \"raw:\" or \"x\'\".';

  @override
  String get backupPassphraseLabel => 'Backup passphrase';

  @override
  String get backupPassphraseConfirmLabel => 'Backup passphrase again';

  @override
  String get backupUnderstand =>
      'I understand a forgotten backup passphrase can\'t be recovered';

  @override
  String backupKeptCount(String count, String max) {
    return '$count of $max backups kept on this phone.';
  }

  @override
  String backupReplaceOldestNotice(String max) {
    return 'Only $max backups are kept. A new backup replaces the oldest one after it is verified.';
  }

  @override
  String get backupReplaceOldest => 'Replace the oldest backup';

  @override
  String get backupCreateAction => 'Create encrypted backup';

  @override
  String get backupStageSnapshot => 'Copying your records…';

  @override
  String get backupStageContainer => 'Encrypting…';

  @override
  String get backupStageVerifying => 'Checking the backup…';

  @override
  String get backupStageDone => 'Finishing…';

  @override
  String get backupCreatedVerified => 'Backup created and verified';

  @override
  String backupCreatedAt(String date) {
    return 'Created $date';
  }

  @override
  String backupCountAccounts(String count) {
    return 'Accounts: $count';
  }

  @override
  String backupCountOperations(String count) {
    return 'Entries: $count';
  }

  @override
  String backupCountRevisions(String count) {
    return 'Entry versions: $count';
  }

  @override
  String backupCountAttachments(String count) {
    return 'Slip images: $count';
  }

  @override
  String backupCountCaptureItems(String count) {
    return 'Inbox slips: $count';
  }

  @override
  String backupCountTemplates(String count) {
    return 'Templates: $count';
  }

  @override
  String backupCountAssessments(String count) {
    return 'Saved estimates: $count';
  }

  @override
  String backupCountPayments(String count) {
    return 'Recorded payments: $count';
  }

  @override
  String get backupShareAction => 'Save or share';

  @override
  String get deliveryNotAvailable =>
      'Save or share isn\'t available on this phone. The backup stays inside JaiZakat.';

  @override
  String get deliveryDelivered => 'The backup was handed over.';

  @override
  String get deliveryCancelled => 'Nothing was saved or shared.';

  @override
  String get deliveryFailed =>
      'Saving or sharing failed. The backup is still kept in JaiZakat.';

  @override
  String get backupIssueTooShort => 'Use at least 12 characters.';

  @override
  String get backupIssueTooLong => 'Use at most 128 characters.';

  @override
  String get backupIssueDisallowedCharacter =>
      'Use only letters, digits, spaces, punctuation or Thai characters, with no emoji or other scripts.';

  @override
  String get backupIssueRawKeySyntax =>
      'A backup passphrase can\'t start with \"raw:\" or \"x\'\".';

  @override
  String get backupIssueConfirmationMismatch => 'The two entries don\'t match.';

  @override
  String get backupOutcomeCancelled =>
      'The backup was cancelled. Nothing was kept.';

  @override
  String backupOutcomeRetentionLimit(String max) {
    return '$max backups are already kept. Choose to replace the oldest one.';
  }

  @override
  String get backupOutcomeStorageUnavailable =>
      'Your records aren\'t available right now, so no backup was made.';

  @override
  String get backupOutcomeStorageFull =>
      'Not enough storage for a backup. Nothing was kept.';

  @override
  String get backupOutcomeIoFailure =>
      'The backup couldn\'t be written. Nothing was kept.';

  @override
  String get backupOutcomeVerificationFailed =>
      'The backup failed its check and was not kept. Try again.';

  @override
  String get restoreBackupTitle => 'Restore from a backup';

  @override
  String get restoreBackupIntro =>
      'Restoring replaces all records on this phone with the backup. Nothing is merged.';

  @override
  String get restoreBackupSources =>
      'Choose a backup kept in JaiZakat on this phone, or import a backup file, for example one saved from another phone.';

  @override
  String get restoreBackupNone => 'No backups are kept on this phone.';

  @override
  String get restoreBackupPassphraseLabel => 'Backup passphrase';

  @override
  String get restoreBackupCheckAction => 'Open backup';

  @override
  String get restoreBackupChecking => 'Checking the backup…';

  @override
  String get restoreBackupSummaryHeading => 'This backup';

  @override
  String restoreBackupAppVersion(String version) {
    return 'Made with app version $version';
  }

  @override
  String restoreBackupSchemaVersion(String version) {
    return 'Data format $version';
  }

  @override
  String restoreBackupUnknownRules(String ids) {
    return 'Saved estimates made under rules this version doesn\'t know ($ids) are restored for viewing only.';
  }

  @override
  String get restoreBackupReplaceWarning =>
      'Your current records on this phone will be replaced by this backup. Nothing is merged.';

  @override
  String get restoreBackupReplaceUnderstand =>
      'I understand my current records will be replaced';

  @override
  String get restoreBackupResetWarning =>
      'Your current records can\'t be read. Restoring removes them and their key, as a reset does.';

  @override
  String get restoreBackupResetUnderstand =>
      'I understand the unreadable records will be removed';

  @override
  String get restoreBackupFirstAction => 'Back up current records first';

  @override
  String get restoreBackupReplaceAction => 'Replace my current records';

  @override
  String get restoreBackupReplacing => 'Restoring… Keep JaiZakat open.';

  @override
  String get restoreBackupCompleted => 'Records restored from the backup.';

  @override
  String get restoreBackupChooseOther => 'Choose another backup';

  @override
  String get restoreOutcomeDamaged =>
      'This file is damaged or is not a JaiZakat backup. Nothing changed.';

  @override
  String get restoreOutcomeWrongPassphrase =>
      'Passphrase incorrect. Nothing changed. You can try again.';

  @override
  String get restoreOutcomeIncompatibleNewer =>
      'Update the app to restore this backup. Nothing changed.';

  @override
  String get restoreOutcomeIncompatibleOlder =>
      'This backup is too old for this version of the app. Nothing changed.';

  @override
  String get restoreOutcomeIncompatibleFormat =>
      'This backup uses a format this version can\'t read. Nothing changed.';

  @override
  String get restoreOutcomeStorageFull =>
      'Not enough storage to restore. Nothing changed.';

  @override
  String get restoreOutcomeIoFailure =>
      'The backup couldn\'t be read or written. Nothing changed.';

  @override
  String get restoreImportFileOption => 'Import a backup file';

  @override
  String get restoreImportFileHint =>
      'Enter its passphrase, then choose the file.';

  @override
  String get restoreImportCancelled => 'No file was chosen. Nothing changed.';

  @override
  String get restoreImportPermissionDenied =>
      'JaiZakat wasn\'t allowed to open that file. Nothing changed.';

  @override
  String get restoreImportUnavailable =>
      'Importing a backup file isn\'t available on this phone. Nothing changed.';

  @override
  String get restoreImportFailed =>
      'The file couldn\'t be opened. Nothing changed.';

  @override
  String get restoreRefusalNotConfirmed => 'Confirm the replacement first.';

  @override
  String get restoreRefusalResetRequired =>
      'Confirm that the unreadable records will be removed.';

  @override
  String get restoreRefusalIdentityConflict =>
      'The records on this phone changed. Open the backup again.';

  @override
  String get restoreRefusalNotReplaceable =>
      'The records on this phone can\'t be replaced right now. Use the reset on the start screen instead.';

  @override
  String get restoreRefusalCancelled =>
      'The restore stopped because JaiZakat was closed or locked. Nothing changed.';

  @override
  String get settingsBackupHeading => 'Backups';

  @override
  String get reportsTitle => 'Reports';

  @override
  String get reportsEntryAction => 'Reports and CSV export';

  @override
  String get reportsIntro =>
      'Reports are built on this phone from your records. Nothing is sent anywhere.';

  @override
  String get reportsSummaryTitle => 'Ledger summary';

  @override
  String get reportsHistoryTitle => 'Transaction history';

  @override
  String get reportsPaymentsTitle => 'Recorded Zakat payments';

  @override
  String get reportsAssessmentsTitle => 'Saved planning estimates';

  @override
  String get reportsAsOfLabel => 'As of';

  @override
  String reportsRecorded(String amount) {
    return 'Recorded: $amount';
  }

  @override
  String reportsSelectedAmount(String amount) {
    return 'Selected: $amount';
  }

  @override
  String get reportsSelectedStale =>
      'Specified amount out of date: the balance changed. Confirm it again.';

  @override
  String reportsLastValuation(String date) {
    return 'Last value recorded for $date';
  }

  @override
  String reportsUndecided(String names) {
    return 'Not decided yet: $names';
  }

  @override
  String get reportsIssuesHeading => 'Needs review';

  @override
  String get reportsDirectionIn => 'In';

  @override
  String get reportsDirectionOut => 'Out';

  @override
  String get reportsDirectionObserved => 'Recorded value';

  @override
  String reportsHistoryMovement(
    String direction,
    String account,
    String amount,
  ) {
    return '$direction: $account, $amount';
  }

  @override
  String reportsHistoryFee(String amount) {
    return 'Fee: $amount';
  }

  @override
  String reportsHistoryCounterpart(String name) {
    return 'Other side: $name';
  }

  @override
  String reportsHistoryShowing(String shown, String total) {
    return 'Showing $shown of $total lines';
  }

  @override
  String get reportsPaymentsNotice =>
      'Payments are listed as you recorded them in Zakat planning. JaiZakat does not work out a remaining balance.';

  @override
  String reportsPaymentTitle(String amount, String date) {
    return '$amount · $date';
  }

  @override
  String get reportsPaymentAlsoSpending =>
      'Also recorded as spending in your ledger, so it is counted once.';

  @override
  String get reportsPaymentExpenseVoided =>
      'The linked ledger expense was voided.';

  @override
  String reportsPaymentLinked(String count) {
    return 'Linked saved estimates: $count';
  }

  @override
  String get reportsPaymentReceipt => 'Receipt attached';

  @override
  String get reportsPaymentNoReceipt => 'No receipt attached';

  @override
  String get reportsPaymentAdvance =>
      'Recorded before its estimate\'s date. Review it in Zakat planning.';

  @override
  String get reportsPaymentsEmpty => 'No recorded payments.';

  @override
  String get reportsBannerTitle => 'Provisional planning output';

  @override
  String get reportsProvisionalLabel =>
      'Provisional planning estimate — not a religious ruling and not a confirmed amount.';

  @override
  String reportsUnapprovedPolicyLabel(String policyId) {
    return 'Policy $policyId: not approved by a qualified Shafi\'i reviewer.';
  }

  @override
  String get reportsBannerReadOnly =>
      'Saved estimates are shown for reading only. Each one shows the policy it was made under.';

  @override
  String reportsAssessmentFor(String date) {
    return 'Saved estimate for $date';
  }

  @override
  String reportsAssessmentPolicy(String policyId) {
    return 'Policy: $policyId';
  }

  @override
  String get reportsPolicyUnknownToBuild =>
      'This build does not include this policy. The estimate is shown for reading only.';

  @override
  String reportsAssessmentProvisionalAmount(String amount) {
    return 'Provisional estimate: $amount';
  }

  @override
  String reportsAssessmentIllustrativeAmount(String amount) {
    return 'Illustrative estimate, needs review: $amount';
  }

  @override
  String get reportsAssessmentNoAmount => 'No estimate amount was produced.';

  @override
  String reportsAssessmentAllocated(String amount) {
    return 'Your allocations: $amount';
  }

  @override
  String reportsAssessmentRemaining(String amount) {
    return 'Remaining after your allocations (provisional): $amount';
  }

  @override
  String get reportsAssessmentRevises => 'Replaces an earlier estimate.';

  @override
  String get reportsAssessmentRevisedLater => 'Replaced by a later estimate.';

  @override
  String reportsAssessmentWithdrawn(String reason) {
    return 'Withdrawn: $reason';
  }

  @override
  String get reportsAssessmentsEmpty => 'No saved estimates.';

  @override
  String get reportsUnavailableChanged =>
      'Your records kept changing while the report was read. Try again.';

  @override
  String get reportsPlanningNotWired =>
      'Available after Zakat planning is installed.';

  @override
  String get reportsPlanningNotInstalled =>
      'Zakat planning has not been set up in these records yet.';

  @override
  String get reportsExportAction => 'Export as CSV';

  @override
  String get reportsExportWarningTitle => 'This file is not encrypted';

  @override
  String get reportsExportWarning =>
      'The CSV file is plain text. Anyone who can open it can read these records. JaiZakat does not keep a copy.';

  @override
  String get reportsExportAcknowledge =>
      'I understand this file is not encrypted';

  @override
  String get reportsExportConfirm => 'Export';

  @override
  String get reportsExportClose => 'Close';

  @override
  String get reportsExportWorking => 'Preparing the file…';

  @override
  String get reportsExportDelivered =>
      'The file was handed over. JaiZakat kept no copy.';

  @override
  String get reportsExportNotAvailable =>
      'Save or share isn\'t available on this phone. No file was written.';

  @override
  String get reportsExportFailed =>
      'Saving or sharing failed. JaiZakat kept no copy.';

  @override
  String get reportsExportNeedsAcknowledgement =>
      'Confirm that you understand the file is not encrypted.';

  @override
  String get reportsExportScope =>
      'Based only on records and choices entered in JaiZakat.';

  @override
  String get dailyAddRecord => 'Add record';

  @override
  String get dailyEntryTitle => 'Add record';

  @override
  String get dailyEntrySpending => 'Spending';

  @override
  String get dailyEntryIncome => 'Income';

  @override
  String get dailyEntryTransfer => 'Transfer';

  @override
  String get dailyEntryAmountLabel => 'Amount';

  @override
  String get dailyEntryAmountHint => 'Type the amount on the keypad';

  @override
  String get dailyEntryCategory => 'Category';

  @override
  String get dailyEntrySuggested => 'Suggested from your earlier record';

  @override
  String get dailyEntryAccount => 'From account';

  @override
  String get dailyEntryAccountIncome => 'To account';

  @override
  String get dailyEntryNote => 'Note (shop or description)';

  @override
  String get dailyEntrySave => 'Save';

  @override
  String get dailyEntrySaved => 'Saved';

  @override
  String get dailyEntryNeedAmount => 'Enter an amount above zero.';

  @override
  String get dailyEntryNeedAccount => 'Choose an account.';

  @override
  String get dailyEntryNoAccounts =>
      'Add a THB account or use Detailed entry for other currencies.';

  @override
  String get dailyEntryFailed =>
      'Not saved. Your entry is still here; try again.';

  @override
  String get dailyKeyBackspace => 'Delete last digit';

  @override
  String get dailyKeyClear => 'Clear amount';

  @override
  String get dailyKeyPlus => 'Plus';

  @override
  String get dailyKeyMinus => 'Minus';

  @override
  String get dailyKeyTimes => 'Times';

  @override
  String get dailyKeyDivide => 'Divided by';

  @override
  String get dailyKeyPoint => 'Decimal point';

  @override
  String get dailyCategoryFood => 'Food';

  @override
  String get dailyCategoryTransport => 'Transport';

  @override
  String get dailyCategoryShopping => 'Shopping';

  @override
  String get dailyCategoryBills => 'Bills';

  @override
  String get dailyCategoryHealth => 'Health';

  @override
  String get dailyCategoryFamily => 'Family';

  @override
  String get dailyCategorySadaqah => 'Sadaqah';

  @override
  String get dailyCategorySalary => 'Salary';

  @override
  String get dailyCategoryOther => 'Other';

  @override
  String get dailyEntryAddTag => 'Add a tag';

  @override
  String dailyTag(String tag) {
    return 'Tag $tag';
  }

  @override
  String dailyRemoveTag(String tag) {
    return 'Remove tag $tag';
  }

  @override
  String get homeActivity => 'Recent activity';

  @override
  String get fullEntry => 'Detailed entry';

  @override
  String get homeTools => 'More tools';

  @override
  String get homeEmptyActivity => 'Your latest records will appear here.';
}
