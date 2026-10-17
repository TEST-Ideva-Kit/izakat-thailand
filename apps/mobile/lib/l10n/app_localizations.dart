import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_th.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('th'),
  ];

  /// Product name shown in the app bar and task switcher.
  ///
  /// In en, this message translates to:
  /// **'iZakat'**
  String get appTitle;

  /// No description provided for @appSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Personal money ledger'**
  String get appSubtitle;

  /// Always-visible prototype disclaimer.
  ///
  /// In en, this message translates to:
  /// **'Prototype for synthetic test data only. Do not enter real financial information.'**
  String get prototypeNotice;

  /// Scope disclaimer. Must not mention or imply any obligation status.
  ///
  /// In en, this message translates to:
  /// **'This prototype only records money you enter. It does not calculate zakat and does not decide what is zakatable.'**
  String get noCalculationNotice;

  /// No description provided for @localStorageNotice.
  ///
  /// In en, this message translates to:
  /// **'Your records stay on this device, encrypted, and work offline. No registration or account is needed.'**
  String get localStorageNotice;

  /// No description provided for @languageMenuTooltip.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageMenuTooltip;

  /// No description provided for @languageSystem.
  ///
  /// In en, this message translates to:
  /// **'Device language'**
  String get languageSystem;

  /// No description provided for @languageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @languageThai.
  ///
  /// In en, this message translates to:
  /// **'ไทย'**
  String get languageThai;

  /// No description provided for @aboutTooltip.
  ///
  /// In en, this message translates to:
  /// **'About this prototype'**
  String get aboutTooltip;

  /// No description provided for @aboutTitle.
  ///
  /// In en, this message translates to:
  /// **'About this prototype'**
  String get aboutTitle;

  /// No description provided for @aboutStorageHeading.
  ///
  /// In en, this message translates to:
  /// **'Local storage'**
  String get aboutStorageHeading;

  /// No description provided for @aboutScopeHeading.
  ///
  /// In en, this message translates to:
  /// **'What this prototype does'**
  String get aboutScopeHeading;

  /// No description provided for @statusOpening.
  ///
  /// In en, this message translates to:
  /// **'Opening your local data…'**
  String get statusOpening;

  /// No description provided for @statusCreating.
  ///
  /// In en, this message translates to:
  /// **'Creating your encrypted local ledger…'**
  String get statusCreating;

  /// No description provided for @statusResuming.
  ///
  /// In en, this message translates to:
  /// **'Resuming setup…'**
  String get statusResuming;

  /// No description provided for @statusRecovering.
  ///
  /// In en, this message translates to:
  /// **'Working on your local data…'**
  String get statusRecovering;

  /// No description provided for @closedTitle.
  ///
  /// In en, this message translates to:
  /// **'Your data is closed'**
  String get closedTitle;

  /// No description provided for @closedBody.
  ///
  /// In en, this message translates to:
  /// **'Your data was closed to protect it. Reopen it when you are ready.'**
  String get closedBody;

  /// No description provided for @reopenAction.
  ///
  /// In en, this message translates to:
  /// **'Reopen'**
  String get reopenAction;

  /// No description provided for @welcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome'**
  String get welcomeTitle;

  /// No description provided for @welcomeBody.
  ///
  /// In en, this message translates to:
  /// **'Start a new encrypted ledger on this device. Nothing is stored until you choose to start.'**
  String get welcomeBody;

  /// No description provided for @createDatasetAction.
  ///
  /// In en, this message translates to:
  /// **'Start a new local ledger'**
  String get createDatasetAction;

  /// No description provided for @unavailableTitle.
  ///
  /// In en, this message translates to:
  /// **'Your data can\'t be opened right now'**
  String get unavailableTitle;

  /// No description provided for @unavailablePreserved.
  ///
  /// In en, this message translates to:
  /// **'Your existing data has not been deleted or replaced.'**
  String get unavailablePreserved;

  /// No description provided for @unavailableAssistance.
  ///
  /// In en, this message translates to:
  /// **'The app can\'t confirm which data this is, so it won\'t delete anything here. Your files are kept.'**
  String get unavailableAssistance;

  /// No description provided for @retryAction.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get retryAction;

  /// No description provided for @resumeSetupAction.
  ///
  /// In en, this message translates to:
  /// **'Resume setup'**
  String get resumeSetupAction;

  /// No description provided for @resetAction.
  ///
  /// In en, this message translates to:
  /// **'Delete local data and start over'**
  String get resetAction;

  /// No description provided for @resetConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete local data?'**
  String get resetConfirmTitle;

  /// No description provided for @resetConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'This permanently removes the encrypted ledger and its key from this device. It can\'t be undone. A new ledger is created only if you choose to start one afterwards.'**
  String get resetConfirmBody;

  /// Confirmation for removing leftover keys. The count is a key count, not money.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{This removes 1 leftover encryption key from this device. No ledger data is opened.} other{This removes {count} leftover encryption keys from this device. No ledger data is opened.}}'**
  String orphanKeysConfirmBody(int count);

  /// No description provided for @removeKeysAction.
  ///
  /// In en, this message translates to:
  /// **'Remove leftover keys'**
  String get removeKeysAction;

  /// No description provided for @deletionPendingTitle.
  ///
  /// In en, this message translates to:
  /// **'Deletion not finished'**
  String get deletionPendingTitle;

  /// No description provided for @deletionPendingBody.
  ///
  /// In en, this message translates to:
  /// **'A deletion of local data that you confirmed was interrupted. It must finish before the app can be used.'**
  String get deletionPendingBody;

  /// No description provided for @finishDeletionAction.
  ///
  /// In en, this message translates to:
  /// **'Finish deleting'**
  String get finishDeletionAction;

  /// No description provided for @finishDeletionConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'Finish removing the local data you chose to delete? It can\'t be undone.'**
  String get finishDeletionConfirmBody;

  /// No description provided for @cancelAction.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancelAction;

  /// No description provided for @confirmDeleteAction.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get confirmDeleteAction;

  /// No description provided for @actionFailed.
  ///
  /// In en, this message translates to:
  /// **'That action couldn\'t be completed. Try again.'**
  String get actionFailed;

  /// No description provided for @privacyCoverLabel.
  ///
  /// In en, this message translates to:
  /// **'Content hidden while the app is in the background'**
  String get privacyCoverLabel;

  /// No description provided for @foregroundFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t reopen safely'**
  String get foregroundFailedTitle;

  /// No description provided for @foregroundFailedBody.
  ///
  /// In en, this message translates to:
  /// **'Your content stays hidden until your data can be checked again.'**
  String get foregroundFailedBody;

  /// No description provided for @showRecoveryAction.
  ///
  /// In en, this message translates to:
  /// **'Show recovery options'**
  String get showRecoveryAction;

  /// No description provided for @startupFailedBody.
  ///
  /// In en, this message translates to:
  /// **'Local storage couldn\'t be reached. Close and reopen the app. Nothing was created or deleted.'**
  String get startupFailedBody;

  /// No description provided for @deletionOutcomeComplete.
  ///
  /// In en, this message translates to:
  /// **'Local data was deleted.'**
  String get deletionOutcomeComplete;

  /// No description provided for @deletionOutcomePending.
  ///
  /// In en, this message translates to:
  /// **'Deletion isn\'t finished yet. Try again.'**
  String get deletionOutcomePending;

  /// No description provided for @deletionOutcomeConflict.
  ///
  /// In en, this message translates to:
  /// **'Nothing was deleted because the data didn\'t match what you confirmed.'**
  String get deletionOutcomeConflict;

  /// No description provided for @deletionOutcomeStorageUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Storage couldn\'t be read. Nothing was deleted.'**
  String get deletionOutcomeStorageUnavailable;

  /// No description provided for @reasonMarkerInvalid.
  ///
  /// In en, this message translates to:
  /// **'The record that identifies your local data is unreadable or unrecognized.'**
  String get reasonMarkerInvalid;

  /// No description provided for @reasonOrphanDatabase.
  ///
  /// In en, this message translates to:
  /// **'Ledger files were found without the record that identifies them.'**
  String get reasonOrphanDatabase;

  /// No description provided for @reasonOrphanKey.
  ///
  /// In en, this message translates to:
  /// **'Leftover encryption keys were found without any ledger data.'**
  String get reasonOrphanKey;

  /// No description provided for @reasonInterruptedInitialization.
  ///
  /// In en, this message translates to:
  /// **'Setting up your ledger was interrupted before it finished.'**
  String get reasonInterruptedInitialization;

  /// No description provided for @reasonDatabaseMissing.
  ///
  /// In en, this message translates to:
  /// **'The ledger file is missing.'**
  String get reasonDatabaseMissing;

  /// No description provided for @reasonDeletionPending.
  ///
  /// In en, this message translates to:
  /// **'A confirmed deletion was interrupted.'**
  String get reasonDeletionPending;

  /// No description provided for @reasonKeyAbsent.
  ///
  /// In en, this message translates to:
  /// **'The encryption key for your ledger is missing.'**
  String get reasonKeyAbsent;

  /// No description provided for @reasonKeyLocked.
  ///
  /// In en, this message translates to:
  /// **'Secure storage is locked. Unlock your device, then try again.'**
  String get reasonKeyLocked;

  /// No description provided for @reasonKeyCorrupt.
  ///
  /// In en, this message translates to:
  /// **'The encryption key for your ledger is damaged.'**
  String get reasonKeyCorrupt;

  /// No description provided for @reasonKeyStoreFailure.
  ///
  /// In en, this message translates to:
  /// **'Secure storage couldn\'t be read.'**
  String get reasonKeyStoreFailure;

  /// No description provided for @reasonCipherUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Encryption isn\'t available in this app build or on this device.'**
  String get reasonCipherUnavailable;

  /// No description provided for @reasonDecryptionFailed.
  ///
  /// In en, this message translates to:
  /// **'The ledger couldn\'t be decrypted with the stored key.'**
  String get reasonDecryptionFailed;

  /// No description provided for @reasonDatabaseCorrupt.
  ///
  /// In en, this message translates to:
  /// **'The ledger file is damaged.'**
  String get reasonDatabaseCorrupt;

  /// No description provided for @reasonIoFailure.
  ///
  /// In en, this message translates to:
  /// **'Device storage couldn\'t be read.'**
  String get reasonIoFailure;

  /// No description provided for @reasonAlreadyOpen.
  ///
  /// In en, this message translates to:
  /// **'The ledger is already open in the app.'**
  String get reasonAlreadyOpen;

  /// No description provided for @reasonUnknown.
  ///
  /// In en, this message translates to:
  /// **'The ledger couldn\'t be opened.'**
  String get reasonUnknown;

  /// No description provided for @schemaReady.
  ///
  /// In en, this message translates to:
  /// **'The ledger is ready.'**
  String get schemaReady;

  /// No description provided for @schemaTooNew.
  ///
  /// In en, this message translates to:
  /// **'This ledger was saved by a newer version of the app. Update the app, then try again.'**
  String get schemaTooNew;

  /// No description provided for @schemaMigrationFailed.
  ///
  /// In en, this message translates to:
  /// **'Updating the ledger format failed. The previous format was kept.'**
  String get schemaMigrationFailed;

  /// No description provided for @schemaUnknown.
  ///
  /// In en, this message translates to:
  /// **'The ledger file isn\'t in a recognized format.'**
  String get schemaUnknown;

  /// No description provided for @schemaIdentityMismatch.
  ///
  /// In en, this message translates to:
  /// **'The ledger file belongs to a different local dataset.'**
  String get schemaIdentityMismatch;

  /// No description provided for @schemaIntegrityFailure.
  ///
  /// In en, this message translates to:
  /// **'The ledger failed its integrity check.'**
  String get schemaIntegrityFailure;

  /// No description provided for @schemaIoFailure.
  ///
  /// In en, this message translates to:
  /// **'The ledger file couldn\'t be read or written.'**
  String get schemaIoFailure;

  /// No description provided for @conflictStaleRevision.
  ///
  /// In en, this message translates to:
  /// **'Something changed since you opened this. Review the latest records and try again.'**
  String get conflictStaleRevision;

  /// No description provided for @conflictCommandIdReused.
  ///
  /// In en, this message translates to:
  /// **'This request was already used for a different change. Start the change again.'**
  String get conflictCommandIdReused;

  /// No description provided for @issueAmbiguousDate.
  ///
  /// In en, this message translates to:
  /// **'The date could be read more than one way. Choose the intended date.'**
  String get issueAmbiguousDate;

  /// No description provided for @issueFutureDate.
  ///
  /// In en, this message translates to:
  /// **'This date is in the future, so it stays a draft.'**
  String get issueFutureDate;

  /// No description provided for @issueUnknownBalance.
  ///
  /// In en, this message translates to:
  /// **'The balance is unknown.'**
  String get issueUnknownBalance;

  /// No description provided for @issueMissingSelection.
  ///
  /// In en, this message translates to:
  /// **'No inclusion choice has been made.'**
  String get issueMissingSelection;

  /// No description provided for @issueUndecidedSelection.
  ///
  /// In en, this message translates to:
  /// **'Inclusion is still undecided.'**
  String get issueUndecidedSelection;

  /// No description provided for @issueStaleSelection.
  ///
  /// In en, this message translates to:
  /// **'The chosen amount is out of date because the balance changed. Confirm it again.'**
  String get issueStaleSelection;

  /// No description provided for @issueConflictingSelection.
  ///
  /// In en, this message translates to:
  /// **'More than one inclusion choice applies.'**
  String get issueConflictingSelection;

  /// No description provided for @issueMissingFx.
  ///
  /// In en, this message translates to:
  /// **'An exchange rate for this date is missing.'**
  String get issueMissingFx;

  /// No description provided for @issueConflictingFx.
  ///
  /// In en, this message translates to:
  /// **'Exchange rates for this date conflict.'**
  String get issueConflictingFx;

  /// No description provided for @issueConflictingMembership.
  ///
  /// In en, this message translates to:
  /// **'An account belongs to more than one portfolio group.'**
  String get issueConflictingMembership;

  /// No description provided for @issueRepresentationNotChosen.
  ///
  /// In en, this message translates to:
  /// **'Choose whether to count the portfolio total or its holdings.'**
  String get issueRepresentationNotChosen;

  /// No description provided for @issueRepresentationSwitchUnreconciled.
  ///
  /// In en, this message translates to:
  /// **'Switching how the portfolio is counted needs a reconciliation first.'**
  String get issueRepresentationSwitchUnreconciled;

  /// No description provided for @issueRepresentationCurrencyMismatch.
  ///
  /// In en, this message translates to:
  /// **'The portfolio and its holdings use different currencies.'**
  String get issueRepresentationCurrencyMismatch;

  /// No description provided for @issueConflictingRepresentation.
  ///
  /// In en, this message translates to:
  /// **'More than one way of counting the portfolio is active.'**
  String get issueConflictingRepresentation;

  /// No description provided for @issueInactiveRepresentation.
  ///
  /// In en, this message translates to:
  /// **'This view of the portfolio isn\'t the active one.'**
  String get issueInactiveRepresentation;

  /// No description provided for @issueCashFlowClassificationPending.
  ///
  /// In en, this message translates to:
  /// **'Choose whether this money is income, spending or neither.'**
  String get issueCashFlowClassificationPending;

  /// No description provided for @issueAmountOverflow.
  ///
  /// In en, this message translates to:
  /// **'The amount is too large to record.'**
  String get issueAmountOverflow;

  /// No description provided for @issueIncompleteTransfer.
  ///
  /// In en, this message translates to:
  /// **'A transfer involves an account that isn\'t tracked, so totals are incomplete.'**
  String get issueIncompleteTransfer;

  /// No description provided for @issueTransferResolutionPending.
  ///
  /// In en, this message translates to:
  /// **'Linking the transfer needs an opening value or a balance check first.'**
  String get issueTransferResolutionPending;

  /// No description provided for @issueRebaseConfirmationRequired.
  ///
  /// In en, this message translates to:
  /// **'The linked account\'s opening value may already include this transfer. Confirm it.'**
  String get issueRebaseConfirmationRequired;

  /// No description provided for @issueNegativeBalance.
  ///
  /// In en, this message translates to:
  /// **'This change would leave a negative balance.'**
  String get issueNegativeBalance;

  /// No description provided for @issueChronologyUncertain.
  ///
  /// In en, this message translates to:
  /// **'This depends on the order of same-day records. Review the order.'**
  String get issueChronologyUncertain;

  /// No description provided for @issueUnresolvedCoverage.
  ///
  /// In en, this message translates to:
  /// **'Some same-day records aren\'t marked as included in this balance check or not.'**
  String get issueUnresolvedCoverage;

  /// No description provided for @issueCoverageCycle.
  ///
  /// In en, this message translates to:
  /// **'The before and after choices for these records contradict each other.'**
  String get issueCoverageCycle;

  /// No description provided for @issueCoverageContradiction.
  ///
  /// In en, this message translates to:
  /// **'The before and after choices contradict the recorded dates or times.'**
  String get issueCoverageContradiction;

  /// No description provided for @issueFeeConfirmationRequired.
  ///
  /// In en, this message translates to:
  /// **'Confirm the fee to work out the amount before fees.'**
  String get issueFeeConfirmationRequired;

  /// No description provided for @issueMissingRemovedValue.
  ///
  /// In en, this message translates to:
  /// **'Enter the recorded value of the part that was sold.'**
  String get issueMissingRemovedValue;

  /// No description provided for @issueDependentRecords.
  ///
  /// In en, this message translates to:
  /// **'Linked refunds or reversals would no longer fit the original record.'**
  String get issueDependentRecords;

  /// No description provided for @issueBeforeOpening.
  ///
  /// In en, this message translates to:
  /// **'This record is dated before the account\'s opening value.'**
  String get issueBeforeOpening;

  /// No description provided for @issueConflictingOpening.
  ///
  /// In en, this message translates to:
  /// **'The account has more than one opening value.'**
  String get issueConflictingOpening;

  /// No description provided for @fieldRequired.
  ///
  /// In en, this message translates to:
  /// **'This field is required.'**
  String get fieldRequired;

  /// No description provided for @fieldInvalidFormat.
  ///
  /// In en, this message translates to:
  /// **'The format isn\'t valid.'**
  String get fieldInvalidFormat;

  /// No description provided for @fieldInvalidDate.
  ///
  /// In en, this message translates to:
  /// **'This isn\'t a valid date.'**
  String get fieldInvalidDate;

  /// No description provided for @fieldInvalidStableId.
  ///
  /// In en, this message translates to:
  /// **'The record reference isn\'t valid.'**
  String get fieldInvalidStableId;

  /// No description provided for @fieldExcessPrecision.
  ///
  /// In en, this message translates to:
  /// **'Too many decimal places for this currency.'**
  String get fieldExcessPrecision;

  /// No description provided for @fieldOverflow.
  ///
  /// In en, this message translates to:
  /// **'The amount is too large.'**
  String get fieldOverflow;

  /// No description provided for @fieldCurrencyMismatch.
  ///
  /// In en, this message translates to:
  /// **'The currency doesn\'t match.'**
  String get fieldCurrencyMismatch;

  /// No description provided for @fieldUnsupportedCurrency.
  ///
  /// In en, this message translates to:
  /// **'This currency isn\'t supported.'**
  String get fieldUnsupportedCurrency;

  /// No description provided for @fieldUnsupportedAccountType.
  ///
  /// In en, this message translates to:
  /// **'This account type isn\'t supported.'**
  String get fieldUnsupportedAccountType;

  /// No description provided for @fieldNotAllowedForAccountType.
  ///
  /// In en, this message translates to:
  /// **'This isn\'t allowed for this account type.'**
  String get fieldNotAllowedForAccountType;

  /// No description provided for @fieldCurrencyImmutable.
  ///
  /// In en, this message translates to:
  /// **'An account\'s currency can\'t be changed after posting.'**
  String get fieldCurrencyImmutable;

  /// No description provided for @fieldMustBePositive.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount greater than zero.'**
  String get fieldMustBePositive;

  /// No description provided for @fieldMustBeNonNegative.
  ///
  /// In en, this message translates to:
  /// **'The amount can\'t be negative.'**
  String get fieldMustBeNonNegative;

  /// No description provided for @fieldExceedsOwnedBalance.
  ///
  /// In en, this message translates to:
  /// **'The amount is more than the part you own.'**
  String get fieldExceedsOwnedBalance;

  /// No description provided for @fieldNotAllowedForMode.
  ///
  /// In en, this message translates to:
  /// **'This isn\'t allowed for the chosen inclusion option.'**
  String get fieldNotAllowedForMode;

  /// No description provided for @fieldInvalidShare.
  ///
  /// In en, this message translates to:
  /// **'The ownership share isn\'t valid.'**
  String get fieldInvalidShare;

  /// No description provided for @fieldUnknownBalance.
  ///
  /// In en, this message translates to:
  /// **'The balance is unknown.'**
  String get fieldUnknownBalance;

  /// No description provided for @fieldNoChange.
  ///
  /// In en, this message translates to:
  /// **'Nothing was changed.'**
  String get fieldNoChange;

  /// No description provided for @fieldInvalidGroup.
  ///
  /// In en, this message translates to:
  /// **'The portfolio group isn\'t valid.'**
  String get fieldInvalidGroup;

  /// No description provided for @fieldInvalidAdjustment.
  ///
  /// In en, this message translates to:
  /// **'The adjustment isn\'t valid.'**
  String get fieldInvalidAdjustment;

  /// No description provided for @fieldUnknownAccount.
  ///
  /// In en, this message translates to:
  /// **'The account wasn\'t found.'**
  String get fieldUnknownAccount;

  /// No description provided for @fieldInvalidLink.
  ///
  /// In en, this message translates to:
  /// **'The linked record isn\'t valid.'**
  String get fieldInvalidLink;

  /// No description provided for @fieldExceedsRemaining.
  ///
  /// In en, this message translates to:
  /// **'The amount is more than what remains.'**
  String get fieldExceedsRemaining;

  /// No description provided for @fieldBeforeOriginal.
  ///
  /// In en, this message translates to:
  /// **'The date is before the original record.'**
  String get fieldBeforeOriginal;

  /// No description provided for @fieldInvalidRecurrence.
  ///
  /// In en, this message translates to:
  /// **'The repeat setting isn\'t valid.'**
  String get fieldInvalidRecurrence;

  /// No description provided for @fieldSameAccount.
  ///
  /// In en, this message translates to:
  /// **'Choose two different accounts.'**
  String get fieldSameAccount;

  /// No description provided for @fieldPrincipalMismatch.
  ///
  /// In en, this message translates to:
  /// **'The amounts don\'t add up to the principal.'**
  String get fieldPrincipalMismatch;

  /// No description provided for @fieldInvalidEndpoint.
  ///
  /// In en, this message translates to:
  /// **'The account for this side of the transfer isn\'t valid.'**
  String get fieldInvalidEndpoint;

  /// No description provided for @fieldDoesNotMatchLedger.
  ///
  /// In en, this message translates to:
  /// **'This doesn\'t match the ledger.'**
  String get fieldDoesNotMatchLedger;

  /// No description provided for @fieldAlreadyVoided.
  ///
  /// In en, this message translates to:
  /// **'This record was already voided.'**
  String get fieldAlreadyVoided;

  /// No description provided for @fieldOpeningExists.
  ///
  /// In en, this message translates to:
  /// **'The account already has an opening value. Use an ownership adjustment or a balance check instead.'**
  String get fieldOpeningExists;

  /// No description provided for @accountTypeCash.
  ///
  /// In en, this message translates to:
  /// **'Cash'**
  String get accountTypeCash;

  /// No description provided for @accountTypeBank.
  ///
  /// In en, this message translates to:
  /// **'Bank account'**
  String get accountTypeBank;

  /// No description provided for @accountTypeEWallet.
  ///
  /// In en, this message translates to:
  /// **'E-wallet (spendable money)'**
  String get accountTypeEWallet;

  /// No description provided for @accountTypeInvestment.
  ///
  /// In en, this message translates to:
  /// **'Investment'**
  String get accountTypeInvestment;

  /// No description provided for @selectionModeFull.
  ///
  /// In en, this message translates to:
  /// **'Full balance'**
  String get selectionModeFull;

  /// No description provided for @selectionModeSpecified.
  ///
  /// In en, this message translates to:
  /// **'A specified amount'**
  String get selectionModeSpecified;

  /// No description provided for @selectionModeExcluded.
  ///
  /// In en, this message translates to:
  /// **'Exclude'**
  String get selectionModeExcluded;

  /// No description provided for @selectionModeUndecided.
  ///
  /// In en, this message translates to:
  /// **'Not decided yet'**
  String get selectionModeUndecided;

  /// No description provided for @selectionStatusFull.
  ///
  /// In en, this message translates to:
  /// **'Full balance: {amount}'**
  String selectionStatusFull(String amount);

  /// No description provided for @selectionStatusSpecified.
  ///
  /// In en, this message translates to:
  /// **'Specified amount: {amount}'**
  String selectionStatusSpecified(String amount);

  /// No description provided for @selectionStatusExcluded.
  ///
  /// In en, this message translates to:
  /// **'Excluded by your choice'**
  String get selectionStatusExcluded;

  /// No description provided for @selectionStatusUndecided.
  ///
  /// In en, this message translates to:
  /// **'Not decided yet'**
  String get selectionStatusUndecided;

  /// No description provided for @selectionStatusStale.
  ///
  /// In en, this message translates to:
  /// **'Out of date: the balance changed since you chose {amount}. Confirm it again.'**
  String selectionStatusStale(String amount);

  /// No description provided for @selectionStatusUnknownBalance.
  ///
  /// In en, this message translates to:
  /// **'Chosen, but the balance is unknown'**
  String get selectionStatusUnknownBalance;

  /// No description provided for @selectionStatusNone.
  ///
  /// In en, this message translates to:
  /// **'No choice made yet'**
  String get selectionStatusNone;

  /// No description provided for @selectionStatusConflicting.
  ///
  /// In en, this message translates to:
  /// **'Conflicting choices on the same date. Review them.'**
  String get selectionStatusConflicting;

  /// No description provided for @balanceUnknownNoOpening.
  ///
  /// In en, this message translates to:
  /// **'Unknown: no opening value yet'**
  String get balanceUnknownNoOpening;

  /// No description provided for @balanceUnknownOverflow.
  ///
  /// In en, this message translates to:
  /// **'Unknown: the amount is too large'**
  String get balanceUnknownOverflow;

  /// No description provided for @balanceUnknownCurrency.
  ///
  /// In en, this message translates to:
  /// **'Unknown: currencies don\'t match'**
  String get balanceUnknownCurrency;

  /// No description provided for @balanceUnknownCoverage.
  ///
  /// In en, this message translates to:
  /// **'Unknown: the order of same-day records needs review'**
  String get balanceUnknownCoverage;

  /// No description provided for @balanceUnknownConflictingOpening.
  ///
  /// In en, this message translates to:
  /// **'Unknown: more than one opening value'**
  String get balanceUnknownConflictingOpening;

  /// No description provided for @ownedBalanceText.
  ///
  /// In en, this message translates to:
  /// **'Owned: {balance}'**
  String ownedBalanceText(String balance);

  /// No description provided for @ownedBalanceOn.
  ///
  /// In en, this message translates to:
  /// **'Owned balance on {date}: {balance}'**
  String ownedBalanceOn(String date, String balance);

  /// No description provided for @issueForSubject.
  ///
  /// In en, this message translates to:
  /// **'{subject}: {issue}'**
  String issueForSubject(String subject, String issue);

  /// No description provided for @loading.
  ///
  /// In en, this message translates to:
  /// **'Loading…'**
  String get loading;

  /// No description provided for @storageReadFailed.
  ///
  /// In en, this message translates to:
  /// **'Your data can\'t be read right now. Nothing is shown as zero.'**
  String get storageReadFailed;

  /// No description provided for @commandStorageUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save because your data isn\'t available right now. Nothing was changed.'**
  String get commandStorageUnavailable;

  /// No description provided for @changeDateAction.
  ///
  /// In en, this message translates to:
  /// **'change date'**
  String get changeDateAction;

  /// No description provided for @setupTitle.
  ///
  /// In en, this message translates to:
  /// **'Your accounts'**
  String get setupTitle;

  /// No description provided for @setupAccountsHeading.
  ///
  /// In en, this message translates to:
  /// **'Accounts'**
  String get setupAccountsHeading;

  /// No description provided for @setupEmpty.
  ///
  /// In en, this message translates to:
  /// **'No accounts yet.'**
  String get setupEmpty;

  /// No description provided for @setupNoVerification.
  ///
  /// In en, this message translates to:
  /// **'The app never connects to or checks your bank, fund or broker. Account names, kinds and tickers are your own descriptions.'**
  String get setupNoVerification;

  /// No description provided for @addAccountAction.
  ///
  /// In en, this message translates to:
  /// **'Add account'**
  String get addAccountAction;

  /// No description provided for @investmentDescription.
  ///
  /// In en, this message translates to:
  /// **'{details} (your description, not verified)'**
  String investmentDescription(String details);

  /// No description provided for @accountScreenTitle.
  ///
  /// In en, this message translates to:
  /// **'New account'**
  String get accountScreenTitle;

  /// No description provided for @accountNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Account name'**
  String get accountNameLabel;

  /// No description provided for @accountTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'Account type'**
  String get accountTypeLabel;

  /// No description provided for @currencyLabel.
  ///
  /// In en, this message translates to:
  /// **'Currency'**
  String get currencyLabel;

  /// No description provided for @investmentSubtypeLabel.
  ///
  /// In en, this message translates to:
  /// **'Kind (optional, for example a retirement fund)'**
  String get investmentSubtypeLabel;

  /// No description provided for @tickerLabel.
  ///
  /// In en, this message translates to:
  /// **'Ticker or code (optional)'**
  String get tickerLabel;

  /// No description provided for @investmentDetailsNote.
  ///
  /// In en, this message translates to:
  /// **'Description only. The app does not verify holdings, prices or tickers.'**
  String get investmentDetailsNote;

  /// No description provided for @openingHeading.
  ///
  /// In en, this message translates to:
  /// **'Amount you own'**
  String get openingHeading;

  /// No description provided for @openingAmountLabel.
  ///
  /// In en, this message translates to:
  /// **'Owned amount'**
  String get openingAmountLabel;

  /// No description provided for @openingDateLabel.
  ///
  /// In en, this message translates to:
  /// **'Value as of'**
  String get openingDateLabel;

  /// No description provided for @sharedAccountLabel.
  ///
  /// In en, this message translates to:
  /// **'Shared account: work out my share'**
  String get sharedAccountLabel;

  /// No description provided for @wholeValueLabel.
  ///
  /// In en, this message translates to:
  /// **'Whole account value'**
  String get wholeValueLabel;

  /// No description provided for @ownershipShareLabel.
  ///
  /// In en, this message translates to:
  /// **'Your share'**
  String get ownershipShareLabel;

  /// No description provided for @derivedOwnedText.
  ///
  /// In en, this message translates to:
  /// **'Your owned amount: {amount}'**
  String derivedOwnedText(String amount);

  /// No description provided for @derivedRoundedText.
  ///
  /// In en, this message translates to:
  /// **'Rounded once to the currency\'s smallest unit.'**
  String get derivedRoundedText;

  /// No description provided for @confirmOwnedLabel.
  ///
  /// In en, this message translates to:
  /// **'I confirm my owned amount is {amount}'**
  String confirmOwnedLabel(String amount);

  /// No description provided for @confirmOwnedRequired.
  ///
  /// In en, this message translates to:
  /// **'Confirm your owned amount first.'**
  String get confirmOwnedRequired;

  /// No description provided for @selectionHeading.
  ///
  /// In en, this message translates to:
  /// **'Include in your selected amounts?'**
  String get selectionHeading;

  /// No description provided for @selectionExplanation.
  ///
  /// In en, this message translates to:
  /// **'This is your own choice. It is not a ruling on what is zakatable.'**
  String get selectionExplanation;

  /// No description provided for @selectionRequired.
  ///
  /// In en, this message translates to:
  /// **'Choose one option.'**
  String get selectionRequired;

  /// No description provided for @specifiedAmountLabel.
  ///
  /// In en, this message translates to:
  /// **'Specified amount'**
  String get specifiedAmountLabel;

  /// No description provided for @specifiedBoundsHint.
  ///
  /// In en, this message translates to:
  /// **'From 0 up to {amount}'**
  String specifiedBoundsHint(String amount);

  /// No description provided for @rationaleLabel.
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get rationaleLabel;

  /// No description provided for @saveAccountAction.
  ///
  /// In en, this message translates to:
  /// **'Save account'**
  String get saveAccountAction;

  /// No description provided for @accountPartiallySaved.
  ///
  /// In en, this message translates to:
  /// **'The account was saved, but not all of its details. Fix the marked fields and save again.'**
  String get accountPartiallySaved;

  /// No description provided for @selectionEditorTitle.
  ///
  /// In en, this message translates to:
  /// **'Choice for {account}'**
  String selectionEditorTitle(String account);

  /// No description provided for @currentSelectionLabel.
  ///
  /// In en, this message translates to:
  /// **'Current choice: {status}'**
  String currentSelectionLabel(String status);

  /// No description provided for @selectionDateLabel.
  ///
  /// In en, this message translates to:
  /// **'Choice applies from'**
  String get selectionDateLabel;

  /// No description provided for @saveSelectionAction.
  ///
  /// In en, this message translates to:
  /// **'Save choice'**
  String get saveSelectionAction;

  /// No description provided for @overviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get overviewTitle;

  /// No description provided for @overviewAsOf.
  ///
  /// In en, this message translates to:
  /// **'As of {date}'**
  String overviewAsOf(String date);

  /// No description provided for @overviewUpdating.
  ///
  /// In en, this message translates to:
  /// **'Updating after your latest change. The figures shown are from before it.'**
  String get overviewUpdating;

  /// No description provided for @overviewFiguresNotConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Could not refresh. These are the last figures read and may be out of date; they are not confirmed complete.'**
  String get overviewFiguresNotConfirmed;

  /// No description provided for @entrySavedAnnouncement.
  ///
  /// In en, this message translates to:
  /// **'Entry saved.'**
  String get entrySavedAnnouncement;

  /// No description provided for @formCheckFields.
  ///
  /// In en, this message translates to:
  /// **'Not saved. Check the fields marked with an error.'**
  String get formCheckFields;

  /// No description provided for @wealthHeading.
  ///
  /// In en, this message translates to:
  /// **'Recorded wealth'**
  String get wealthHeading;

  /// No description provided for @wealthComplete.
  ///
  /// In en, this message translates to:
  /// **'All counted balances are known.'**
  String get wealthComplete;

  /// No description provided for @wealthIncomplete.
  ///
  /// In en, this message translates to:
  /// **'Incomplete: only known amounts are shown. Unknown amounts are not counted as zero.'**
  String get wealthIncomplete;

  /// No description provided for @wealthNoAccounts.
  ///
  /// In en, this message translates to:
  /// **'No accounts yet.'**
  String get wealthNoAccounts;

  /// No description provided for @noAmountKnown.
  ///
  /// In en, this message translates to:
  /// **'No amount known yet'**
  String get noAmountKnown;

  /// No description provided for @reportingTotal.
  ///
  /// In en, this message translates to:
  /// **'Total in {currency}: {amount}, using your exchange rates dated {date}'**
  String reportingTotal(String currency, String amount, String date);

  /// No description provided for @reportingIncomplete.
  ///
  /// In en, this message translates to:
  /// **'Can\'t total in {currency}: no exchange rate dated {date} for {codes}. Each currency is shown separately.'**
  String reportingIncomplete(String currency, String date, String codes);

  /// No description provided for @reportingOverflow.
  ///
  /// In en, this message translates to:
  /// **'The converted total is too large to show.'**
  String get reportingOverflow;

  /// No description provided for @selectedHeading.
  ///
  /// In en, this message translates to:
  /// **'Selected amounts'**
  String get selectedHeading;

  /// No description provided for @selectedLabel.
  ///
  /// In en, this message translates to:
  /// **'Based on the assets and amounts you selected.'**
  String get selectedLabel;

  /// No description provided for @selectedSubtotalLabel.
  ///
  /// In en, this message translates to:
  /// **'Selected subtotal'**
  String get selectedSubtotalLabel;

  /// No description provided for @selectedKnownSubtotalLabel.
  ///
  /// In en, this message translates to:
  /// **'Known selected subtotal (incomplete)'**
  String get selectedKnownSubtotalLabel;

  /// No description provided for @selectedComplete.
  ///
  /// In en, this message translates to:
  /// **'Every counted account has a current choice.'**
  String get selectedComplete;

  /// No description provided for @selectedIncomplete.
  ///
  /// In en, this message translates to:
  /// **'Incomplete: these need your choice or review.'**
  String get selectedIncomplete;

  /// No description provided for @excludedByChoice.
  ///
  /// In en, this message translates to:
  /// **'Excluded by your choice (not an exemption ruling): {names}'**
  String excludedByChoice(String names);

  /// No description provided for @accountsHeading.
  ///
  /// In en, this message translates to:
  /// **'Accounts'**
  String get accountsHeading;

  /// No description provided for @countedText.
  ///
  /// In en, this message translates to:
  /// **'Counted'**
  String get countedText;

  /// No description provided for @alternativeText.
  ///
  /// In en, this message translates to:
  /// **'Alternative view of a portfolio: not counted, so nothing is counted twice'**
  String get alternativeText;

  /// No description provided for @notCountedText.
  ///
  /// In en, this message translates to:
  /// **'Not counted until the portfolio counting choice is made'**
  String get notCountedText;

  /// No description provided for @manageAccountsAction.
  ///
  /// In en, this message translates to:
  /// **'Manage accounts'**
  String get manageAccountsAction;

  /// No description provided for @portfolioGroupsAction.
  ///
  /// In en, this message translates to:
  /// **'Portfolio groups'**
  String get portfolioGroupsAction;

  /// No description provided for @groupsTitle.
  ///
  /// In en, this message translates to:
  /// **'Portfolio groups'**
  String get groupsTitle;

  /// No description provided for @groupsIntro.
  ///
  /// In en, this message translates to:
  /// **'If one account is a portfolio total and others are its individual holdings, group them so the same money is counted once. You choose which view counts.'**
  String get groupsIntro;

  /// No description provided for @groupsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No portfolio groups.'**
  String get groupsEmpty;

  /// No description provided for @groupName.
  ///
  /// In en, this message translates to:
  /// **'Portfolio: {name}'**
  String groupName(String name);

  /// No description provided for @groupMembers.
  ///
  /// In en, this message translates to:
  /// **'Total: {total}. Holdings: {holdings}.'**
  String groupMembers(String total, String holdings);

  /// No description provided for @representationTotal.
  ///
  /// In en, this message translates to:
  /// **'Count the portfolio total'**
  String get representationTotal;

  /// No description provided for @representationHoldings.
  ///
  /// In en, this message translates to:
  /// **'Count the individual holdings'**
  String get representationHoldings;

  /// No description provided for @representationNone.
  ///
  /// In en, this message translates to:
  /// **'No counting choice yet, so totals are incomplete.'**
  String get representationNone;

  /// No description provided for @representationActive.
  ///
  /// In en, this message translates to:
  /// **'Now: {choice}, since {date}'**
  String representationActive(String choice, String date);

  /// No description provided for @switchDateLabel.
  ///
  /// In en, this message translates to:
  /// **'Choice applies from'**
  String get switchDateLabel;

  /// No description provided for @chooseRepresentationAction.
  ///
  /// In en, this message translates to:
  /// **'Save counting choice'**
  String get chooseRepresentationAction;

  /// No description provided for @switchMismatch.
  ///
  /// In en, this message translates to:
  /// **'At the close of {date} the views differ: portfolio total {total}, holdings {holdings}, difference {difference}. Explain the difference to switch.'**
  String switchMismatch(
    String date,
    String total,
    String holdings,
    String difference,
  );

  /// No description provided for @adjustmentAccountLabel.
  ///
  /// In en, this message translates to:
  /// **'Which account the difference belongs to'**
  String get adjustmentAccountLabel;

  /// No description provided for @adjustmentAmountLabel.
  ///
  /// In en, this message translates to:
  /// **'Adjustment (use a minus sign for a decrease)'**
  String get adjustmentAmountLabel;

  /// No description provided for @adjustmentReasonLabel.
  ///
  /// In en, this message translates to:
  /// **'Reason'**
  String get adjustmentReasonLabel;

  /// No description provided for @newGroupHeading.
  ///
  /// In en, this message translates to:
  /// **'New portfolio group'**
  String get newGroupHeading;

  /// No description provided for @groupTotalLabel.
  ///
  /// In en, this message translates to:
  /// **'Portfolio total account'**
  String get groupTotalLabel;

  /// No description provided for @groupHoldingsLabel.
  ///
  /// In en, this message translates to:
  /// **'Holding accounts'**
  String get groupHoldingsLabel;

  /// No description provided for @createGroupAction.
  ///
  /// In en, this message translates to:
  /// **'Create group'**
  String get createGroupAction;

  /// No description provided for @entryTitle.
  ///
  /// In en, this message translates to:
  /// **'New entry'**
  String get entryTitle;

  /// No description provided for @entryDraftNote.
  ///
  /// In en, this message translates to:
  /// **'Your entry is kept as an encrypted draft on this device until you save it. A draft never changes a balance.'**
  String get entryDraftNote;

  /// No description provided for @entryTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get entryTypeLabel;

  /// No description provided for @entryTypeIncome.
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get entryTypeIncome;

  /// No description provided for @entryTypeExpense.
  ///
  /// In en, this message translates to:
  /// **'Expense'**
  String get entryTypeExpense;

  /// No description provided for @entryTypeRefund.
  ///
  /// In en, this message translates to:
  /// **'Refund'**
  String get entryTypeRefund;

  /// No description provided for @entryTypeReversal.
  ///
  /// In en, this message translates to:
  /// **'Reversal'**
  String get entryTypeReversal;

  /// No description provided for @entryTypeTransfer.
  ///
  /// In en, this message translates to:
  /// **'Transfer'**
  String get entryTypeTransfer;

  /// No description provided for @entryTypeOpening.
  ///
  /// In en, this message translates to:
  /// **'Opening value'**
  String get entryTypeOpening;

  /// No description provided for @entryTypeValuation.
  ///
  /// In en, this message translates to:
  /// **'Valuation'**
  String get entryTypeValuation;

  /// No description provided for @entryTypeReconciliation.
  ///
  /// In en, this message translates to:
  /// **'Balance check'**
  String get entryTypeReconciliation;

  /// No description provided for @entryTypeOwnershipAdjustment.
  ///
  /// In en, this message translates to:
  /// **'Ownership adjustment'**
  String get entryTypeOwnershipAdjustment;

  /// No description provided for @entryAmountLabel.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get entryAmountLabel;

  /// No description provided for @entryAccountLabel.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get entryAccountLabel;

  /// No description provided for @entryNoAccounts.
  ///
  /// In en, this message translates to:
  /// **'Add an account first.'**
  String get entryNoAccounts;

  /// No description provided for @entryDateLabel.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get entryDateLabel;

  /// No description provided for @entryCategoryLabel.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get entryCategoryLabel;

  /// No description provided for @entryNoCategory.
  ///
  /// In en, this message translates to:
  /// **'No category'**
  String get entryNoCategory;

  /// No description provided for @postEntryAction.
  ///
  /// In en, this message translates to:
  /// **'Save entry'**
  String get postEntryAction;

  /// No description provided for @keepDraftAction.
  ///
  /// In en, this message translates to:
  /// **'Keep as draft'**
  String get keepDraftAction;

  /// No description provided for @discardDraftAction.
  ///
  /// In en, this message translates to:
  /// **'Discard draft'**
  String get discardDraftAction;

  /// No description provided for @draftUnreadable.
  ///
  /// In en, this message translates to:
  /// **'This draft can\'t be read by this version of the app. You can discard it; nothing else is affected.'**
  String get draftUnreadable;

  /// No description provided for @refundOffsetsLabel.
  ///
  /// In en, this message translates to:
  /// **'What does this refund offset?'**
  String get refundOffsetsLabel;

  /// No description provided for @refundOffsetsExpense.
  ///
  /// In en, this message translates to:
  /// **'An expense'**
  String get refundOffsetsExpense;

  /// No description provided for @refundOffsetsUnknown.
  ///
  /// In en, this message translates to:
  /// **'Not sure yet (it stays a draft and is never counted as income)'**
  String get refundOffsetsUnknown;

  /// No description provided for @refundFromHistoryHint.
  ///
  /// In en, this message translates to:
  /// **'To refund a specific expense, open it in History.'**
  String get refundFromHistoryHint;

  /// No description provided for @dateTextLabel.
  ///
  /// In en, this message translates to:
  /// **'Or type or paste a date (optional)'**
  String get dateTextLabel;

  /// No description provided for @dateTextHelper.
  ///
  /// In en, this message translates to:
  /// **'For example 2026-04-03 or 03/04/2026'**
  String get dateTextHelper;

  /// No description provided for @dateUnrecognized.
  ///
  /// In en, this message translates to:
  /// **'Use year-month-day or day/month/year with a 4-digit year.'**
  String get dateUnrecognized;

  /// No description provided for @dateReadsAs.
  ///
  /// In en, this message translates to:
  /// **'Reads as {date} ({order}, {calendar})'**
  String dateReadsAs(String date, String order, String calendar);

  /// No description provided for @dateCandidatesHeading.
  ///
  /// In en, this message translates to:
  /// **'Which date do you mean?'**
  String get dateCandidatesHeading;

  /// No description provided for @dateNeedsChoice.
  ///
  /// In en, this message translates to:
  /// **'Choose the date you mean before saving.'**
  String get dateNeedsChoice;

  /// No description provided for @dateCandidateReading.
  ///
  /// In en, this message translates to:
  /// **'Read as {order}, {calendar}'**
  String dateCandidateReading(String order, String calendar);

  /// No description provided for @dateSuggestedNotConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Suggested by your language setting; not chosen until you pick it'**
  String get dateSuggestedNotConfirmed;

  /// No description provided for @dateOrderDayMonthYear.
  ///
  /// In en, this message translates to:
  /// **'day/month/year'**
  String get dateOrderDayMonthYear;

  /// No description provided for @dateOrderMonthDayYear.
  ///
  /// In en, this message translates to:
  /// **'month/day/year'**
  String get dateOrderMonthDayYear;

  /// No description provided for @dateOrderYearMonthDay.
  ///
  /// In en, this message translates to:
  /// **'year-month-day'**
  String get dateOrderYearMonthDay;

  /// No description provided for @dateCalendarGregorian.
  ///
  /// In en, this message translates to:
  /// **'Common Era (CE) year'**
  String get dateCalendarGregorian;

  /// No description provided for @dateCalendarBuddhistEra.
  ///
  /// In en, this message translates to:
  /// **'Buddhist Era (BE) year'**
  String get dateCalendarBuddhistEra;

  /// No description provided for @templatesTitle.
  ///
  /// In en, this message translates to:
  /// **'Drafts and templates'**
  String get templatesTitle;

  /// No description provided for @templatesIntro.
  ///
  /// In en, this message translates to:
  /// **'Drafts and templates never change a balance. A template only fills in a draft that you check and save yourself.'**
  String get templatesIntro;

  /// No description provided for @draftsHeading.
  ///
  /// In en, this message translates to:
  /// **'Drafts'**
  String get draftsHeading;

  /// No description provided for @draftsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No drafts.'**
  String get draftsEmpty;

  /// No description provided for @draftNoAccount.
  ///
  /// In en, this message translates to:
  /// **'no account yet'**
  String get draftNoAccount;

  /// No description provided for @draftNoAmount.
  ///
  /// In en, this message translates to:
  /// **'no amount yet'**
  String get draftNoAmount;

  /// No description provided for @draftDateToConfirm.
  ///
  /// In en, this message translates to:
  /// **'date to confirm: {text}'**
  String draftDateToConfirm(String text);

  /// No description provided for @draftOther.
  ///
  /// In en, this message translates to:
  /// **'A saved change waiting for review'**
  String get draftOther;

  /// No description provided for @resumeDraftAction.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get resumeDraftAction;

  /// No description provided for @dueHeading.
  ///
  /// In en, this message translates to:
  /// **'Arrived from your templates'**
  String get dueHeading;

  /// No description provided for @dueEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing has arrived from your templates.'**
  String get dueEmpty;

  /// No description provided for @dueOccurrence.
  ///
  /// In en, this message translates to:
  /// **'{template} for {date}'**
  String dueOccurrence(String template, String date);

  /// No description provided for @createDraftAction.
  ///
  /// In en, this message translates to:
  /// **'Create draft'**
  String get createDraftAction;

  /// No description provided for @dismissAction.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get dismissAction;

  /// No description provided for @templatesHeading.
  ///
  /// In en, this message translates to:
  /// **'Templates'**
  String get templatesHeading;

  /// No description provided for @templatesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No templates.'**
  String get templatesEmpty;

  /// No description provided for @newTemplateAction.
  ///
  /// In en, this message translates to:
  /// **'New template'**
  String get newTemplateAction;

  /// No description provided for @editTemplateAction.
  ///
  /// In en, this message translates to:
  /// **'Edit template'**
  String get editTemplateAction;

  /// No description provided for @archiveTemplateAction.
  ///
  /// In en, this message translates to:
  /// **'Archive template'**
  String get archiveTemplateAction;

  /// No description provided for @monthlyOn.
  ///
  /// In en, this message translates to:
  /// **'Monthly on day {day} from {date}'**
  String monthlyOn(int day, String date);

  /// No description provided for @templateNeverPosts.
  ///
  /// In en, this message translates to:
  /// **'A template never saves an entry by itself.'**
  String get templateNeverPosts;

  /// No description provided for @templateNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Template name'**
  String get templateNameLabel;

  /// No description provided for @templateAmountLabel.
  ///
  /// In en, this message translates to:
  /// **'Default amount (optional)'**
  String get templateAmountLabel;

  /// No description provided for @templateMonthlyLabel.
  ///
  /// In en, this message translates to:
  /// **'Repeats monthly'**
  String get templateMonthlyLabel;

  /// No description provided for @templateDayLabel.
  ///
  /// In en, this message translates to:
  /// **'Day of the month'**
  String get templateDayLabel;

  /// No description provided for @templateStartsLabel.
  ///
  /// In en, this message translates to:
  /// **'Starts on'**
  String get templateStartsLabel;

  /// No description provided for @saveTemplateAction.
  ///
  /// In en, this message translates to:
  /// **'Save template'**
  String get saveTemplateAction;

  /// No description provided for @categoriesHeading.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get categoriesHeading;

  /// No description provided for @categoriesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No categories.'**
  String get categoriesEmpty;

  /// No description provided for @categoryNameLabel.
  ///
  /// In en, this message translates to:
  /// **'New category name'**
  String get categoryNameLabel;

  /// No description provided for @addCategoryAction.
  ///
  /// In en, this message translates to:
  /// **'Add category'**
  String get addCategoryAction;

  /// No description provided for @historyTitle.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get historyTitle;

  /// No description provided for @historyFiltersHeading.
  ///
  /// In en, this message translates to:
  /// **'Filters'**
  String get historyFiltersHeading;

  /// No description provided for @historyFromLabel.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get historyFromLabel;

  /// No description provided for @historyToLabel.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get historyToLabel;

  /// No description provided for @historyAccountsLabel.
  ///
  /// In en, this message translates to:
  /// **'Accounts'**
  String get historyAccountsLabel;

  /// No description provided for @historyTypesLabel.
  ///
  /// In en, this message translates to:
  /// **'Types'**
  String get historyTypesLabel;

  /// No description provided for @historyCategoriesLabel.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get historyCategoriesLabel;

  /// No description provided for @historyClearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear account, type and category filters'**
  String get historyClearFilters;

  /// No description provided for @historyEntriesHeading.
  ///
  /// In en, this message translates to:
  /// **'Entries'**
  String get historyEntriesHeading;

  /// No description provided for @historyEmpty.
  ///
  /// In en, this message translates to:
  /// **'No entries match.'**
  String get historyEmpty;

  /// No description provided for @historyLoadMore.
  ///
  /// In en, this message translates to:
  /// **'Show more'**
  String get historyLoadMore;

  /// No description provided for @historyReloaded.
  ///
  /// In en, this message translates to:
  /// **'The ledger changed, so the list was reloaded from the start.'**
  String get historyReloaded;

  /// No description provided for @historyMovement.
  ///
  /// In en, this message translates to:
  /// **'{account}: {amount}'**
  String historyMovement(String account, String amount);

  /// No description provided for @historyLinked.
  ///
  /// In en, this message translates to:
  /// **'Linked to an earlier entry'**
  String get historyLinked;

  /// No description provided for @historyCategory.
  ///
  /// In en, this message translates to:
  /// **'Category: {name}'**
  String historyCategory(String name);

  /// No description provided for @refundOrReverseAction.
  ///
  /// In en, this message translates to:
  /// **'Refund or reverse'**
  String get refundOrReverseAction;

  /// No description provided for @reverseAction.
  ///
  /// In en, this message translates to:
  /// **'Reverse'**
  String get reverseAction;

  /// No description provided for @cashFlowHeading.
  ///
  /// In en, this message translates to:
  /// **'Income and expenses'**
  String get cashFlowHeading;

  /// No description provided for @cashFlowScope.
  ///
  /// In en, this message translates to:
  /// **'All accounts, {from} to {to}'**
  String cashFlowScope(String from, String to);

  /// No description provided for @cashFlowExcludes.
  ///
  /// In en, this message translates to:
  /// **'Opening values, transfers between your accounts and valuation adjustments are not included.'**
  String get cashFlowExcludes;

  /// No description provided for @cashFlowNone.
  ///
  /// In en, this message translates to:
  /// **'No income or expenses in this period.'**
  String get cashFlowNone;

  /// No description provided for @cashFlowLine.
  ///
  /// In en, this message translates to:
  /// **'{label}: {amount}'**
  String cashFlowLine(String label, String amount);

  /// No description provided for @cashFlowIncome.
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get cashFlowIncome;

  /// No description provided for @cashFlowIncomeReversals.
  ///
  /// In en, this message translates to:
  /// **'Income reversed'**
  String get cashFlowIncomeReversals;

  /// No description provided for @cashFlowNetIncome.
  ///
  /// In en, this message translates to:
  /// **'Net income'**
  String get cashFlowNetIncome;

  /// No description provided for @cashFlowExpense.
  ///
  /// In en, this message translates to:
  /// **'Expenses'**
  String get cashFlowExpense;

  /// No description provided for @cashFlowRefunds.
  ///
  /// In en, this message translates to:
  /// **'Refunds'**
  String get cashFlowRefunds;

  /// No description provided for @cashFlowExpenseReversals.
  ///
  /// In en, this message translates to:
  /// **'Expenses reversed'**
  String get cashFlowExpenseReversals;

  /// No description provided for @cashFlowNetExpense.
  ///
  /// In en, this message translates to:
  /// **'Net expenses (after refunds and reversals)'**
  String get cashFlowNetExpense;

  /// No description provided for @cashFlowPending.
  ///
  /// In en, this message translates to:
  /// **'Some entries are not counted until they are classified:'**
  String get cashFlowPending;

  /// No description provided for @refundTitle.
  ///
  /// In en, this message translates to:
  /// **'Refund or reversal'**
  String get refundTitle;

  /// No description provided for @refundOriginal.
  ///
  /// In en, this message translates to:
  /// **'Original: {type} {amount} on {date}'**
  String refundOriginal(String type, String amount, String date);

  /// No description provided for @refundRemaining.
  ///
  /// In en, this message translates to:
  /// **'Still open to refund or reverse: {amount}'**
  String refundRemaining(String amount);

  /// No description provided for @refundRemainingUnknown.
  ///
  /// In en, this message translates to:
  /// **'The remaining amount is unknown.'**
  String get refundRemainingUnknown;

  /// No description provided for @refundNotPossible.
  ///
  /// In en, this message translates to:
  /// **'This entry can\'t be refunded or reversed.'**
  String get refundNotPossible;

  /// No description provided for @refundKindLabel.
  ///
  /// In en, this message translates to:
  /// **'What is this?'**
  String get refundKindLabel;

  /// No description provided for @refundKindRefundHint.
  ///
  /// In en, this message translates to:
  /// **'Money back for this expense; it lowers net expenses and is not income.'**
  String get refundKindRefundHint;

  /// No description provided for @refundKindReversalHint.
  ///
  /// In en, this message translates to:
  /// **'Undoes part of this entry on the same account.'**
  String get refundKindReversalHint;

  /// No description provided for @overviewNewEntry.
  ///
  /// In en, this message translates to:
  /// **'New entry'**
  String get overviewNewEntry;

  /// No description provided for @overviewHistory.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get overviewHistory;

  /// No description provided for @overviewDrafts.
  ///
  /// In en, this message translates to:
  /// **'Drafts and templates'**
  String get overviewDrafts;

  /// No description provided for @historyEntryTitle.
  ///
  /// In en, this message translates to:
  /// **'{type} · {date}'**
  String historyEntryTitle(String type, String date);

  /// No description provided for @issueOwnershipBasisChanged.
  ///
  /// In en, this message translates to:
  /// **'The balance this ownership adjustment was confirmed against has changed because an earlier record was corrected. Review and correct the adjustment.'**
  String get issueOwnershipBasisChanged;

  /// No description provided for @transferTitle.
  ///
  /// In en, this message translates to:
  /// **'Transfer between your accounts'**
  String get transferTitle;

  /// No description provided for @transferExplanation.
  ///
  /// In en, this message translates to:
  /// **'Moving money between your own accounts is not income or spending. Both sides are saved together. Only a fee is an expense.'**
  String get transferExplanation;

  /// No description provided for @transferFromLabel.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get transferFromLabel;

  /// No description provided for @transferToLabel.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get transferToLabel;

  /// No description provided for @transferUntrackedSide.
  ///
  /// In en, this message translates to:
  /// **'An account I own that is not tracked here'**
  String get transferUntrackedSide;

  /// No description provided for @transferUntrackedHint.
  ///
  /// In en, this message translates to:
  /// **'The transfer stays incomplete, and whole wealth is marked incomplete, until you link that account.'**
  String get transferUntrackedHint;

  /// No description provided for @transferUntrackedLabel.
  ///
  /// In en, this message translates to:
  /// **'Name of the untracked account'**
  String get transferUntrackedLabel;

  /// No description provided for @transferAmountLabel.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get transferAmountLabel;

  /// No description provided for @transferSentAmountLabel.
  ///
  /// In en, this message translates to:
  /// **'Amount sent'**
  String get transferSentAmountLabel;

  /// No description provided for @transferReceivedAmountLabel.
  ///
  /// In en, this message translates to:
  /// **'Amount received'**
  String get transferReceivedAmountLabel;

  /// No description provided for @transferImpliedRate.
  ///
  /// In en, this message translates to:
  /// **'Rate from these amounts: {rate}'**
  String transferImpliedRate(String rate);

  /// No description provided for @transferRateEvidenceHint.
  ///
  /// In en, this message translates to:
  /// **'Optional: a rate you were quoted, kept only as dated evidence. Both amounts above stay authoritative.'**
  String get transferRateEvidenceHint;

  /// No description provided for @transferRateLabel.
  ///
  /// In en, this message translates to:
  /// **'Quoted rate: {source} per 1 {destination}'**
  String transferRateLabel(String source, String destination);

  /// No description provided for @transferFeeHeading.
  ///
  /// In en, this message translates to:
  /// **'Fee'**
  String get transferFeeHeading;

  /// No description provided for @transferFeeHint.
  ///
  /// In en, this message translates to:
  /// **'A fee is recorded as a separate expense with this transfer.'**
  String get transferFeeHint;

  /// No description provided for @transferFeeLabel.
  ///
  /// In en, this message translates to:
  /// **'Fee (optional)'**
  String get transferFeeLabel;

  /// No description provided for @transferFeePaidFrom.
  ///
  /// In en, this message translates to:
  /// **'Paid from {account}'**
  String transferFeePaidFrom(String account);

  /// No description provided for @reviewChangesAction.
  ///
  /// In en, this message translates to:
  /// **'Review changes'**
  String get reviewChangesAction;

  /// No description provided for @confirmTransferAction.
  ///
  /// In en, this message translates to:
  /// **'Confirm transfer'**
  String get confirmTransferAction;

  /// No description provided for @previewHeading.
  ///
  /// In en, this message translates to:
  /// **'What this will change'**
  String get previewHeading;

  /// No description provided for @previewCannotSubmit.
  ///
  /// In en, this message translates to:
  /// **'This can\'t be saved yet. See the reasons above.'**
  String get previewCannotSubmit;

  /// No description provided for @previewBalance.
  ///
  /// In en, this message translates to:
  /// **'{account}: {before} → {after}'**
  String previewBalance(String account, String before, String after);

  /// No description provided for @previewWealth.
  ///
  /// In en, this message translates to:
  /// **'Recorded wealth: {before} → {after}'**
  String previewWealth(String before, String after);

  /// No description provided for @previewSelected.
  ///
  /// In en, this message translates to:
  /// **'Known selected subtotal: {before} → {after}'**
  String previewSelected(String before, String after);

  /// No description provided for @previewSelection.
  ///
  /// In en, this message translates to:
  /// **'{account} choice: {before} → {after}'**
  String previewSelection(String account, String before, String after);

  /// No description provided for @previewNewIssue.
  ///
  /// In en, this message translates to:
  /// **'Needs review: {issue}'**
  String previewNewIssue(String issue);

  /// No description provided for @fxRateLine.
  ///
  /// In en, this message translates to:
  /// **'{rate} {quote} per 1 {base}'**
  String fxRateLine(String rate, String quote, String base);

  /// No description provided for @fxTitle.
  ///
  /// In en, this message translates to:
  /// **'Exchange rates'**
  String get fxTitle;

  /// No description provided for @fxIntro.
  ///
  /// In en, this message translates to:
  /// **'Rates you enter apply only to their exact date. A missing rate is never taken from another date; totals are then shown per currency.'**
  String get fxIntro;

  /// No description provided for @fxRecordsHeading.
  ///
  /// In en, this message translates to:
  /// **'Recorded rates'**
  String get fxRecordsHeading;

  /// No description provided for @fxEmpty.
  ///
  /// In en, this message translates to:
  /// **'No rates recorded.'**
  String get fxEmpty;

  /// No description provided for @fxRecordLine.
  ///
  /// In en, this message translates to:
  /// **'{rate} on {date}'**
  String fxRecordLine(String rate, String date);

  /// No description provided for @fxSourceLine.
  ///
  /// In en, this message translates to:
  /// **'Source: {source}'**
  String fxSourceLine(String source);

  /// No description provided for @fxInUse.
  ///
  /// In en, this message translates to:
  /// **'Used for totals on this date'**
  String get fxInUse;

  /// No description provided for @fxReplaced.
  ///
  /// In en, this message translates to:
  /// **'Replaced; kept for your records'**
  String get fxReplaced;

  /// No description provided for @fxRetired.
  ///
  /// In en, this message translates to:
  /// **'Retired: {reason}'**
  String fxRetired(String reason);

  /// No description provided for @fxWithTransfer.
  ///
  /// In en, this message translates to:
  /// **'Recorded with a transfer'**
  String get fxWithTransfer;

  /// No description provided for @fxReplaceAction.
  ///
  /// In en, this message translates to:
  /// **'Replace'**
  String get fxReplaceAction;

  /// No description provided for @fxRetireAction.
  ///
  /// In en, this message translates to:
  /// **'Retire'**
  String get fxRetireAction;

  /// No description provided for @fxRetireTitle.
  ///
  /// In en, this message translates to:
  /// **'Retire this rate?'**
  String get fxRetireTitle;

  /// No description provided for @fxRetireBody.
  ///
  /// In en, this message translates to:
  /// **'It stops being used for totals but stays stored for your records.'**
  String get fxRetireBody;

  /// No description provided for @fxNewHeading.
  ///
  /// In en, this message translates to:
  /// **'Add a rate'**
  String get fxNewHeading;

  /// No description provided for @fxReplaceHeading.
  ///
  /// In en, this message translates to:
  /// **'Replace the rate'**
  String get fxReplaceHeading;

  /// No description provided for @fxBaseLabel.
  ///
  /// In en, this message translates to:
  /// **'1 unit of'**
  String get fxBaseLabel;

  /// No description provided for @fxQuoteLabel.
  ///
  /// In en, this message translates to:
  /// **'Is worth'**
  String get fxQuoteLabel;

  /// No description provided for @fxRateLabel.
  ///
  /// In en, this message translates to:
  /// **'{quote} per 1 {base}'**
  String fxRateLabel(String quote, String base);

  /// No description provided for @fxDateLabel.
  ///
  /// In en, this message translates to:
  /// **'Rate date'**
  String get fxDateLabel;

  /// No description provided for @fxSourceLabel.
  ///
  /// In en, this message translates to:
  /// **'Where the rate came from'**
  String get fxSourceLabel;

  /// No description provided for @fxSaveAction.
  ///
  /// In en, this message translates to:
  /// **'Save rate'**
  String get fxSaveAction;

  /// No description provided for @untrackedTitle.
  ///
  /// In en, this message translates to:
  /// **'Incomplete transfers'**
  String get untrackedTitle;

  /// No description provided for @untrackedIntro.
  ///
  /// In en, this message translates to:
  /// **'These transfers involve an account you own that is not tracked here, so whole wealth is incomplete. Link the account to complete the same transfer; nothing is added twice.'**
  String get untrackedIntro;

  /// No description provided for @untrackedEmpty.
  ///
  /// In en, this message translates to:
  /// **'No incomplete transfers.'**
  String get untrackedEmpty;

  /// No description provided for @untrackedIncoming.
  ///
  /// In en, this message translates to:
  /// **'{from} → {to}: {amount}'**
  String untrackedIncoming(String from, String to, String amount);

  /// No description provided for @untrackedOutgoing.
  ///
  /// In en, this message translates to:
  /// **'{from} → {to}: {amount}'**
  String untrackedOutgoing(String from, String to, String amount);

  /// No description provided for @untrackedLinkHeading.
  ///
  /// In en, this message translates to:
  /// **'Link the untracked side to'**
  String get untrackedLinkHeading;

  /// No description provided for @untrackedCounterpartLabel.
  ///
  /// In en, this message translates to:
  /// **'Amount on that account'**
  String get untrackedCounterpartLabel;

  /// No description provided for @untrackedRebaseLabel.
  ///
  /// In en, this message translates to:
  /// **'This account\'s opening value, dated after the transfer, already includes it'**
  String get untrackedRebaseLabel;

  /// No description provided for @untrackedLinkAction.
  ///
  /// In en, this message translates to:
  /// **'Link account'**
  String get untrackedLinkAction;

  /// No description provided for @overviewTransfer.
  ///
  /// In en, this message translates to:
  /// **'Transfer'**
  String get overviewTransfer;

  /// No description provided for @overviewFx.
  ///
  /// In en, this message translates to:
  /// **'Exchange rates'**
  String get overviewFx;

  /// No description provided for @overviewUntracked.
  ///
  /// In en, this message translates to:
  /// **'Incomplete transfers'**
  String get overviewUntracked;

  /// No description provided for @observationTitle.
  ///
  /// In en, this message translates to:
  /// **'Update a value'**
  String get observationTitle;

  /// No description provided for @observationExplanation.
  ///
  /// In en, this message translates to:
  /// **'Enter the total you now own. The app works out the adjustment from your recorded history; the total is not added as new money and is not income.'**
  String get observationExplanation;

  /// No description provided for @observationKindLabel.
  ///
  /// In en, this message translates to:
  /// **'What is this total?'**
  String get observationKindLabel;

  /// No description provided for @observationValuation.
  ///
  /// In en, this message translates to:
  /// **'A current value (for example an investment)'**
  String get observationValuation;

  /// No description provided for @observationReconciliation.
  ///
  /// In en, this message translates to:
  /// **'A statement balance (to reconcile)'**
  String get observationReconciliation;

  /// No description provided for @observationDateLabel.
  ///
  /// In en, this message translates to:
  /// **'Value as of'**
  String get observationDateLabel;

  /// No description provided for @observationLedgerBalance.
  ///
  /// In en, this message translates to:
  /// **'Recorded balance at the close of {date}: {balance}'**
  String observationLedgerBalance(String date, String balance);

  /// No description provided for @observationTargetLabel.
  ///
  /// In en, this message translates to:
  /// **'New total you own'**
  String get observationTargetLabel;

  /// No description provided for @observationDerived.
  ///
  /// In en, this message translates to:
  /// **'Adjustment the app will record: {amount}'**
  String observationDerived(String amount);

  /// No description provided for @observationNotIncome.
  ///
  /// In en, this message translates to:
  /// **'A value change is not income and is not counted as spending.'**
  String get observationNotIncome;

  /// No description provided for @observationSaveAction.
  ///
  /// In en, this message translates to:
  /// **'Save value'**
  String get observationSaveAction;

  /// No description provided for @coverageHeading.
  ///
  /// In en, this message translates to:
  /// **'Which same-day records does this total include?'**
  String get coverageHeading;

  /// No description provided for @coverageExplanation.
  ///
  /// In en, this message translates to:
  /// **'Their order on that day is not known, so tell the app whether each one is already in the total. Nothing is saved as reconciled until you answer.'**
  String get coverageExplanation;

  /// No description provided for @coverageIncluded.
  ///
  /// In en, this message translates to:
  /// **'Already included in the total'**
  String get coverageIncluded;

  /// No description provided for @coverageExcluded.
  ///
  /// In en, this message translates to:
  /// **'Happened after the total'**
  String get coverageExcluded;

  /// No description provided for @saleTitle.
  ///
  /// In en, this message translates to:
  /// **'Record a sale'**
  String get saleTitle;

  /// No description provided for @saleExplanation.
  ///
  /// In en, this message translates to:
  /// **'A sale records the value just before it, moves the proceeds to your cash account and records any fee as an expense, all together. Units, prices and cost are not needed.'**
  String get saleExplanation;

  /// No description provided for @saleInvestmentLabel.
  ///
  /// In en, this message translates to:
  /// **'Investment sold'**
  String get saleInvestmentLabel;

  /// No description provided for @saleCashLabel.
  ///
  /// In en, this message translates to:
  /// **'Proceeds go to'**
  String get saleCashLabel;

  /// No description provided for @saleRecordedValue.
  ///
  /// In en, this message translates to:
  /// **'Recorded value at the close of {date}: {balance}'**
  String saleRecordedValue(String date, String balance);

  /// No description provided for @saleKindLabel.
  ///
  /// In en, this message translates to:
  /// **'How much was sold?'**
  String get saleKindLabel;

  /// No description provided for @saleFull.
  ///
  /// In en, this message translates to:
  /// **'All of it'**
  String get saleFull;

  /// No description provided for @salePartial.
  ///
  /// In en, this message translates to:
  /// **'Part of it'**
  String get salePartial;

  /// No description provided for @saleRemovedLabel.
  ///
  /// In en, this message translates to:
  /// **'Recorded value of the part sold'**
  String get saleRemovedLabel;

  /// No description provided for @saleGrossLabel.
  ///
  /// In en, this message translates to:
  /// **'Proceeds before fees'**
  String get saleGrossLabel;

  /// No description provided for @saleCashProceedsLabel.
  ///
  /// In en, this message translates to:
  /// **'Proceeds received before fees'**
  String get saleCashProceedsLabel;

  /// No description provided for @saleNetLabel.
  ///
  /// In en, this message translates to:
  /// **'Or proceeds after fees'**
  String get saleNetLabel;

  /// No description provided for @saleFeeLabel.
  ///
  /// In en, this message translates to:
  /// **'Fee'**
  String get saleFeeLabel;

  /// No description provided for @saleFeeConfirmLabel.
  ///
  /// In en, this message translates to:
  /// **'I confirm this fee (needed to work out proceeds before fees)'**
  String get saleFeeConfirmLabel;

  /// No description provided for @saleGainNote.
  ///
  /// In en, this message translates to:
  /// **'Any gain or loss on the sale is a value change, not income.'**
  String get saleGainNote;

  /// No description provided for @saleSaveAction.
  ///
  /// In en, this message translates to:
  /// **'Save sale'**
  String get saleSaveAction;

  /// No description provided for @reviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Review your choices'**
  String get reviewTitle;

  /// No description provided for @reviewIntro.
  ///
  /// In en, this message translates to:
  /// **'These accounts have no current choice for your selected amounts. An out-of-date specified amount is never adjusted for you and is not counted until you confirm a choice.'**
  String get reviewIntro;

  /// No description provided for @reviewEmpty.
  ///
  /// In en, this message translates to:
  /// **'Every account has a current choice.'**
  String get reviewEmpty;

  /// No description provided for @reviewStaleNotCounted.
  ///
  /// In en, this message translates to:
  /// **'Not counted in the current selected subtotal.'**
  String get reviewStaleNotCounted;

  /// No description provided for @reviewKeepAction.
  ///
  /// In en, this message translates to:
  /// **'Confirm {amount} again'**
  String reviewKeepAction(String amount);

  /// No description provided for @reviewFullAction.
  ///
  /// In en, this message translates to:
  /// **'Use the full balance'**
  String get reviewFullAction;

  /// No description provided for @reviewChangeAction.
  ///
  /// In en, this message translates to:
  /// **'Choose something else'**
  String get reviewChangeAction;

  /// No description provided for @overviewObservation.
  ///
  /// In en, this message translates to:
  /// **'Update a value'**
  String get overviewObservation;

  /// No description provided for @overviewSale.
  ///
  /// In en, this message translates to:
  /// **'Record a sale'**
  String get overviewSale;

  /// No description provided for @overviewReview.
  ///
  /// In en, this message translates to:
  /// **'Review choices'**
  String get overviewReview;

  /// No description provided for @historyRangeInvalid.
  ///
  /// In en, this message translates to:
  /// **'“To” is earlier than “From”. Choose a later end date.'**
  String get historyRangeInvalid;

  /// No description provided for @auditTitle.
  ///
  /// In en, this message translates to:
  /// **'Record details'**
  String get auditTitle;

  /// No description provided for @auditCurrentHeading.
  ///
  /// In en, this message translates to:
  /// **'Current version'**
  String get auditCurrentHeading;

  /// No description provided for @auditVoidedState.
  ///
  /// In en, this message translates to:
  /// **'Voided: not counted in balances or totals.'**
  String get auditVoidedState;

  /// No description provided for @auditHistoryHeading.
  ///
  /// In en, this message translates to:
  /// **'Version history'**
  String get auditHistoryHeading;

  /// No description provided for @auditVersionOriginal.
  ///
  /// In en, this message translates to:
  /// **'Version {number}: original'**
  String auditVersionOriginal(String number);

  /// No description provided for @auditVersionCorrection.
  ///
  /// In en, this message translates to:
  /// **'Version {number}: correction'**
  String auditVersionCorrection(String number);

  /// No description provided for @auditVersionVoid.
  ///
  /// In en, this message translates to:
  /// **'Version {number}: void'**
  String auditVersionVoid(String number);

  /// No description provided for @auditReason.
  ///
  /// In en, this message translates to:
  /// **'Reason: {reason}'**
  String auditReason(String reason);

  /// No description provided for @auditEffectiveDate.
  ///
  /// In en, this message translates to:
  /// **'Effective date: {date} (time zone {zone})'**
  String auditEffectiveDate(String date, String zone);

  /// No description provided for @auditRecordedAt.
  ///
  /// In en, this message translates to:
  /// **'Recorded on {date} (when it was saved, not when it happened)'**
  String auditRecordedAt(String date);

  /// No description provided for @auditDateOnly.
  ///
  /// In en, this message translates to:
  /// **'Date only: the order within the day is not known.'**
  String get auditDateOnly;

  /// No description provided for @auditDependentsHeading.
  ///
  /// In en, this message translates to:
  /// **'Linked refunds and reversals'**
  String get auditDependentsHeading;

  /// No description provided for @auditTarget.
  ///
  /// In en, this message translates to:
  /// **'Confirmed total: {amount} (stays as you confirmed it)'**
  String auditTarget(String amount);

  /// No description provided for @auditAdjustment.
  ///
  /// In en, this message translates to:
  /// **'Derived adjustment: {amount} (a value change, not income)'**
  String auditAdjustment(String amount);

  /// No description provided for @auditAdjustmentUnknown.
  ///
  /// In en, this message translates to:
  /// **'The adjustment isn\'t known until the same-day order is resolved.'**
  String get auditAdjustmentUnknown;

  /// No description provided for @correctAction.
  ///
  /// In en, this message translates to:
  /// **'Correct'**
  String get correctAction;

  /// No description provided for @voidAction.
  ///
  /// In en, this message translates to:
  /// **'Void'**
  String get voidAction;

  /// No description provided for @correctionTitle.
  ///
  /// In en, this message translates to:
  /// **'Correct record'**
  String get correctionTitle;

  /// No description provided for @voidTitle.
  ///
  /// In en, this message translates to:
  /// **'Void record'**
  String get voidTitle;

  /// No description provided for @correctionExplanation.
  ///
  /// In en, this message translates to:
  /// **'A correction replaces the details from their effective date. Later balances are recalculated, and the original version stays in the history with your reason.'**
  String get correctionExplanation;

  /// No description provided for @voidExplanation.
  ///
  /// In en, this message translates to:
  /// **'Voiding cancels a record that should never have been entered: it stops counting in balances and totals and stays in the history with your reason. If money really came back later, record a refund or reversal instead.'**
  String get voidExplanation;

  /// No description provided for @correctionReasonLabel.
  ///
  /// In en, this message translates to:
  /// **'Reason for this change (required)'**
  String get correctionReasonLabel;

  /// No description provided for @correctionTargetLabel.
  ///
  /// In en, this message translates to:
  /// **'Confirmed total'**
  String get correctionTargetLabel;

  /// No description provided for @correctionNotEditable.
  ///
  /// In en, this message translates to:
  /// **'This kind of record can\'t be edited here. You can void it and record it again.'**
  String get correctionNotEditable;

  /// No description provided for @previewAffectedFrom.
  ///
  /// In en, this message translates to:
  /// **'{account}: balances from {from} are recalculated'**
  String previewAffectedFrom(String account, String from);

  /// No description provided for @previewAffectedRange.
  ///
  /// In en, this message translates to:
  /// **'{account}: balances from {from} until {until} are recalculated'**
  String previewAffectedRange(String account, String from, String until);

  /// No description provided for @previewAdjustment.
  ///
  /// In en, this message translates to:
  /// **'Valuation adjustment changes from {before} to {after}; the confirmed total {target} stays'**
  String previewAdjustment(String before, String after, String target);

  /// No description provided for @previewAdjustmentUnknown.
  ///
  /// In en, this message translates to:
  /// **'The valuation adjustment can\'t be worked out yet; the confirmed total {target} stays'**
  String previewAdjustmentUnknown(String target);

  /// No description provided for @previewStaleSelection.
  ///
  /// In en, this message translates to:
  /// **'{account}: the specified amount goes out of date until you confirm it again'**
  String previewStaleSelection(String account);

  /// No description provided for @previewResolvedIssue.
  ///
  /// In en, this message translates to:
  /// **'Resolved: {text}'**
  String previewResolvedIssue(String text);

  /// No description provided for @correctionPreviewReloaded.
  ///
  /// In en, this message translates to:
  /// **'Your records changed since the preview. The preview was updated; review it again.'**
  String get correctionPreviewReloaded;

  /// No description provided for @confirmCorrectionAction.
  ///
  /// In en, this message translates to:
  /// **'Save correction'**
  String get confirmCorrectionAction;

  /// No description provided for @confirmVoidAction.
  ///
  /// In en, this message translates to:
  /// **'Void this record'**
  String get confirmVoidAction;

  /// No description provided for @historyDetailsAction.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get historyDetailsAction;

  /// No description provided for @historyShowVoided.
  ///
  /// In en, this message translates to:
  /// **'Show voided records'**
  String get historyShowVoided;

  /// No description provided for @historyVoided.
  ///
  /// In en, this message translates to:
  /// **'Voided'**
  String get historyVoided;

  /// No description provided for @accountDetailsTitle.
  ///
  /// In en, this message translates to:
  /// **'Account details'**
  String get accountDetailsTitle;

  /// No description provided for @accountDetailsAction.
  ///
  /// In en, this message translates to:
  /// **'Details and archive'**
  String get accountDetailsAction;

  /// No description provided for @accountArchivedState.
  ///
  /// In en, this message translates to:
  /// **'Archived: hidden from new entries. Its balance still counts in your totals and its history stays.'**
  String get accountArchivedState;

  /// No description provided for @accountActiveState.
  ///
  /// In en, this message translates to:
  /// **'Active: offered for new entries.'**
  String get accountActiveState;

  /// No description provided for @accountHistoryHeading.
  ///
  /// In en, this message translates to:
  /// **'Account changes'**
  String get accountHistoryHeading;

  /// No description provided for @accountVersion.
  ///
  /// In en, this message translates to:
  /// **'Version {number}: {name}'**
  String accountVersion(String number, String name);

  /// No description provided for @accountVersionArchived.
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get accountVersionArchived;

  /// No description provided for @archiveAction.
  ///
  /// In en, this message translates to:
  /// **'Archive account'**
  String get archiveAction;

  /// No description provided for @restoreAction.
  ///
  /// In en, this message translates to:
  /// **'Restore account'**
  String get restoreAction;

  /// No description provided for @archiveExplanation.
  ///
  /// In en, this message translates to:
  /// **'Archiving hides the account from routine entry. Its balance keeps counting in your totals and its history stays.'**
  String get archiveExplanation;

  /// No description provided for @ownershipHeading.
  ///
  /// In en, this message translates to:
  /// **'Change your owned amount'**
  String get ownershipHeading;

  /// No description provided for @ownershipExplanation.
  ///
  /// In en, this message translates to:
  /// **'Use this when your share of the account changes, for example a joint account. It is a dated ownership change, not income or spending.'**
  String get ownershipExplanation;

  /// No description provided for @ownershipNewAmountLabel.
  ///
  /// In en, this message translates to:
  /// **'Your owned amount after the change'**
  String get ownershipNewAmountLabel;

  /// No description provided for @ownershipSaveAction.
  ///
  /// In en, this message translates to:
  /// **'Save ownership change'**
  String get ownershipSaveAction;

  /// No description provided for @ownershipSaved.
  ///
  /// In en, this message translates to:
  /// **'Ownership change saved.'**
  String get ownershipSaved;

  /// No description provided for @setupArchived.
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get setupArchived;

  /// No description provided for @overviewSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings and data'**
  String get overviewSettings;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings and data'**
  String get settingsTitle;

  /// No description provided for @settingsStorage.
  ///
  /// In en, this message translates to:
  /// **'Your data is stored only on this device, encrypted, and excluded from device backups.'**
  String get settingsStorage;

  /// No description provided for @deleteDataHeading.
  ///
  /// In en, this message translates to:
  /// **'Delete all data on this device'**
  String get deleteDataHeading;

  /// No description provided for @deleteDataExplanation.
  ///
  /// In en, this message translates to:
  /// **'This permanently removes every account, entry, draft and setting this app stored on this device, and its encryption key. It can\'t be undone, and there is no backup to restore from.'**
  String get deleteDataExplanation;

  /// No description provided for @deleteDataDistinct.
  ///
  /// In en, this message translates to:
  /// **'This is not the same as voiding a record or archiving an account, which keep your history.'**
  String get deleteDataDistinct;

  /// No description provided for @deletionSeparateCopies.
  ///
  /// In en, this message translates to:
  /// **'Original photos and files you exported are stored separately and are not removed.'**
  String get deletionSeparateCopies;

  /// No description provided for @deleteDataAction.
  ///
  /// In en, this message translates to:
  /// **'Delete all data'**
  String get deleteDataAction;

  /// No description provided for @deleteDataConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete all data?'**
  String get deleteDataConfirmTitle;

  /// No description provided for @deleteDataUnderstand.
  ///
  /// In en, this message translates to:
  /// **'I understand this can\'t be undone'**
  String get deleteDataUnderstand;

  /// No description provided for @auditMissing.
  ///
  /// In en, this message translates to:
  /// **'This record can\'t be found. It may have been changed elsewhere; go back and open it again.'**
  String get auditMissing;

  /// No description provided for @accountEditSelectionAction.
  ///
  /// In en, this message translates to:
  /// **'Change the counted amount'**
  String get accountEditSelectionAction;

  /// No description provided for @draftUnfinished.
  ///
  /// In en, this message translates to:
  /// **'{what}: not finished'**
  String draftUnfinished(String what);

  /// No description provided for @salePreSaleValue.
  ///
  /// In en, this message translates to:
  /// **'Value before the sale on {date}, from your records (with the same-day movements you placed before it): {amount}'**
  String salePreSaleValue(String date, String amount);

  /// No description provided for @reviewKeepTooHigh.
  ///
  /// In en, this message translates to:
  /// **'This amount is more than the current balance, so it can\'t be confirmed again. Use the full balance or change the amount.'**
  String get reviewKeepTooHigh;

  /// No description provided for @previewWealthKnown.
  ///
  /// In en, this message translates to:
  /// **'Known recorded wealth (incomplete, unknown amounts not counted): {before} → {after}'**
  String previewWealthKnown(String before, String after);

  /// No description provided for @fieldLengthCounter.
  ///
  /// In en, this message translates to:
  /// **'{current}/{max}'**
  String fieldLengthCounter(String current, String max);

  /// No description provided for @correctionRateHeading.
  ///
  /// In en, this message translates to:
  /// **'Exchange rate you supplied'**
  String get correctionRateHeading;

  /// No description provided for @correctionRateKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep this rate'**
  String get correctionRateKeep;

  /// No description provided for @correctionRateEdit.
  ///
  /// In en, this message translates to:
  /// **'Enter the rate for the record\'s date'**
  String get correctionRateEdit;

  /// No description provided for @correctionRateRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove the rate (the rate implied by the two amounts stays)'**
  String get correctionRateRemove;

  /// No description provided for @correctionRateDated.
  ///
  /// In en, this message translates to:
  /// **'This rate is dated {date} and applies only to that date. For the new date, enter that day\'s rate or remove it.'**
  String correctionRateDated(String date);

  /// No description provided for @ownershipOwnedOn.
  ///
  /// In en, this message translates to:
  /// **'Owned on {date}: {balance}'**
  String ownershipOwnedOn(String date, String balance);

  /// No description provided for @correctionMaybeSaved.
  ///
  /// In en, this message translates to:
  /// **'Saving couldn\'t be confirmed, so it may already be saved. Check the record\'s history, or try again: it is never saved twice.'**
  String get correctionMaybeSaved;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'th'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'th':
      return AppLocalizationsTh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
