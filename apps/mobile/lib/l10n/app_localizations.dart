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
  /// **'JaiZakat'**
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

  /// Scope disclaimer (revised by 004 T015). Must not mention or imply any obligation status; planning terms stay inside the zakatPlanning namespace.
  ///
  /// In en, this message translates to:
  /// **'Ledger screens only record what you enter. Zakat planning is provisional and does not decide what is zakatable.'**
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

  /// Stands in for a currency code not chosen yet in fxRateLabel.
  ///
  /// In en, this message translates to:
  /// **'…'**
  String get fxCurrencyPending;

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
  /// **'This permanently removes every account, entry, draft, setting, inbox slip and backup this app stored on this device, and its encryption key. It can\'t be undone.'**
  String get deleteDataExplanation;

  /// No description provided for @deleteDataDistinct.
  ///
  /// In en, this message translates to:
  /// **'This is not the same as voiding a record or archiving an account, which keep your history.'**
  String get deleteDataDistinct;

  /// No description provided for @deletionSeparateCopies.
  ///
  /// In en, this message translates to:
  /// **'Backups or files you exported, copies you shared with other apps or people, and original photos are stored separately and are not deleted.'**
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

  /// Overview entry tile. Must not use any planning term (release-scope rule 5).
  ///
  /// In en, this message translates to:
  /// **'Zakat planning'**
  String get zakatPlanningEntryTitle;

  /// Overview entry tile. Must not use any planning term (release-scope rule 5).
  ///
  /// In en, this message translates to:
  /// **'Provisional estimates from the amounts you select'**
  String get zakatPlanningEntrySubtitle;

  /// No description provided for @zakatPlanningTitle.
  ///
  /// In en, this message translates to:
  /// **'Zakat planning'**
  String get zakatPlanningTitle;

  /// No description provided for @zakatPlanningBannerTitle.
  ///
  /// In en, this message translates to:
  /// **'Provisional · Unapproved policy'**
  String get zakatPlanningBannerTitle;

  /// RES-02 label, exact text checked by test/release_scope_test.dart.
  ///
  /// In en, this message translates to:
  /// **'Based on the assets and amounts you selected.'**
  String get zakatPlanningSelectedScopeLabel;

  /// RES-02 label, exact text checked by test/release_scope_test.dart.
  ///
  /// In en, this message translates to:
  /// **'Provisional planning estimate — not a ruling and not a certified obligation.'**
  String get zakatPlanningProvisionalLabel;

  /// RES-02 label with the policy ID, exact text checked by test/release_scope_test.dart.
  ///
  /// In en, this message translates to:
  /// **'Policy {policyId}: not approved by a qualified Shafi\'i reviewer.'**
  String zakatPlanningUnapprovedPolicyLabel(String policyId);

  /// No description provided for @zakatPlanningDisabledExplanation.
  ///
  /// In en, this message translates to:
  /// **'Zakat planning is turned off in this build because its policy has not been approved by a qualified Shafi\'i reviewer. Your ledger works as usual.'**
  String get zakatPlanningDisabledExplanation;

  /// No description provided for @zakatPlanningUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Zakat planning is unavailable right now (code: {code}). Your ledger keeps working.'**
  String zakatPlanningUnavailable(String code);

  /// No description provided for @zakatPlanningUpdating.
  ///
  /// In en, this message translates to:
  /// **'Updating with your latest records…'**
  String get zakatPlanningUpdating;

  /// No description provided for @zakatPlanningAsOf.
  ///
  /// In en, this message translates to:
  /// **'As of {date}'**
  String zakatPlanningAsOf(String date);

  /// No description provided for @zakatPlanningHomeIntro.
  ///
  /// In en, this message translates to:
  /// **'Plan with the history you recorded. Every figure here is a provisional planning estimate.'**
  String get zakatPlanningHomeIntro;

  /// No description provided for @zakatPlanningTasksHeading.
  ///
  /// In en, this message translates to:
  /// **'To do'**
  String get zakatPlanningTasksHeading;

  /// No description provided for @zakatPlanningTaskAnniversaryReached.
  ///
  /// In en, this message translates to:
  /// **'Anniversary reached—review values'**
  String get zakatPlanningTaskAnniversaryReached;

  /// No description provided for @zakatPlanningTrackingIndicator.
  ///
  /// In en, this message translates to:
  /// **'Tracking: {status}'**
  String zakatPlanningTrackingIndicator(String status);

  /// No description provided for @zakatPlanningEvidenceIndicator.
  ///
  /// In en, this message translates to:
  /// **'Evidence: {evidence}'**
  String zakatPlanningEvidenceIndicator(String evidence);

  /// No description provided for @zakatPlanningResultIndicator.
  ///
  /// In en, this message translates to:
  /// **'Result: {result}'**
  String zakatPlanningResultIndicator(String result);

  /// No description provided for @zakatPlanningStatusBelowNisab.
  ///
  /// In en, this message translates to:
  /// **'Below nisab'**
  String get zakatPlanningStatusBelowNisab;

  /// No description provided for @zakatPlanningStatusHawlRunning.
  ///
  /// In en, this message translates to:
  /// **'Hawl running'**
  String get zakatPlanningStatusHawlRunning;

  /// No description provided for @zakatPlanningStatusAnniversaryReached.
  ///
  /// In en, this message translates to:
  /// **'Anniversary reached'**
  String get zakatPlanningStatusAnniversaryReached;

  /// No description provided for @zakatPlanningStatusNeedsReview.
  ///
  /// In en, this message translates to:
  /// **'Needs review'**
  String get zakatPlanningStatusNeedsReview;

  /// No description provided for @zakatPlanningResultProvisional.
  ///
  /// In en, this message translates to:
  /// **'Provisional estimate'**
  String get zakatPlanningResultProvisional;

  /// No description provided for @zakatPlanningResultNone.
  ///
  /// In en, this message translates to:
  /// **'No estimate yet'**
  String get zakatPlanningResultNone;

  /// No description provided for @zakatPlanningAmountIllustrative.
  ///
  /// In en, this message translates to:
  /// **'Illustrative — needs review'**
  String get zakatPlanningAmountIllustrative;

  /// No description provided for @zakatPlanningAmountNone.
  ///
  /// In en, this message translates to:
  /// **'No amount'**
  String get zakatPlanningAmountNone;

  /// No description provided for @zakatPlanningEvidenceSupportedByRecords.
  ///
  /// In en, this message translates to:
  /// **'Supported by records'**
  String get zakatPlanningEvidenceSupportedByRecords;

  /// No description provided for @zakatPlanningEvidenceUserAttested.
  ///
  /// In en, this message translates to:
  /// **'User-attested'**
  String get zakatPlanningEvidenceUserAttested;

  /// No description provided for @zakatPlanningEvidenceEstimated.
  ///
  /// In en, this message translates to:
  /// **'Estimated'**
  String get zakatPlanningEvidenceEstimated;

  /// No description provided for @zakatPlanningEvidenceIncomplete.
  ///
  /// In en, this message translates to:
  /// **'Incomplete'**
  String get zakatPlanningEvidenceIncomplete;

  /// No description provided for @zakatPlanningEvidenceNone.
  ///
  /// In en, this message translates to:
  /// **'Not available'**
  String get zakatPlanningEvidenceNone;

  /// No description provided for @zakatPlanningReasonsHeading.
  ///
  /// In en, this message translates to:
  /// **'What needs review'**
  String get zakatPlanningReasonsHeading;

  /// No description provided for @zakatPlanningWhatHelps.
  ///
  /// In en, this message translates to:
  /// **'What would help: {help}'**
  String zakatPlanningWhatHelps(String help);

  /// No description provided for @zakatPlanningReasonStartUnknown.
  ///
  /// In en, this message translates to:
  /// **'Start unknown'**
  String get zakatPlanningReasonStartUnknown;

  /// No description provided for @zakatPlanningHelpStartUnknown.
  ///
  /// In en, this message translates to:
  /// **'Your first record already meets nisab, so your records don\'t show when it started. Tell us when the amount you selected first reached nisab, or record earlier history.'**
  String get zakatPlanningHelpStartUnknown;

  /// No description provided for @zakatPlanningReasonMissingBenchmark.
  ///
  /// In en, this message translates to:
  /// **'No gold price within 30 days'**
  String get zakatPlanningReasonMissingBenchmark;

  /// No description provided for @zakatPlanningHelpMissingBenchmark.
  ///
  /// In en, this message translates to:
  /// **'Enter a dated gold price from the 30 days before this date.'**
  String get zakatPlanningHelpMissingBenchmark;

  /// No description provided for @zakatPlanningReasonMissingFxRate.
  ///
  /// In en, this message translates to:
  /// **'Exchange rate missing'**
  String get zakatPlanningReasonMissingFxRate;

  /// No description provided for @zakatPlanningHelpMissingFxRate.
  ///
  /// In en, this message translates to:
  /// **'Enter an exchange rate dated the same day for the foreign-currency amount.'**
  String get zakatPlanningHelpMissingFxRate;

  /// No description provided for @zakatPlanningReasonUndecidedSelection.
  ///
  /// In en, this message translates to:
  /// **'Selection not decided'**
  String get zakatPlanningReasonUndecidedSelection;

  /// No description provided for @zakatPlanningHelpUndecidedSelection.
  ///
  /// In en, this message translates to:
  /// **'Decide whether this account counts, from the scope history.'**
  String get zakatPlanningHelpUndecidedSelection;

  /// No description provided for @zakatPlanningReasonStaleSelection.
  ///
  /// In en, this message translates to:
  /// **'Specified amount may be out of date'**
  String get zakatPlanningReasonStaleSelection;

  /// No description provided for @zakatPlanningHelpStaleSelection.
  ///
  /// In en, this message translates to:
  /// **'The balance changed after you specified an amount. Confirm the amount again.'**
  String get zakatPlanningHelpStaleSelection;

  /// No description provided for @zakatPlanningReasonScopeChangeOnly.
  ///
  /// In en, this message translates to:
  /// **'Changed only by your selection'**
  String get zakatPlanningReasonScopeChangeOnly;

  /// No description provided for @zakatPlanningHelpScopeChangeOnly.
  ///
  /// In en, this message translates to:
  /// **'The comparison changed only because you changed what counts. Check that this matches your money.'**
  String get zakatPlanningHelpScopeChangeOnly;

  /// No description provided for @zakatPlanningReasonIncompleteTransfer.
  ///
  /// In en, this message translates to:
  /// **'Transfer not completed'**
  String get zakatPlanningReasonIncompleteTransfer;

  /// No description provided for @zakatPlanningHelpIncompleteTransfer.
  ///
  /// In en, this message translates to:
  /// **'A transfer has an untracked side. Link it, or say where the money went.'**
  String get zakatPlanningHelpIncompleteTransfer;

  /// No description provided for @zakatPlanningReasonDeclaredInvestment.
  ///
  /// In en, this message translates to:
  /// **'Includes declared investments'**
  String get zakatPlanningReasonDeclaredInvestment;

  /// No description provided for @zakatPlanningHelpDeclaredInvestment.
  ///
  /// In en, this message translates to:
  /// **'Investment values are your own estimates. Record a dated valuation to check them.'**
  String get zakatPlanningHelpDeclaredInvestment;

  /// No description provided for @zakatPlanningReasonBenchmarkOnlyCrossing.
  ///
  /// In en, this message translates to:
  /// **'Changed only by the gold price'**
  String get zakatPlanningReasonBenchmarkOnlyCrossing;

  /// No description provided for @zakatPlanningHelpBenchmarkOnlyCrossing.
  ///
  /// In en, this message translates to:
  /// **'Only the gold price moved the comparison. Check the prices entered around this date.'**
  String get zakatPlanningHelpBenchmarkOnlyCrossing;

  /// No description provided for @zakatPlanningReasonFxOnlyCrossing.
  ///
  /// In en, this message translates to:
  /// **'Changed only by the exchange rate'**
  String get zakatPlanningReasonFxOnlyCrossing;

  /// No description provided for @zakatPlanningHelpFxOnlyCrossing.
  ///
  /// In en, this message translates to:
  /// **'Only an exchange rate moved the comparison. Check the rates entered around this date.'**
  String get zakatPlanningHelpFxOnlyCrossing;

  /// No description provided for @zakatPlanningReasonAdjustmentTiming.
  ///
  /// In en, this message translates to:
  /// **'Valuation timing'**
  String get zakatPlanningReasonAdjustmentTiming;

  /// No description provided for @zakatPlanningHelpAdjustmentTiming.
  ///
  /// In en, this message translates to:
  /// **'A valuation changed the base. Record when the value actually changed.'**
  String get zakatPlanningHelpAdjustmentTiming;

  /// No description provided for @zakatPlanningReasonRestrictedOrDisputed.
  ///
  /// In en, this message translates to:
  /// **'Restricted or disputed money'**
  String get zakatPlanningReasonRestrictedOrDisputed;

  /// No description provided for @zakatPlanningHelpRestrictedOrDisputed.
  ///
  /// In en, this message translates to:
  /// **'Some money is restricted or disputed. A reviewer needs to decide how it counts.'**
  String get zakatPlanningHelpRestrictedOrDisputed;

  /// No description provided for @zakatPlanningReasonChronologyUnknown.
  ///
  /// In en, this message translates to:
  /// **'Order within the day unknown'**
  String get zakatPlanningReasonChronologyUnknown;

  /// No description provided for @zakatPlanningHelpChronologyUnknown.
  ///
  /// In en, this message translates to:
  /// **'Several entries share a date and their order could change the result. Add the time of each entry.'**
  String get zakatPlanningHelpChronologyUnknown;

  /// No description provided for @zakatPlanningReasonAssertionConflict.
  ///
  /// In en, this message translates to:
  /// **'Your start date conflicts with your records'**
  String get zakatPlanningReasonAssertionConflict;

  /// No description provided for @zakatPlanningHelpAssertionConflict.
  ///
  /// In en, this message translates to:
  /// **'Your records show a point below nisab after the date you gave. Check both, then revise or withdraw your start date.'**
  String get zakatPlanningHelpAssertionConflict;

  /// No description provided for @zakatPlanningReasonUnsupportedTransition.
  ///
  /// In en, this message translates to:
  /// **'A record can\'t be used here'**
  String get zakatPlanningReasonUnsupportedTransition;

  /// No description provided for @zakatPlanningHelpUnsupportedTransition.
  ///
  /// In en, this message translates to:
  /// **'This kind of record has no reviewed planning rule yet. Check the record\'s history.'**
  String get zakatPlanningHelpUnsupportedTransition;

  /// No description provided for @zakatPlanningReasonNegativeBalance.
  ///
  /// In en, this message translates to:
  /// **'Negative balance'**
  String get zakatPlanningReasonNegativeBalance;

  /// No description provided for @zakatPlanningHelpNegativeBalance.
  ///
  /// In en, this message translates to:
  /// **'A selected balance is below zero and is not deducted. Check the account\'s records.'**
  String get zakatPlanningHelpNegativeBalance;

  /// No description provided for @zakatPlanningReasonAnniversaryBeforeRecords.
  ///
  /// In en, this message translates to:
  /// **'Anniversary before your first record'**
  String get zakatPlanningReasonAnniversaryBeforeRecords;

  /// No description provided for @zakatPlanningHelpAnniversaryBeforeRecords.
  ///
  /// In en, this message translates to:
  /// **'The anniversary of your start date falls before your records begin, so it can\'t be checked. Record earlier history.'**
  String get zakatPlanningHelpAnniversaryBeforeRecords;

  /// No description provided for @zakatPlanningReasonConflictingFxRates.
  ///
  /// In en, this message translates to:
  /// **'Conflicting exchange rates'**
  String get zakatPlanningReasonConflictingFxRates;

  /// No description provided for @zakatPlanningHelpConflictingFxRates.
  ///
  /// In en, this message translates to:
  /// **'More than one rate is recorded for this day. Keep one.'**
  String get zakatPlanningHelpConflictingFxRates;

  /// No description provided for @zakatPlanningIssueRepresentationUnresolved.
  ///
  /// In en, this message translates to:
  /// **'Portfolio view not chosen'**
  String get zakatPlanningIssueRepresentationUnresolved;

  /// No description provided for @zakatPlanningHelpRepresentationUnresolved.
  ///
  /// In en, this message translates to:
  /// **'Choose whether a portfolio counts as its total or its holdings, and reconcile a switch.'**
  String get zakatPlanningHelpRepresentationUnresolved;

  /// No description provided for @zakatPlanningIssueLedgerReviewOpen.
  ///
  /// In en, this message translates to:
  /// **'Ledger item to review'**
  String get zakatPlanningIssueLedgerReviewOpen;

  /// No description provided for @zakatPlanningHelpLedgerReviewOpen.
  ///
  /// In en, this message translates to:
  /// **'A counted account has an open review item, such as an unknown balance. Resolve it in the ledger.'**
  String get zakatPlanningHelpLedgerReviewOpen;

  /// No description provided for @zakatPlanningIssueDateOutOfRange.
  ///
  /// In en, this message translates to:
  /// **'Date outside the supported calendar range'**
  String get zakatPlanningIssueDateOutOfRange;

  /// No description provided for @zakatPlanningHelpDateOutOfRange.
  ///
  /// In en, this message translates to:
  /// **'Use dates from 1900 to 2199.'**
  String get zakatPlanningHelpDateOutOfRange;

  /// No description provided for @zakatPlanningIssueUnmappedOperation.
  ///
  /// In en, this message translates to:
  /// **'A record has no planning rule'**
  String get zakatPlanningIssueUnmappedOperation;

  /// No description provided for @zakatPlanningHelpUnmappedOperation.
  ///
  /// In en, this message translates to:
  /// **'This kind of record can\'t be expressed in the planning input. Check the record\'s history.'**
  String get zakatPlanningHelpUnmappedOperation;

  /// No description provided for @zakatPlanningIssueAnniversaryValueUnconfirmed.
  ///
  /// In en, this message translates to:
  /// **'Investment value not confirmed for this date'**
  String get zakatPlanningIssueAnniversaryValueUnconfirmed;

  /// No description provided for @zakatPlanningHelpAnniversaryValueUnconfirmed.
  ///
  /// In en, this message translates to:
  /// **'Record a value for this date, or confirm that the recorded value stands.'**
  String get zakatPlanningHelpAnniversaryValueUnconfirmed;

  /// No description provided for @zakatPlanningIssuePolicyUnknownToBuild.
  ///
  /// In en, this message translates to:
  /// **'Policy version not known to this build'**
  String get zakatPlanningIssuePolicyUnknownToBuild;

  /// No description provided for @zakatPlanningHelpPolicyUnknownToBuild.
  ///
  /// In en, this message translates to:
  /// **'This estimate is shown as it was saved and is not evaluated again.'**
  String get zakatPlanningHelpPolicyUnknownToBuild;

  /// No description provided for @zakatPlanningClassification.
  ///
  /// In en, this message translates to:
  /// **'Comparison: {classification}'**
  String zakatPlanningClassification(String classification);

  /// No description provided for @zakatPlanningClassificationBelow.
  ///
  /// In en, this message translates to:
  /// **'Below the threshold'**
  String get zakatPlanningClassificationBelow;

  /// No description provided for @zakatPlanningClassificationMeets.
  ///
  /// In en, this message translates to:
  /// **'Meets the threshold'**
  String get zakatPlanningClassificationMeets;

  /// No description provided for @zakatPlanningClassificationUnknown.
  ///
  /// In en, this message translates to:
  /// **'Can\'t be compared'**
  String get zakatPlanningClassificationUnknown;

  /// No description provided for @zakatPlanningClassificationAmbiguous.
  ///
  /// In en, this message translates to:
  /// **'Unclear within the day'**
  String get zakatPlanningClassificationAmbiguous;

  /// No description provided for @zakatPlanningEventInterruption.
  ///
  /// In en, this message translates to:
  /// **'Hawl interrupted'**
  String get zakatPlanningEventInterruption;

  /// No description provided for @zakatPlanningEventReachedAnniversary.
  ///
  /// In en, this message translates to:
  /// **'Anniversary reached'**
  String get zakatPlanningEventReachedAnniversary;

  /// No description provided for @zakatPlanningEventStart.
  ///
  /// In en, this message translates to:
  /// **'Hawl start'**
  String get zakatPlanningEventStart;

  /// No description provided for @zakatPlanningEventReview.
  ///
  /// In en, this message translates to:
  /// **'Point to review'**
  String get zakatPlanningEventReview;

  /// No description provided for @zakatPlanningEventProjectedAnniversary.
  ///
  /// In en, this message translates to:
  /// **'Projected anniversary (provisional)'**
  String get zakatPlanningEventProjectedAnniversary;

  /// No description provided for @zakatPlanningHijriMonth1.
  ///
  /// In en, this message translates to:
  /// **'Muharram'**
  String get zakatPlanningHijriMonth1;

  /// No description provided for @zakatPlanningHijriMonth2.
  ///
  /// In en, this message translates to:
  /// **'Safar'**
  String get zakatPlanningHijriMonth2;

  /// No description provided for @zakatPlanningHijriMonth3.
  ///
  /// In en, this message translates to:
  /// **'Rabi al-Awwal'**
  String get zakatPlanningHijriMonth3;

  /// No description provided for @zakatPlanningHijriMonth4.
  ///
  /// In en, this message translates to:
  /// **'Rabi al-Thani'**
  String get zakatPlanningHijriMonth4;

  /// No description provided for @zakatPlanningHijriMonth5.
  ///
  /// In en, this message translates to:
  /// **'Jumada al-Awwal'**
  String get zakatPlanningHijriMonth5;

  /// No description provided for @zakatPlanningHijriMonth6.
  ///
  /// In en, this message translates to:
  /// **'Jumada al-Thani'**
  String get zakatPlanningHijriMonth6;

  /// No description provided for @zakatPlanningHijriMonth7.
  ///
  /// In en, this message translates to:
  /// **'Rajab'**
  String get zakatPlanningHijriMonth7;

  /// No description provided for @zakatPlanningHijriMonth8.
  ///
  /// In en, this message translates to:
  /// **'Shaban'**
  String get zakatPlanningHijriMonth8;

  /// No description provided for @zakatPlanningHijriMonth9.
  ///
  /// In en, this message translates to:
  /// **'Ramadan'**
  String get zakatPlanningHijriMonth9;

  /// No description provided for @zakatPlanningHijriMonth10.
  ///
  /// In en, this message translates to:
  /// **'Shawwal'**
  String get zakatPlanningHijriMonth10;

  /// No description provided for @zakatPlanningHijriMonth11.
  ///
  /// In en, this message translates to:
  /// **'Dhu al-Qadah'**
  String get zakatPlanningHijriMonth11;

  /// No description provided for @zakatPlanningHijriMonth12.
  ///
  /// In en, this message translates to:
  /// **'Dhu al-Hijjah'**
  String get zakatPlanningHijriMonth12;

  /// No description provided for @zakatPlanningHijriDate.
  ///
  /// In en, this message translates to:
  /// **'{day} {month} {year} AH'**
  String zakatPlanningHijriDate(String day, String month, String year);

  /// No description provided for @zakatPlanningDualDate.
  ///
  /// In en, this message translates to:
  /// **'{gregorian} · {hijri}'**
  String zakatPlanningDualDate(String gregorian, String hijri);

  /// No description provided for @zakatPlanningConvention.
  ///
  /// In en, this message translates to:
  /// **'Hijri calendar: {conventionId}'**
  String zakatPlanningConvention(String conventionId);

  /// No description provided for @zakatPlanningTimelineTitle.
  ///
  /// In en, this message translates to:
  /// **'Timeline and comparisons'**
  String get zakatPlanningTimelineTitle;

  /// No description provided for @zakatPlanningEventsHeading.
  ///
  /// In en, this message translates to:
  /// **'Hawl timeline'**
  String get zakatPlanningEventsHeading;

  /// No description provided for @zakatPlanningNoEvents.
  ///
  /// In en, this message translates to:
  /// **'No hawl start in your records yet.'**
  String get zakatPlanningNoEvents;

  /// No description provided for @zakatPlanningPointsHeading.
  ///
  /// In en, this message translates to:
  /// **'Comparisons with nisab'**
  String get zakatPlanningPointsHeading;

  /// No description provided for @zakatPlanningNoPoints.
  ///
  /// In en, this message translates to:
  /// **'No comparison points yet.'**
  String get zakatPlanningNoPoints;

  /// No description provided for @zakatPlanningSelectedBase.
  ///
  /// In en, this message translates to:
  /// **'Selected base: {amount}'**
  String zakatPlanningSelectedBase(String amount);

  /// No description provided for @zakatPlanningKnownSubtotal.
  ///
  /// In en, this message translates to:
  /// **'Known subtotal only: {amount}'**
  String zakatPlanningKnownSubtotal(String amount);

  /// No description provided for @zakatPlanningUnconverted.
  ///
  /// In en, this message translates to:
  /// **'Not converted: {amounts}'**
  String zakatPlanningUnconverted(String amounts);

  /// No description provided for @zakatPlanningBaseUnknown.
  ///
  /// In en, this message translates to:
  /// **'Selected base unknown'**
  String get zakatPlanningBaseUnknown;

  /// No description provided for @zakatPlanningThreshold.
  ///
  /// In en, this message translates to:
  /// **'Nisab threshold: {amount}'**
  String zakatPlanningThreshold(String amount);

  /// No description provided for @zakatPlanningThresholdMissing.
  ///
  /// In en, this message translates to:
  /// **'No nisab threshold: enter a dated gold price'**
  String get zakatPlanningThresholdMissing;

  /// No description provided for @zakatPlanningBenchmarkUsed.
  ///
  /// In en, this message translates to:
  /// **'Gold price of {date}, {days} days old'**
  String zakatPlanningBenchmarkUsed(String date, String days);

  /// No description provided for @zakatPlanningUnobservedPrices.
  ///
  /// In en, this message translates to:
  /// **'Price movements between the gold prices you entered were not assessed.'**
  String get zakatPlanningUnobservedPrices;

  /// No description provided for @zakatPlanningEnterFxAction.
  ///
  /// In en, this message translates to:
  /// **'Enter an exchange rate'**
  String get zakatPlanningEnterFxAction;

  /// No description provided for @zakatPlanningAccountsHeading.
  ///
  /// In en, this message translates to:
  /// **'Accounts not fully counted'**
  String get zakatPlanningAccountsHeading;

  /// No description provided for @zakatPlanningAccountExcluded.
  ///
  /// In en, this message translates to:
  /// **'{name}: excluded'**
  String zakatPlanningAccountExcluded(String name);

  /// No description provided for @zakatPlanningAccountUndecided.
  ///
  /// In en, this message translates to:
  /// **'{name}: not decided'**
  String zakatPlanningAccountUndecided(String name);

  /// No description provided for @zakatPlanningAccountStale.
  ///
  /// In en, this message translates to:
  /// **'{name}: specified amount may be out of date'**
  String zakatPlanningAccountStale(String name);

  /// No description provided for @zakatPlanningAccountsAllCounted.
  ///
  /// In en, this message translates to:
  /// **'Every account counts as you selected.'**
  String get zakatPlanningAccountsAllCounted;

  /// No description provided for @zakatPlanningSavedOn.
  ///
  /// In en, this message translates to:
  /// **'Saved for {date}: {amount}'**
  String zakatPlanningSavedOn(String date, String amount);

  /// No description provided for @zakatPlanningPricesTitle.
  ///
  /// In en, this message translates to:
  /// **'Gold prices'**
  String get zakatPlanningPricesTitle;

  /// No description provided for @zakatPlanningScopeTitle.
  ///
  /// In en, this message translates to:
  /// **'Scope history'**
  String get zakatPlanningScopeTitle;

  /// No description provided for @zakatPlanningStartDateTitle.
  ///
  /// In en, this message translates to:
  /// **'Start date'**
  String get zakatPlanningStartDateTitle;

  /// No description provided for @zakatPlanningEstimatesTitle.
  ///
  /// In en, this message translates to:
  /// **'Saved estimates'**
  String get zakatPlanningEstimatesTitle;

  /// No description provided for @zakatPlanningPaymentsTitle.
  ///
  /// In en, this message translates to:
  /// **'Payments'**
  String get zakatPlanningPaymentsTitle;

  /// No description provided for @zakatPlanningReviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Anniversary review'**
  String get zakatPlanningReviewTitle;

  /// No description provided for @zakatPlanningPricesIntro.
  ///
  /// In en, this message translates to:
  /// **'Enter the gold price you looked up, with its date and source. Prices are never fetched or filled in for you.'**
  String get zakatPlanningPricesIntro;

  /// No description provided for @zakatPlanningPriceNewHeading.
  ///
  /// In en, this message translates to:
  /// **'New gold price'**
  String get zakatPlanningPriceNewHeading;

  /// No description provided for @zakatPlanningPriceReplaceHeading.
  ///
  /// In en, this message translates to:
  /// **'Replace the price of {date}'**
  String zakatPlanningPriceReplaceHeading(String date);

  /// No description provided for @zakatPlanningPriceUnitHeading.
  ///
  /// In en, this message translates to:
  /// **'Price quoted per'**
  String get zakatPlanningPriceUnitHeading;

  /// No description provided for @zakatPlanningUnitFineGram.
  ///
  /// In en, this message translates to:
  /// **'Gram of fine gold (99.99%)'**
  String get zakatPlanningUnitFineGram;

  /// No description provided for @zakatPlanningUnitThaiBar.
  ///
  /// In en, this message translates to:
  /// **'Baht-weight of 96.5% gold bar (15.244 g)'**
  String get zakatPlanningUnitThaiBar;

  /// No description provided for @zakatPlanningUnitShortFineGram.
  ///
  /// In en, this message translates to:
  /// **'gram of fine gold'**
  String get zakatPlanningUnitShortFineGram;

  /// No description provided for @zakatPlanningUnitShortThaiBar.
  ///
  /// In en, this message translates to:
  /// **'baht-weight of 96.5% bar'**
  String get zakatPlanningUnitShortThaiBar;

  /// No description provided for @zakatPlanningOrnamentWarning.
  ///
  /// In en, this message translates to:
  /// **'Use a bar price. Don\'t enter an ornament (jewellery) price as a bar price.'**
  String get zakatPlanningOrnamentWarning;

  /// No description provided for @zakatPlanningPriceLabel.
  ///
  /// In en, this message translates to:
  /// **'Price'**
  String get zakatPlanningPriceLabel;

  /// No description provided for @zakatPlanningPriceSourceLabel.
  ///
  /// In en, this message translates to:
  /// **'Source (where you saw this price)'**
  String get zakatPlanningPriceSourceLabel;

  /// No description provided for @zakatPlanningReasonLabel.
  ///
  /// In en, this message translates to:
  /// **'Reason'**
  String get zakatPlanningReasonLabel;

  /// No description provided for @zakatPlanningReasonRequired.
  ///
  /// In en, this message translates to:
  /// **'Give a reason.'**
  String get zakatPlanningReasonRequired;

  /// No description provided for @zakatPlanningThresholdPreview.
  ///
  /// In en, this message translates to:
  /// **'Nisab threshold on {date}: {amount} (85 g of fine gold)'**
  String zakatPlanningThresholdPreview(String date, String amount);

  /// No description provided for @zakatPlanningPriceFutureDate.
  ///
  /// In en, this message translates to:
  /// **'The price date can\'t be in the future.'**
  String get zakatPlanningPriceFutureDate;

  /// No description provided for @zakatPlanningPriceDateInvalid.
  ///
  /// In en, this message translates to:
  /// **'Use a date that has no other price in use.'**
  String get zakatPlanningPriceDateInvalid;

  /// No description provided for @zakatPlanningUnitRequired.
  ///
  /// In en, this message translates to:
  /// **'Choose the unit of the price.'**
  String get zakatPlanningUnitRequired;

  /// No description provided for @zakatPlanningSavePriceAction.
  ///
  /// In en, this message translates to:
  /// **'Save price'**
  String get zakatPlanningSavePriceAction;

  /// No description provided for @zakatPlanningReplaceAction.
  ///
  /// In en, this message translates to:
  /// **'Replace'**
  String get zakatPlanningReplaceAction;

  /// No description provided for @zakatPlanningRetireAction.
  ///
  /// In en, this message translates to:
  /// **'Retire'**
  String get zakatPlanningRetireAction;

  /// No description provided for @zakatPlanningRetireTitle.
  ///
  /// In en, this message translates to:
  /// **'Retire this price?'**
  String get zakatPlanningRetireTitle;

  /// No description provided for @zakatPlanningRetireBody.
  ///
  /// In en, this message translates to:
  /// **'It stays in the history and no longer counts.'**
  String get zakatPlanningRetireBody;

  /// No description provided for @zakatPlanningCancelAction.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get zakatPlanningCancelAction;

  /// No description provided for @zakatPlanningPriceHistoryHeading.
  ///
  /// In en, this message translates to:
  /// **'Price history'**
  String get zakatPlanningPriceHistoryHeading;

  /// No description provided for @zakatPlanningPriceLine.
  ///
  /// In en, this message translates to:
  /// **'{date}: {price} per {unit}'**
  String zakatPlanningPriceLine(String date, String price, String unit);

  /// No description provided for @zakatPlanningPriceSource.
  ///
  /// In en, this message translates to:
  /// **'Source: {source}'**
  String zakatPlanningPriceSource(String source);

  /// No description provided for @zakatPlanningInUse.
  ///
  /// In en, this message translates to:
  /// **'In use'**
  String get zakatPlanningInUse;

  /// No description provided for @zakatPlanningReplaced.
  ///
  /// In en, this message translates to:
  /// **'Replaced: {reason}'**
  String zakatPlanningReplaced(String reason);

  /// No description provided for @zakatPlanningRetired.
  ///
  /// In en, this message translates to:
  /// **'Retired: {reason}'**
  String zakatPlanningRetired(String reason);

  /// No description provided for @zakatPlanningNoPrices.
  ///
  /// In en, this message translates to:
  /// **'No gold price entered yet.'**
  String get zakatPlanningNoPrices;

  /// No description provided for @zakatPlanningSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved.'**
  String get zakatPlanningSaved;

  /// No description provided for @zakatPlanningScopeIntro.
  ///
  /// In en, this message translates to:
  /// **'Dated choices of what counts. Change them in the ledger\'s selection editor; planning keeps no copy.'**
  String get zakatPlanningScopeIntro;

  /// No description provided for @zakatPlanningScopeLine.
  ///
  /// In en, this message translates to:
  /// **'From {date}: {mode}'**
  String zakatPlanningScopeLine(String date, String mode);

  /// No description provided for @zakatPlanningScopeSpecified.
  ///
  /// In en, this message translates to:
  /// **'From {date}: specified {amount}'**
  String zakatPlanningScopeSpecified(String date, String amount);

  /// No description provided for @zakatPlanningScopeRationale.
  ///
  /// In en, this message translates to:
  /// **'Why: {rationale}'**
  String zakatPlanningScopeRationale(String rationale);

  /// No description provided for @zakatPlanningScopeCurrent.
  ///
  /// In en, this message translates to:
  /// **'Applies today'**
  String get zakatPlanningScopeCurrent;

  /// No description provided for @zakatPlanningScopeNone.
  ///
  /// In en, this message translates to:
  /// **'No selection yet'**
  String get zakatPlanningScopeNone;

  /// No description provided for @zakatPlanningFreshnessFresh.
  ///
  /// In en, this message translates to:
  /// **'Specified amount is up to date'**
  String get zakatPlanningFreshnessFresh;

  /// No description provided for @zakatPlanningFreshnessStale.
  ///
  /// In en, this message translates to:
  /// **'Specified amount may be out of date'**
  String get zakatPlanningFreshnessStale;

  /// No description provided for @zakatPlanningEditSelectionAction.
  ///
  /// In en, this message translates to:
  /// **'Change selection'**
  String get zakatPlanningEditSelectionAction;

  /// No description provided for @zakatPlanningNoAccounts.
  ///
  /// In en, this message translates to:
  /// **'No accounts yet.'**
  String get zakatPlanningNoAccounts;

  /// No description provided for @zakatPlanningStartQuestion.
  ///
  /// In en, this message translates to:
  /// **'Do you know when the amount you selected first reached nisab?'**
  String get zakatPlanningStartQuestion;

  /// No description provided for @zakatPlanningRecordsStartHeading.
  ///
  /// In en, this message translates to:
  /// **'Start found in your records'**
  String get zakatPlanningRecordsStartHeading;

  /// No description provided for @zakatPlanningInferredStart.
  ///
  /// In en, this message translates to:
  /// **'From your records'**
  String get zakatPlanningInferredStart;

  /// No description provided for @zakatPlanningInferredNone.
  ///
  /// In en, this message translates to:
  /// **'Your records don\'t show a start.'**
  String get zakatPlanningInferredNone;

  /// No description provided for @zakatPlanningYourStartHeading.
  ///
  /// In en, this message translates to:
  /// **'Your start date'**
  String get zakatPlanningYourStartHeading;

  /// No description provided for @zakatPlanningAssertionNone.
  ///
  /// In en, this message translates to:
  /// **'You haven\'t given a start date.'**
  String get zakatPlanningAssertionNone;

  /// No description provided for @zakatPlanningAssertionExact.
  ///
  /// In en, this message translates to:
  /// **'Known date: {date}'**
  String zakatPlanningAssertionExact(String date);

  /// No description provided for @zakatPlanningAssertionRange.
  ///
  /// In en, this message translates to:
  /// **'Between {from} and {to}'**
  String zakatPlanningAssertionRange(String from, String to);

  /// No description provided for @zakatPlanningAssertionSource.
  ///
  /// In en, this message translates to:
  /// **'How you know: {source}'**
  String zakatPlanningAssertionSource(String source);

  /// No description provided for @zakatPlanningAssertionReason.
  ///
  /// In en, this message translates to:
  /// **'Reason: {reason}'**
  String zakatPlanningAssertionReason(String reason);

  /// No description provided for @zakatPlanningAssertionSuperseded.
  ///
  /// In en, this message translates to:
  /// **'Revised later'**
  String get zakatPlanningAssertionSuperseded;

  /// No description provided for @zakatPlanningSourceRecorded.
  ///
  /// In en, this message translates to:
  /// **'Records I have'**
  String get zakatPlanningSourceRecorded;

  /// No description provided for @zakatPlanningSourceRecollection.
  ///
  /// In en, this message translates to:
  /// **'My recollection'**
  String get zakatPlanningSourceRecollection;

  /// No description provided for @zakatPlanningSourceEstimate.
  ///
  /// In en, this message translates to:
  /// **'An estimate'**
  String get zakatPlanningSourceEstimate;

  /// No description provided for @zakatPlanningWindow.
  ///
  /// In en, this message translates to:
  /// **'Projected anniversary window (provisional): {from} to {to}'**
  String zakatPlanningWindow(String from, String to);

  /// No description provided for @zakatPlanningConflictRecord.
  ///
  /// In en, this message translates to:
  /// **'Conflicting record: below nisab on'**
  String get zakatPlanningConflictRecord;

  /// No description provided for @zakatPlanningKindHeading.
  ///
  /// In en, this message translates to:
  /// **'What do you know?'**
  String get zakatPlanningKindHeading;

  /// No description provided for @zakatPlanningKindExact.
  ///
  /// In en, this message translates to:
  /// **'A known date'**
  String get zakatPlanningKindExact;

  /// No description provided for @zakatPlanningKindRange.
  ///
  /// In en, this message translates to:
  /// **'A date range'**
  String get zakatPlanningKindRange;

  /// No description provided for @zakatPlanningSourceHeading.
  ///
  /// In en, this message translates to:
  /// **'How do you know it?'**
  String get zakatPlanningSourceHeading;

  /// No description provided for @zakatPlanningCalendarHeading.
  ///
  /// In en, this message translates to:
  /// **'Calendar'**
  String get zakatPlanningCalendarHeading;

  /// No description provided for @zakatPlanningCalendarGregorian.
  ///
  /// In en, this message translates to:
  /// **'Gregorian'**
  String get zakatPlanningCalendarGregorian;

  /// No description provided for @zakatPlanningCalendarHijri.
  ///
  /// In en, this message translates to:
  /// **'Hijri'**
  String get zakatPlanningCalendarHijri;

  /// No description provided for @zakatPlanningRangeFromLabel.
  ///
  /// In en, this message translates to:
  /// **'Earliest date'**
  String get zakatPlanningRangeFromLabel;

  /// No description provided for @zakatPlanningRangeToLabel.
  ///
  /// In en, this message translates to:
  /// **'Latest date'**
  String get zakatPlanningRangeToLabel;

  /// No description provided for @zakatPlanningHijriLabel.
  ///
  /// In en, this message translates to:
  /// **'Hijri date (year-month-day)'**
  String get zakatPlanningHijriLabel;

  /// No description provided for @zakatPlanningHijriHelper.
  ///
  /// In en, this message translates to:
  /// **'For example 1447-05-29'**
  String get zakatPlanningHijriHelper;

  /// No description provided for @zakatPlanningHijriInvalid.
  ///
  /// In en, this message translates to:
  /// **'Not a Hijri date in the supported range.'**
  String get zakatPlanningHijriInvalid;

  /// No description provided for @zakatPlanningHijriReadsAs.
  ///
  /// In en, this message translates to:
  /// **'Reads as {hijri} = {gregorian}'**
  String zakatPlanningHijriReadsAs(String hijri, String gregorian);

  /// No description provided for @zakatPlanningSaveStartAction.
  ///
  /// In en, this message translates to:
  /// **'Save start date'**
  String get zakatPlanningSaveStartAction;

  /// No description provided for @zakatPlanningReviseStartAction.
  ///
  /// In en, this message translates to:
  /// **'Save as a revision'**
  String get zakatPlanningReviseStartAction;

  /// No description provided for @zakatPlanningWithdrawStartAction.
  ///
  /// In en, this message translates to:
  /// **'Withdraw start date'**
  String get zakatPlanningWithdrawStartAction;

  /// No description provided for @zakatPlanningWithdrawStartTitle.
  ///
  /// In en, this message translates to:
  /// **'Withdraw your start date?'**
  String get zakatPlanningWithdrawStartTitle;

  /// No description provided for @zakatPlanningWithdrawKeeps.
  ///
  /// In en, this message translates to:
  /// **'Earlier versions stay in the history. Interruptions found in your records are never removed.'**
  String get zakatPlanningWithdrawKeeps;

  /// No description provided for @zakatPlanningHistoryHeading.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get zakatPlanningHistoryHeading;

  /// No description provided for @zakatPlanningWithdrawn.
  ///
  /// In en, this message translates to:
  /// **'Withdrawn: {reason}'**
  String zakatPlanningWithdrawn(String reason);

  /// No description provided for @zakatPlanningReviewIntro.
  ///
  /// In en, this message translates to:
  /// **'Values on the anniversary date, not today\'s.'**
  String get zakatPlanningReviewIntro;

  /// No description provided for @zakatPlanningAnniversaryOf.
  ///
  /// In en, this message translates to:
  /// **'Anniversary'**
  String get zakatPlanningAnniversaryOf;

  /// No description provided for @zakatPlanningItemOwned.
  ///
  /// In en, this message translates to:
  /// **'Owned on {date}: {balance}'**
  String zakatPlanningItemOwned(String date, String balance);

  /// No description provided for @zakatPlanningItemSelection.
  ///
  /// In en, this message translates to:
  /// **'Selection: {mode}'**
  String zakatPlanningItemSelection(String mode);

  /// No description provided for @zakatPlanningItemContribution.
  ///
  /// In en, this message translates to:
  /// **'Counts: {amount}'**
  String zakatPlanningItemContribution(String amount);

  /// No description provided for @zakatPlanningItemNotCounted.
  ///
  /// In en, this message translates to:
  /// **'Not counted: {status}'**
  String zakatPlanningItemNotCounted(String status);

  /// No description provided for @zakatPlanningContributionIncluded.
  ///
  /// In en, this message translates to:
  /// **'Counted'**
  String get zakatPlanningContributionIncluded;

  /// No description provided for @zakatPlanningContributionExcluded.
  ///
  /// In en, this message translates to:
  /// **'Excluded'**
  String get zakatPlanningContributionExcluded;

  /// No description provided for @zakatPlanningContributionUndecided.
  ///
  /// In en, this message translates to:
  /// **'Not decided'**
  String get zakatPlanningContributionUndecided;

  /// No description provided for @zakatPlanningContributionStale.
  ///
  /// In en, this message translates to:
  /// **'Specified amount may be out of date'**
  String get zakatPlanningContributionStale;

  /// No description provided for @zakatPlanningContributionUnknown.
  ///
  /// In en, this message translates to:
  /// **'Balance unknown'**
  String get zakatPlanningContributionUnknown;

  /// No description provided for @zakatPlanningContributionMissingFx.
  ///
  /// In en, this message translates to:
  /// **'Exchange rate missing'**
  String get zakatPlanningContributionMissingFx;

  /// No description provided for @zakatPlanningItemRate.
  ///
  /// In en, this message translates to:
  /// **'Converted at {rate}'**
  String zakatPlanningItemRate(String rate);

  /// No description provided for @zakatPlanningItemLastValuation.
  ///
  /// In en, this message translates to:
  /// **'Last valuation: {date}'**
  String zakatPlanningItemLastValuation(String date);

  /// No description provided for @zakatPlanningItemNoValuation.
  ///
  /// In en, this message translates to:
  /// **'No valuation recorded'**
  String get zakatPlanningItemNoValuation;

  /// No description provided for @zakatPlanningItemObserved.
  ///
  /// In en, this message translates to:
  /// **'Valued on this date in your records.'**
  String get zakatPlanningItemObserved;

  /// No description provided for @zakatPlanningItemConfirmed.
  ///
  /// In en, this message translates to:
  /// **'You confirmed the recorded value for this date (user-attested).'**
  String get zakatPlanningItemConfirmed;

  /// No description provided for @zakatPlanningRecordValueAction.
  ///
  /// In en, this message translates to:
  /// **'Record a value for this date'**
  String get zakatPlanningRecordValueAction;

  /// No description provided for @zakatPlanningUseRecordedAction.
  ///
  /// In en, this message translates to:
  /// **'Use the recorded value'**
  String get zakatPlanningUseRecordedAction;

  /// No description provided for @zakatPlanningFormulaBaseTimesRate.
  ///
  /// In en, this message translates to:
  /// **'{base} × {rate} = {amount}'**
  String zakatPlanningFormulaBaseTimesRate(
    String base,
    String rate,
    String amount,
  );

  /// No description provided for @zakatPlanningRounded.
  ///
  /// In en, this message translates to:
  /// **'Rounded to the currency\'s smallest unit.'**
  String get zakatPlanningRounded;

  /// No description provided for @zakatPlanningPolicyLine.
  ///
  /// In en, this message translates to:
  /// **'Policy {policyId} (unapproved)'**
  String zakatPlanningPolicyLine(String policyId);

  /// No description provided for @zakatPlanningPreviewAction.
  ///
  /// In en, this message translates to:
  /// **'Review the estimate to save'**
  String get zakatPlanningPreviewAction;

  /// No description provided for @zakatPlanningPreviewHeading.
  ///
  /// In en, this message translates to:
  /// **'Estimate to save'**
  String get zakatPlanningPreviewHeading;

  /// No description provided for @zakatPlanningPreviewBody.
  ///
  /// In en, this message translates to:
  /// **'It is saved exactly as shown. Later records never change it.'**
  String get zakatPlanningPreviewBody;

  /// No description provided for @zakatPlanningDigest.
  ///
  /// In en, this message translates to:
  /// **'Inputs fingerprint: {digest}'**
  String zakatPlanningDigest(String digest);

  /// No description provided for @zakatPlanningSaveEstimateAction.
  ///
  /// In en, this message translates to:
  /// **'Save this estimate'**
  String get zakatPlanningSaveEstimateAction;

  /// No description provided for @zakatPlanningStaleReload.
  ///
  /// In en, this message translates to:
  /// **'Your records changed after this review, so nothing was saved. Reload the review and check it again.'**
  String get zakatPlanningStaleReload;

  /// No description provided for @zakatPlanningReloadAction.
  ///
  /// In en, this message translates to:
  /// **'Reload'**
  String get zakatPlanningReloadAction;

  /// No description provided for @zakatPlanningEstimateSaved.
  ///
  /// In en, this message translates to:
  /// **'Estimate saved.'**
  String get zakatPlanningEstimateSaved;

  /// No description provided for @zakatPlanningEstimateFor.
  ///
  /// In en, this message translates to:
  /// **'Estimate for {date}'**
  String zakatPlanningEstimateFor(String date);

  /// No description provided for @zakatPlanningEstimateAmount.
  ///
  /// In en, this message translates to:
  /// **'{kind}: {amount}'**
  String zakatPlanningEstimateAmount(String kind, String amount);

  /// No description provided for @zakatPlanningAllocated.
  ///
  /// In en, this message translates to:
  /// **'Payments you allocated: {amount}'**
  String zakatPlanningAllocated(String amount);

  /// No description provided for @zakatPlanningRemaining.
  ///
  /// In en, this message translates to:
  /// **'Remaining after your allocations: {amount} (provisional)'**
  String zakatPlanningRemaining(String amount);

  /// No description provided for @zakatPlanningAllocatedMore.
  ///
  /// In en, this message translates to:
  /// **'You allocated {amount} more than the estimate (provisional)'**
  String zakatPlanningAllocatedMore(String amount);

  /// No description provided for @zakatPlanningRevisedAvailable.
  ///
  /// In en, this message translates to:
  /// **'A revised estimate is available'**
  String get zakatPlanningRevisedAvailable;

  /// No description provided for @zakatPlanningCauseLedgerCorrection.
  ///
  /// In en, this message translates to:
  /// **'A ledger record changed'**
  String get zakatPlanningCauseLedgerCorrection;

  /// No description provided for @zakatPlanningCauseSelectionChange.
  ///
  /// In en, this message translates to:
  /// **'Your selection changed'**
  String get zakatPlanningCauseSelectionChange;

  /// No description provided for @zakatPlanningCauseBenchmarkChange.
  ///
  /// In en, this message translates to:
  /// **'A gold price changed'**
  String get zakatPlanningCauseBenchmarkChange;

  /// No description provided for @zakatPlanningCauseFxChange.
  ///
  /// In en, this message translates to:
  /// **'An exchange rate changed'**
  String get zakatPlanningCauseFxChange;

  /// No description provided for @zakatPlanningCauseAssertionChange.
  ///
  /// In en, this message translates to:
  /// **'Your start date changed'**
  String get zakatPlanningCauseAssertionChange;

  /// No description provided for @zakatPlanningCausePolicyVersion.
  ///
  /// In en, this message translates to:
  /// **'The policy version changed'**
  String get zakatPlanningCausePolicyVersion;

  /// No description provided for @zakatPlanningRevisedAmount.
  ///
  /// In en, this message translates to:
  /// **'Revised: {amount}'**
  String zakatPlanningRevisedAmount(String amount);

  /// No description provided for @zakatPlanningSaveRevisionAction.
  ///
  /// In en, this message translates to:
  /// **'Save the revision'**
  String get zakatPlanningSaveRevisionAction;

  /// No description provided for @zakatPlanningRevises.
  ///
  /// In en, this message translates to:
  /// **'Revises an earlier estimate'**
  String get zakatPlanningRevises;

  /// No description provided for @zakatPlanningRevisedLater.
  ///
  /// In en, this message translates to:
  /// **'Revised later; this original stays visible'**
  String get zakatPlanningRevisedLater;

  /// No description provided for @zakatPlanningWithdrawEstimateAction.
  ///
  /// In en, this message translates to:
  /// **'Withdraw'**
  String get zakatPlanningWithdrawEstimateAction;

  /// No description provided for @zakatPlanningWithdrawEstimateTitle.
  ///
  /// In en, this message translates to:
  /// **'Withdraw this estimate?'**
  String get zakatPlanningWithdrawEstimateTitle;

  /// No description provided for @zakatPlanningWithdrawEstimateBody.
  ///
  /// In en, this message translates to:
  /// **'It stays visible with your reason.'**
  String get zakatPlanningWithdrawEstimateBody;

  /// No description provided for @zakatPlanningNoEstimates.
  ///
  /// In en, this message translates to:
  /// **'No saved estimates yet.'**
  String get zakatPlanningNoEstimates;

  /// No description provided for @zakatPlanningPaymentsIntro.
  ///
  /// In en, this message translates to:
  /// **'Record what you paid. A payment is your own note; it is not proof that zakat was distributed or received.'**
  String get zakatPlanningPaymentsIntro;

  /// No description provided for @zakatPlanningPaymentNewHeading.
  ///
  /// In en, this message translates to:
  /// **'New payment'**
  String get zakatPlanningPaymentNewHeading;

  /// No description provided for @zakatPlanningPaymentAmountLabel.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get zakatPlanningPaymentAmountLabel;

  /// No description provided for @zakatPlanningPaymentCurrencyLabel.
  ///
  /// In en, this message translates to:
  /// **'Currency'**
  String get zakatPlanningPaymentCurrencyLabel;

  /// No description provided for @zakatPlanningPaymentDateLabel.
  ///
  /// In en, this message translates to:
  /// **'Payment date'**
  String get zakatPlanningPaymentDateLabel;

  /// No description provided for @zakatPlanningPaymentNoteLabel.
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get zakatPlanningPaymentNoteLabel;

  /// No description provided for @zakatPlanningLinkHeading.
  ///
  /// In en, this message translates to:
  /// **'Spending in your ledger'**
  String get zakatPlanningLinkHeading;

  /// No description provided for @zakatPlanningLinkNone.
  ///
  /// In en, this message translates to:
  /// **'Don\'t link to spending'**
  String get zakatPlanningLinkNone;

  /// No description provided for @zakatPlanningLinkExisting.
  ///
  /// In en, this message translates to:
  /// **'Link to spending I already recorded'**
  String get zakatPlanningLinkExisting;

  /// No description provided for @zakatPlanningLinkCreate.
  ///
  /// In en, this message translates to:
  /// **'Also record this as spending'**
  String get zakatPlanningLinkCreate;

  /// No description provided for @zakatPlanningLinkExpenseLabel.
  ///
  /// In en, this message translates to:
  /// **'Recorded spending'**
  String get zakatPlanningLinkExpenseLabel;

  /// No description provided for @zakatPlanningLinkAccountLabel.
  ///
  /// In en, this message translates to:
  /// **'Spend from account'**
  String get zakatPlanningLinkAccountLabel;

  /// No description provided for @zakatPlanningNoExpenses.
  ///
  /// In en, this message translates to:
  /// **'No recorded spending in this currency.'**
  String get zakatPlanningNoExpenses;

  /// No description provided for @zakatPlanningDatedAmount.
  ///
  /// In en, this message translates to:
  /// **'{date}: {amount}'**
  String zakatPlanningDatedAmount(String date, String amount);

  /// No description provided for @zakatPlanningSavePaymentAction.
  ///
  /// In en, this message translates to:
  /// **'Save payment'**
  String get zakatPlanningSavePaymentAction;

  /// No description provided for @zakatPlanningNotReflected.
  ///
  /// In en, this message translates to:
  /// **'Not reflected in your balances'**
  String get zakatPlanningNotReflected;

  /// No description provided for @zakatPlanningReflected.
  ///
  /// In en, this message translates to:
  /// **'Recorded as spending in your ledger'**
  String get zakatPlanningReflected;

  /// No description provided for @zakatPlanningLinkedVoided.
  ///
  /// In en, this message translates to:
  /// **'Linked spending was voided'**
  String get zakatPlanningLinkedVoided;

  /// No description provided for @zakatPlanningVoided.
  ///
  /// In en, this message translates to:
  /// **'Voided: {reason}'**
  String zakatPlanningVoided(String reason);

  /// No description provided for @zakatPlanningPaymentLine.
  ///
  /// In en, this message translates to:
  /// **'Paid {amount} on {date}'**
  String zakatPlanningPaymentLine(String amount, String date);

  /// No description provided for @zakatPlanningNoPayments.
  ///
  /// In en, this message translates to:
  /// **'No payments recorded yet.'**
  String get zakatPlanningNoPayments;

  /// No description provided for @zakatPlanningAllocateAction.
  ///
  /// In en, this message translates to:
  /// **'Allocate to a saved estimate'**
  String get zakatPlanningAllocateAction;

  /// No description provided for @zakatPlanningAllocateHeading.
  ///
  /// In en, this message translates to:
  /// **'Allocate {amount}'**
  String zakatPlanningAllocateHeading(String amount);

  /// No description provided for @zakatPlanningAllocationAmountLabel.
  ///
  /// In en, this message translates to:
  /// **'Amount to allocate'**
  String get zakatPlanningAllocationAmountLabel;

  /// No description provided for @zakatPlanningAdvanceNote.
  ///
  /// In en, this message translates to:
  /// **'This payment is dated before the anniversary. It stays unallocated unless you confirm, and the allocation then needs review.'**
  String get zakatPlanningAdvanceNote;

  /// No description provided for @zakatPlanningAdvanceConfirm.
  ///
  /// In en, this message translates to:
  /// **'Allocate it anyway (needs review)'**
  String get zakatPlanningAdvanceConfirm;

  /// No description provided for @zakatPlanningAdvanceRequired.
  ///
  /// In en, this message translates to:
  /// **'Confirm the allocation of a payment dated before the anniversary.'**
  String get zakatPlanningAdvanceRequired;

  /// No description provided for @zakatPlanningForeignCurrency.
  ///
  /// In en, this message translates to:
  /// **'No saved estimate is in {currency}, and no conversion rule is approved, so this payment can\'t be allocated.'**
  String zakatPlanningForeignCurrency(String currency);

  /// No description provided for @zakatPlanningNoEstimateToAllocate.
  ///
  /// In en, this message translates to:
  /// **'No saved estimate with an amount to allocate to.'**
  String get zakatPlanningNoEstimateToAllocate;

  /// No description provided for @zakatPlanningSaveAllocationAction.
  ///
  /// In en, this message translates to:
  /// **'Save allocation'**
  String get zakatPlanningSaveAllocationAction;

  /// No description provided for @zakatPlanningAllocationLine.
  ///
  /// In en, this message translates to:
  /// **'Allocated {amount} to the estimate for {date}'**
  String zakatPlanningAllocationLine(String amount, String date);

  /// No description provided for @zakatPlanningAllocationAdvance.
  ///
  /// In en, this message translates to:
  /// **'Advance payment: needs review'**
  String get zakatPlanningAllocationAdvance;

  /// No description provided for @captureInboxTitle.
  ///
  /// In en, this message translates to:
  /// **'Slip inbox'**
  String get captureInboxTitle;

  /// No description provided for @slipFolderHelp.
  ///
  /// In en, this message translates to:
  /// **'Choose a folder containing bank slips. JaiZakat reads supported images there on this device.'**
  String get slipFolderHelp;

  /// No description provided for @slipChooseFolder.
  ///
  /// In en, this message translates to:
  /// **'Choose slip folder'**
  String get slipChooseFolder;

  /// No description provided for @slipAutomaticSetting.
  ///
  /// In en, this message translates to:
  /// **'Read slips automatically'**
  String get slipAutomaticSetting;

  /// No description provided for @slipScanNow.
  ///
  /// In en, this message translates to:
  /// **'Scan now'**
  String get slipScanNow;

  /// No description provided for @slipNotNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get slipNotNow;

  /// No description provided for @slipScanPrompt.
  ///
  /// In en, this message translates to:
  /// **'New slips found. Scan now?'**
  String get slipScanPrompt;

  /// No description provided for @slipReadingCount.
  ///
  /// In en, this message translates to:
  /// **'Reading new slips ({count} remaining)'**
  String slipReadingCount(int count);

  /// No description provided for @slipScanResult.
  ///
  /// In en, this message translates to:
  /// **'{posted} posted · {pending} to review'**
  String slipScanResult(int posted, int pending);

  /// No description provided for @slipFolderUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Some images could not be read. You can still add a slip manually.'**
  String get slipFolderUnavailable;

  /// No description provided for @captureViewImage.
  ///
  /// In en, this message translates to:
  /// **'View original slip'**
  String get captureViewImage;

  /// No description provided for @captureExtraDetails.
  ///
  /// In en, this message translates to:
  /// **'Category and note'**
  String get captureExtraDetails;

  /// No description provided for @captureNeedsReviewCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 slip to review} other{{count} slips to review}}'**
  String captureNeedsReviewCount(int count);

  /// No description provided for @captureEarlierSlips.
  ///
  /// In en, this message translates to:
  /// **'Earlier slips'**
  String get captureEarlierSlips;

  /// No description provided for @captureInboxIntro.
  ///
  /// In en, this message translates to:
  /// **'Slips wait here until you check them. Nothing is added to your records until you confirm.'**
  String get captureInboxIntro;

  /// No description provided for @captureInboxEmpty.
  ///
  /// In en, this message translates to:
  /// **'No slips in the inbox.'**
  String get captureInboxEmpty;

  /// No description provided for @captureAddPhotoAction.
  ///
  /// In en, this message translates to:
  /// **'Add slip from photo'**
  String get captureAddPhotoAction;

  /// No description provided for @captureTakePhotoAction.
  ///
  /// In en, this message translates to:
  /// **'Take a photo of a slip'**
  String get captureTakePhotoAction;

  /// No description provided for @captureEnterManuallyAction.
  ///
  /// In en, this message translates to:
  /// **'Enter manually'**
  String get captureEnterManuallyAction;

  /// No description provided for @captureImageUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Adding a slip from a photo isn\'t available on this phone. You can enter it manually.'**
  String get captureImageUnavailable;

  /// No description provided for @captureImageCancelled.
  ///
  /// In en, this message translates to:
  /// **'No photo was chosen. Nothing was added.'**
  String get captureImageCancelled;

  /// No description provided for @captureImagePermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'JaiZakat can\'t open your photos because access was not allowed. You can enter the slip manually.'**
  String get captureImagePermissionDenied;

  /// No description provided for @captureImagePermissionLimited.
  ///
  /// In en, this message translates to:
  /// **'JaiZakat can see only some of your photos, and no slip was chosen. You can enter it manually.'**
  String get captureImagePermissionLimited;

  /// No description provided for @captureImagePermissionRevoked.
  ///
  /// In en, this message translates to:
  /// **'Photo access was turned off. Slips already in the inbox are kept. You can enter the slip manually.'**
  String get captureImagePermissionRevoked;

  /// No description provided for @captureImageTooLarge.
  ///
  /// In en, this message translates to:
  /// **'This image is larger than 15 MB and was not added.'**
  String get captureImageTooLarge;

  /// No description provided for @captureImageFailed.
  ///
  /// In en, this message translates to:
  /// **'The photo couldn\'t be read. Nothing was added.'**
  String get captureImageFailed;

  /// No description provided for @captureImportEmpty.
  ///
  /// In en, this message translates to:
  /// **'This image is empty and was not added.'**
  String get captureImportEmpty;

  /// No description provided for @captureImportUnsupportedType.
  ///
  /// In en, this message translates to:
  /// **'Only JPEG, PNG, HEIC or WebP images can be added.'**
  String get captureImportUnsupportedType;

  /// No description provided for @captureImportExisting.
  ///
  /// In en, this message translates to:
  /// **'This image is already in the inbox, so that slip was opened.'**
  String get captureImportExisting;

  /// No description provided for @captureStateAwaitingReview.
  ///
  /// In en, this message translates to:
  /// **'To review'**
  String get captureStateAwaitingReview;

  /// No description provided for @captureStateConfirming.
  ///
  /// In en, this message translates to:
  /// **'Finishing — completes when your data is available again'**
  String get captureStateConfirming;

  /// No description provided for @captureStatePosted.
  ///
  /// In en, this message translates to:
  /// **'Posted'**
  String get captureStatePosted;

  /// No description provided for @captureStateDismissed.
  ///
  /// In en, this message translates to:
  /// **'Dismissed'**
  String get captureStateDismissed;

  /// No description provided for @captureItemLine.
  ///
  /// In en, this message translates to:
  /// **'{label}: {value}'**
  String captureItemLine(String label, String value);

  /// No description provided for @captureItemPossibleDuplicate.
  ///
  /// In en, this message translates to:
  /// **'Possible duplicate'**
  String get captureItemPossibleDuplicate;

  /// No description provided for @slipView.
  ///
  /// In en, this message translates to:
  /// **'View slip'**
  String get slipView;

  /// No description provided for @slipSuggestedCurrency.
  ///
  /// In en, this message translates to:
  /// **'SCB layout suggests {code} · Tap to confirm'**
  String slipSuggestedCurrency(Object code);

  /// No description provided for @slipSuggestedDate.
  ///
  /// In en, this message translates to:
  /// **'Suggested from slip'**
  String get slipSuggestedDate;

  /// No description provided for @slipToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get slipToday;

  /// No description provided for @slipCalendar.
  ///
  /// In en, this message translates to:
  /// **'Choose date'**
  String get slipCalendar;

  /// No description provided for @captureReviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Check slip'**
  String get captureReviewTitle;

  /// No description provided for @captureReviewIntro.
  ///
  /// In en, this message translates to:
  /// **'Check each value against the slip. Nothing is posted until you choose what it records, the account and the date, and confirm.'**
  String get captureReviewIntro;

  /// No description provided for @captureSourceManual.
  ///
  /// In en, this message translates to:
  /// **'Entered manually, without an image.'**
  String get captureSourceManual;

  /// No description provided for @captureOcrNotRun.
  ///
  /// In en, this message translates to:
  /// **'Text has not been read from this image yet. Enter the values from the slip.'**
  String get captureOcrNotRun;

  /// No description provided for @captureOcrRecognized.
  ///
  /// In en, this message translates to:
  /// **'Check the values read from your slip.'**
  String get captureOcrRecognized;

  /// No description provided for @captureOcrUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Reading text from images is not available in this build. Enter the values from the slip.'**
  String get captureOcrUnavailable;

  /// No description provided for @captureOcrUnsupportedImage.
  ///
  /// In en, this message translates to:
  /// **'This image can\'t be read. Enter the values from the slip.'**
  String get captureOcrUnsupportedImage;

  /// No description provided for @captureOcrFailed.
  ///
  /// In en, this message translates to:
  /// **'Reading the text failed. Enter the values from the slip.'**
  String get captureOcrFailed;

  /// No description provided for @captureFieldsHeading.
  ///
  /// In en, this message translates to:
  /// **'Other slip details'**
  String get captureFieldsHeading;

  /// No description provided for @captureFieldAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get captureFieldAmount;

  /// No description provided for @captureFieldCurrency.
  ///
  /// In en, this message translates to:
  /// **'Currency'**
  String get captureFieldCurrency;

  /// No description provided for @captureFieldCurrencyHelper.
  ///
  /// In en, this message translates to:
  /// **'Three-letter code, for example THB'**
  String get captureFieldCurrencyHelper;

  /// No description provided for @captureFieldDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get captureFieldDate;

  /// No description provided for @captureFieldTime.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get captureFieldTime;

  /// No description provided for @captureFieldReference.
  ///
  /// In en, this message translates to:
  /// **'Reference number'**
  String get captureFieldReference;

  /// No description provided for @captureFieldCounterparty.
  ///
  /// In en, this message translates to:
  /// **'Other party'**
  String get captureFieldCounterparty;

  /// No description provided for @captureFieldFee.
  ///
  /// In en, this message translates to:
  /// **'Fee'**
  String get captureFieldFee;

  /// No description provided for @captureFieldRead.
  ///
  /// In en, this message translates to:
  /// **'Read from the slip'**
  String get captureFieldRead;

  /// No description provided for @captureFieldNotRead.
  ///
  /// In en, this message translates to:
  /// **'Not read'**
  String get captureFieldNotRead;

  /// No description provided for @captureFieldAmbiguous.
  ///
  /// In en, this message translates to:
  /// **'Several readings — choose one'**
  String get captureFieldAmbiguous;

  /// No description provided for @captureFieldUserEntered.
  ///
  /// In en, this message translates to:
  /// **'Entered by you'**
  String get captureFieldUserEntered;

  /// No description provided for @captureFieldUserCorrected.
  ///
  /// In en, this message translates to:
  /// **'Corrected by you'**
  String get captureFieldUserCorrected;

  /// No description provided for @captureFieldOriginal.
  ///
  /// In en, this message translates to:
  /// **'Read from the slip as {value}'**
  String captureFieldOriginal(String value);

  /// No description provided for @captureFieldNotReadHint.
  ///
  /// In en, this message translates to:
  /// **'Type it from the slip'**
  String get captureFieldNotReadHint;

  /// No description provided for @captureDateHeading.
  ///
  /// In en, this message translates to:
  /// **'Payment date'**
  String get captureDateHeading;

  /// No description provided for @captureDateSlipReadings.
  ///
  /// In en, this message translates to:
  /// **'Readings of the slip date'**
  String get captureDateSlipReadings;

  /// No description provided for @captureDateOtherHint.
  ///
  /// In en, this message translates to:
  /// **'Or type the date. A Buddhist Era year such as 2569 is accepted. A typed date replaces the slip date.'**
  String get captureDateOtherHint;

  /// No description provided for @captureDirectionHeading.
  ///
  /// In en, this message translates to:
  /// **'Transaction type'**
  String get captureDirectionHeading;

  /// No description provided for @captureDirectionIncome.
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get captureDirectionIncome;

  /// No description provided for @captureDirectionSpending.
  ///
  /// In en, this message translates to:
  /// **'Spending'**
  String get captureDirectionSpending;

  /// No description provided for @captureDirectionTransfer.
  ///
  /// In en, this message translates to:
  /// **'Own transfer'**
  String get captureDirectionTransfer;

  /// No description provided for @captureAccountHeading.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get captureAccountHeading;

  /// No description provided for @captureFromAccountHeading.
  ///
  /// In en, this message translates to:
  /// **'From account'**
  String get captureFromAccountHeading;

  /// No description provided for @captureToAccountHeading.
  ///
  /// In en, this message translates to:
  /// **'To account'**
  String get captureToAccountHeading;

  /// No description provided for @captureNoAccounts.
  ///
  /// In en, this message translates to:
  /// **'Add an account first.'**
  String get captureNoAccounts;

  /// No description provided for @captureCategoryHeading.
  ///
  /// In en, this message translates to:
  /// **'Category (optional)'**
  String get captureCategoryHeading;

  /// No description provided for @captureNoteLabel.
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get captureNoteLabel;

  /// No description provided for @captureConfirmAction.
  ///
  /// In en, this message translates to:
  /// **'Confirm and post'**
  String get captureConfirmAction;

  /// No description provided for @captureSaveAction.
  ///
  /// In en, this message translates to:
  /// **'Save without posting'**
  String get captureSaveAction;

  /// No description provided for @captureSaved.
  ///
  /// In en, this message translates to:
  /// **'Slip fields saved. Account, category and note are only saved when you post.'**
  String get captureSaved;

  /// No description provided for @captureEditRejected.
  ///
  /// In en, this message translates to:
  /// **'A value couldn\'t be saved. Check it and try again.'**
  String get captureEditRejected;

  /// No description provided for @captureDismissAction.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get captureDismissAction;

  /// No description provided for @captureDismissTitle.
  ///
  /// In en, this message translates to:
  /// **'Dismiss this slip?'**
  String get captureDismissTitle;

  /// No description provided for @captureDismissBody.
  ///
  /// In en, this message translates to:
  /// **'The slip stays in the inbox as dismissed, with its image, so the same image is recognised if you add it again. Nothing in your records changes.'**
  String get captureDismissBody;

  /// No description provided for @captureDeleteAction.
  ///
  /// In en, this message translates to:
  /// **'Delete slip'**
  String get captureDeleteAction;

  /// No description provided for @captureDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this slip?'**
  String get captureDeleteTitle;

  /// No description provided for @captureDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'This removes the slip, its image, the text read from it and its fingerprint from JaiZakat. Nothing in your records changes. The original photo elsewhere on your phone is not deleted.'**
  String get captureDeleteBody;

  /// No description provided for @captureDeletePostedRefused.
  ///
  /// In en, this message translates to:
  /// **'This slip is linked to an entry. Void the entry in history first.'**
  String get captureDeletePostedRefused;

  /// No description provided for @captureDeleteConfirmingRefused.
  ///
  /// In en, this message translates to:
  /// **'This slip is still being posted. It can be deleted after that finishes.'**
  String get captureDeleteConfirmingRefused;

  /// No description provided for @capturePostedTitle.
  ///
  /// In en, this message translates to:
  /// **'Posted to your records'**
  String get capturePostedTitle;

  /// No description provided for @capturePostedCorrections.
  ///
  /// In en, this message translates to:
  /// **'To change it, correct or void the entry in history.'**
  String get capturePostedCorrections;

  /// No description provided for @captureOpenEntryAction.
  ///
  /// In en, this message translates to:
  /// **'Open the entry'**
  String get captureOpenEntryAction;

  /// No description provided for @captureDuplicateTitle.
  ///
  /// In en, this message translates to:
  /// **'Possible duplicate'**
  String get captureDuplicateTitle;

  /// No description provided for @captureDuplicateIntro.
  ///
  /// In en, this message translates to:
  /// **'This slip looks like a payment already in JaiZakat. Nothing was merged or removed.'**
  String get captureDuplicateIntro;

  /// No description provided for @captureDuplicateAmountDate.
  ///
  /// In en, this message translates to:
  /// **'Same amount and currency, dated within one day'**
  String get captureDuplicateAmountDate;

  /// No description provided for @captureDuplicateReference.
  ///
  /// In en, this message translates to:
  /// **'Same reference number'**
  String get captureDuplicateReference;

  /// No description provided for @captureDuplicateOtherSlip.
  ///
  /// In en, this message translates to:
  /// **'Another slip in the inbox'**
  String get captureDuplicateOtherSlip;

  /// No description provided for @captureDuplicateOtherEntry.
  ///
  /// In en, this message translates to:
  /// **'An entry in your records'**
  String get captureDuplicateOtherEntry;

  /// No description provided for @captureOpenOtherSlipAction.
  ///
  /// In en, this message translates to:
  /// **'Open the other slip'**
  String get captureOpenOtherSlipAction;

  /// No description provided for @captureSeparateAction.
  ///
  /// In en, this message translates to:
  /// **'This is a separate payment'**
  String get captureSeparateAction;

  /// No description provided for @captureSameAction.
  ///
  /// In en, this message translates to:
  /// **'It\'s the same payment'**
  String get captureSameAction;

  /// No description provided for @captureDuplicateSeparateRecorded.
  ///
  /// In en, this message translates to:
  /// **'Recorded as a separate payment.'**
  String get captureDuplicateSeparateRecorded;

  /// No description provided for @captureDuplicateSameRecorded.
  ///
  /// In en, this message translates to:
  /// **'Recorded as the same payment. You can dismiss this slip.'**
  String get captureDuplicateSameRecorded;

  /// No description provided for @captureDuplicateDecide.
  ///
  /// In en, this message translates to:
  /// **'Decide on each possible duplicate before posting.'**
  String get captureDuplicateDecide;

  /// No description provided for @captureIssueNotAwaitingReview.
  ///
  /// In en, this message translates to:
  /// **'This slip can no longer be changed.'**
  String get captureIssueNotAwaitingReview;

  /// No description provided for @captureIssueDirectionRequired.
  ///
  /// In en, this message translates to:
  /// **'Choose what the slip records.'**
  String get captureIssueDirectionRequired;

  /// No description provided for @captureIssueAccountRequired.
  ///
  /// In en, this message translates to:
  /// **'Choose the account.'**
  String get captureIssueAccountRequired;

  /// No description provided for @captureIssueTransferAccountsRequired.
  ///
  /// In en, this message translates to:
  /// **'Choose both accounts of the transfer.'**
  String get captureIssueTransferAccountsRequired;

  /// No description provided for @captureIssueTransferAccountsSame.
  ///
  /// In en, this message translates to:
  /// **'Choose two different accounts.'**
  String get captureIssueTransferAccountsSame;

  /// No description provided for @captureIssueAmountRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter the amount.'**
  String get captureIssueAmountRequired;

  /// No description provided for @captureIssueAmountInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount above zero, with no more decimals than the currency uses.'**
  String get captureIssueAmountInvalid;

  /// No description provided for @captureIssueCurrencyRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter the currency.'**
  String get captureIssueCurrencyRequired;

  /// No description provided for @captureIssueCurrencyUnsupported.
  ///
  /// In en, this message translates to:
  /// **'This currency isn\'t supported.'**
  String get captureIssueCurrencyUnsupported;

  /// No description provided for @captureIssueDateRequired.
  ///
  /// In en, this message translates to:
  /// **'Choose the payment date.'**
  String get captureIssueDateRequired;

  /// No description provided for @captureIssueDateMismatch.
  ///
  /// In en, this message translates to:
  /// **'The date doesn\'t match the slip. Choose the payment date again.'**
  String get captureIssueDateMismatch;

  /// No description provided for @capturePending.
  ///
  /// In en, this message translates to:
  /// **'Your confirmation is saved and will finish when your data is available again. It will not be posted twice.'**
  String get capturePending;

  /// No description provided for @backupTitle.
  ///
  /// In en, this message translates to:
  /// **'Encrypted backup'**
  String get backupTitle;

  /// No description provided for @backupIntro.
  ///
  /// In en, this message translates to:
  /// **'A backup is a copy of all your records, locked with a backup passphrase you choose.'**
  String get backupIntro;

  /// No description provided for @backupForgottenWarning.
  ///
  /// In en, this message translates to:
  /// **'Nobody, including JaiZakat, can recover a forgotten backup passphrase. Without it the backup can\'t be opened.'**
  String get backupForgottenWarning;

  /// No description provided for @backupSeparateFromDeviceLock.
  ///
  /// In en, this message translates to:
  /// **'The backup passphrase is separate from your fingerprint, face unlock and screen lock.'**
  String get backupSeparateFromDeviceLock;

  /// No description provided for @backupKeepCopyElsewhere.
  ///
  /// In en, this message translates to:
  /// **'Backups are kept inside JaiZakat on this phone. To be protected if the phone is lost or reset, or if JaiZakat is removed, use “Save or share” to keep a copy somewhere else.'**
  String get backupKeepCopyElsewhere;

  /// No description provided for @backupPolicyRules.
  ///
  /// In en, this message translates to:
  /// **'Use 12 to 128 characters: letters, digits, spaces, punctuation or Thai. Don\'t start with \"raw:\" or \"x\'\".'**
  String get backupPolicyRules;

  /// No description provided for @backupPassphraseLabel.
  ///
  /// In en, this message translates to:
  /// **'Backup passphrase'**
  String get backupPassphraseLabel;

  /// No description provided for @backupPassphraseConfirmLabel.
  ///
  /// In en, this message translates to:
  /// **'Backup passphrase again'**
  String get backupPassphraseConfirmLabel;

  /// No description provided for @backupUnderstand.
  ///
  /// In en, this message translates to:
  /// **'I understand a forgotten backup passphrase can\'t be recovered'**
  String get backupUnderstand;

  /// No description provided for @backupKeptCount.
  ///
  /// In en, this message translates to:
  /// **'{count} of {max} backups kept on this phone.'**
  String backupKeptCount(String count, String max);

  /// No description provided for @backupReplaceOldestNotice.
  ///
  /// In en, this message translates to:
  /// **'Only {max} backups are kept. A new backup replaces the oldest one after it is verified.'**
  String backupReplaceOldestNotice(String max);

  /// No description provided for @backupReplaceOldest.
  ///
  /// In en, this message translates to:
  /// **'Replace the oldest backup'**
  String get backupReplaceOldest;

  /// No description provided for @backupCreateAction.
  ///
  /// In en, this message translates to:
  /// **'Create encrypted backup'**
  String get backupCreateAction;

  /// No description provided for @backupStageSnapshot.
  ///
  /// In en, this message translates to:
  /// **'Copying your records…'**
  String get backupStageSnapshot;

  /// No description provided for @backupStageContainer.
  ///
  /// In en, this message translates to:
  /// **'Encrypting…'**
  String get backupStageContainer;

  /// No description provided for @backupStageVerifying.
  ///
  /// In en, this message translates to:
  /// **'Checking the backup…'**
  String get backupStageVerifying;

  /// No description provided for @backupStageDone.
  ///
  /// In en, this message translates to:
  /// **'Finishing…'**
  String get backupStageDone;

  /// No description provided for @backupCreatedVerified.
  ///
  /// In en, this message translates to:
  /// **'Backup created and verified'**
  String get backupCreatedVerified;

  /// No description provided for @backupCreatedAt.
  ///
  /// In en, this message translates to:
  /// **'Created {date}'**
  String backupCreatedAt(String date);

  /// No description provided for @backupCountAccounts.
  ///
  /// In en, this message translates to:
  /// **'Accounts: {count}'**
  String backupCountAccounts(String count);

  /// No description provided for @backupCountOperations.
  ///
  /// In en, this message translates to:
  /// **'Entries: {count}'**
  String backupCountOperations(String count);

  /// No description provided for @backupCountRevisions.
  ///
  /// In en, this message translates to:
  /// **'Entry versions: {count}'**
  String backupCountRevisions(String count);

  /// No description provided for @backupCountAttachments.
  ///
  /// In en, this message translates to:
  /// **'Slip images: {count}'**
  String backupCountAttachments(String count);

  /// No description provided for @backupCountCaptureItems.
  ///
  /// In en, this message translates to:
  /// **'Inbox slips: {count}'**
  String backupCountCaptureItems(String count);

  /// No description provided for @backupCountTemplates.
  ///
  /// In en, this message translates to:
  /// **'Templates: {count}'**
  String backupCountTemplates(String count);

  /// No description provided for @backupCountAssessments.
  ///
  /// In en, this message translates to:
  /// **'Saved estimates: {count}'**
  String backupCountAssessments(String count);

  /// No description provided for @backupCountPayments.
  ///
  /// In en, this message translates to:
  /// **'Recorded payments: {count}'**
  String backupCountPayments(String count);

  /// No description provided for @backupShareAction.
  ///
  /// In en, this message translates to:
  /// **'Save or share'**
  String get backupShareAction;

  /// No description provided for @deliveryNotAvailable.
  ///
  /// In en, this message translates to:
  /// **'Save or share isn\'t available on this phone. The backup stays inside JaiZakat.'**
  String get deliveryNotAvailable;

  /// No description provided for @deliveryDelivered.
  ///
  /// In en, this message translates to:
  /// **'The backup was handed over.'**
  String get deliveryDelivered;

  /// No description provided for @deliveryCancelled.
  ///
  /// In en, this message translates to:
  /// **'Nothing was saved or shared.'**
  String get deliveryCancelled;

  /// No description provided for @deliveryFailed.
  ///
  /// In en, this message translates to:
  /// **'Saving or sharing failed. The backup is still kept in JaiZakat.'**
  String get deliveryFailed;

  /// No description provided for @backupIssueTooShort.
  ///
  /// In en, this message translates to:
  /// **'Use at least 12 characters.'**
  String get backupIssueTooShort;

  /// No description provided for @backupIssueTooLong.
  ///
  /// In en, this message translates to:
  /// **'Use at most 128 characters.'**
  String get backupIssueTooLong;

  /// No description provided for @backupIssueDisallowedCharacter.
  ///
  /// In en, this message translates to:
  /// **'Use only letters, digits, spaces, punctuation or Thai characters, with no emoji or other scripts.'**
  String get backupIssueDisallowedCharacter;

  /// No description provided for @backupIssueRawKeySyntax.
  ///
  /// In en, this message translates to:
  /// **'A backup passphrase can\'t start with \"raw:\" or \"x\'\".'**
  String get backupIssueRawKeySyntax;

  /// No description provided for @backupIssueConfirmationMismatch.
  ///
  /// In en, this message translates to:
  /// **'The two entries don\'t match.'**
  String get backupIssueConfirmationMismatch;

  /// No description provided for @backupOutcomeCancelled.
  ///
  /// In en, this message translates to:
  /// **'The backup was cancelled. Nothing was kept.'**
  String get backupOutcomeCancelled;

  /// No description provided for @backupOutcomeRetentionLimit.
  ///
  /// In en, this message translates to:
  /// **'{max} backups are already kept. Choose to replace the oldest one.'**
  String backupOutcomeRetentionLimit(String max);

  /// No description provided for @backupOutcomeStorageUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Your records aren\'t available right now, so no backup was made.'**
  String get backupOutcomeStorageUnavailable;

  /// No description provided for @backupOutcomeStorageFull.
  ///
  /// In en, this message translates to:
  /// **'Not enough storage for a backup. Nothing was kept.'**
  String get backupOutcomeStorageFull;

  /// No description provided for @backupOutcomeIoFailure.
  ///
  /// In en, this message translates to:
  /// **'The backup couldn\'t be written. Nothing was kept.'**
  String get backupOutcomeIoFailure;

  /// No description provided for @backupOutcomeVerificationFailed.
  ///
  /// In en, this message translates to:
  /// **'The backup failed its check and was not kept. Try again.'**
  String get backupOutcomeVerificationFailed;

  /// No description provided for @restoreBackupTitle.
  ///
  /// In en, this message translates to:
  /// **'Restore from a backup'**
  String get restoreBackupTitle;

  /// No description provided for @restoreBackupIntro.
  ///
  /// In en, this message translates to:
  /// **'Restoring replaces all records on this phone with the backup. Nothing is merged.'**
  String get restoreBackupIntro;

  /// No description provided for @restoreBackupSources.
  ///
  /// In en, this message translates to:
  /// **'Choose a backup kept in JaiZakat on this phone, or import a backup file, for example one saved from another phone.'**
  String get restoreBackupSources;

  /// No description provided for @restoreBackupNone.
  ///
  /// In en, this message translates to:
  /// **'No backups are kept on this phone.'**
  String get restoreBackupNone;

  /// No description provided for @restoreBackupPassphraseLabel.
  ///
  /// In en, this message translates to:
  /// **'Backup passphrase'**
  String get restoreBackupPassphraseLabel;

  /// No description provided for @restoreBackupCheckAction.
  ///
  /// In en, this message translates to:
  /// **'Open backup'**
  String get restoreBackupCheckAction;

  /// No description provided for @restoreBackupChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking the backup…'**
  String get restoreBackupChecking;

  /// No description provided for @restoreBackupSummaryHeading.
  ///
  /// In en, this message translates to:
  /// **'This backup'**
  String get restoreBackupSummaryHeading;

  /// No description provided for @restoreBackupAppVersion.
  ///
  /// In en, this message translates to:
  /// **'Made with app version {version}'**
  String restoreBackupAppVersion(String version);

  /// No description provided for @restoreBackupSchemaVersion.
  ///
  /// In en, this message translates to:
  /// **'Data format {version}'**
  String restoreBackupSchemaVersion(String version);

  /// No description provided for @restoreBackupUnknownRules.
  ///
  /// In en, this message translates to:
  /// **'Saved estimates made under rules this version doesn\'t know ({ids}) are restored for viewing only.'**
  String restoreBackupUnknownRules(String ids);

  /// No description provided for @restoreBackupReplaceWarning.
  ///
  /// In en, this message translates to:
  /// **'Your current records on this phone will be replaced by this backup. Nothing is merged.'**
  String get restoreBackupReplaceWarning;

  /// No description provided for @restoreBackupReplaceUnderstand.
  ///
  /// In en, this message translates to:
  /// **'I understand my current records will be replaced'**
  String get restoreBackupReplaceUnderstand;

  /// No description provided for @restoreBackupResetWarning.
  ///
  /// In en, this message translates to:
  /// **'Your current records can\'t be read. Restoring removes them and their key, as a reset does.'**
  String get restoreBackupResetWarning;

  /// No description provided for @restoreBackupResetUnderstand.
  ///
  /// In en, this message translates to:
  /// **'I understand the unreadable records will be removed'**
  String get restoreBackupResetUnderstand;

  /// No description provided for @restoreBackupFirstAction.
  ///
  /// In en, this message translates to:
  /// **'Back up current records first'**
  String get restoreBackupFirstAction;

  /// No description provided for @restoreBackupReplaceAction.
  ///
  /// In en, this message translates to:
  /// **'Replace my current records'**
  String get restoreBackupReplaceAction;

  /// No description provided for @restoreBackupReplacing.
  ///
  /// In en, this message translates to:
  /// **'Restoring… Keep JaiZakat open.'**
  String get restoreBackupReplacing;

  /// No description provided for @restoreBackupCompleted.
  ///
  /// In en, this message translates to:
  /// **'Records restored from the backup.'**
  String get restoreBackupCompleted;

  /// No description provided for @restoreBackupChooseOther.
  ///
  /// In en, this message translates to:
  /// **'Choose another backup'**
  String get restoreBackupChooseOther;

  /// No description provided for @restoreOutcomeDamaged.
  ///
  /// In en, this message translates to:
  /// **'This file is damaged or is not a JaiZakat backup. Nothing changed.'**
  String get restoreOutcomeDamaged;

  /// No description provided for @restoreOutcomeWrongPassphrase.
  ///
  /// In en, this message translates to:
  /// **'Passphrase incorrect. Nothing changed. You can try again.'**
  String get restoreOutcomeWrongPassphrase;

  /// No description provided for @restoreOutcomeIncompatibleNewer.
  ///
  /// In en, this message translates to:
  /// **'Update the app to restore this backup. Nothing changed.'**
  String get restoreOutcomeIncompatibleNewer;

  /// No description provided for @restoreOutcomeIncompatibleOlder.
  ///
  /// In en, this message translates to:
  /// **'This backup is too old for this version of the app. Nothing changed.'**
  String get restoreOutcomeIncompatibleOlder;

  /// No description provided for @restoreOutcomeIncompatibleFormat.
  ///
  /// In en, this message translates to:
  /// **'This backup uses a format this version can\'t read. Nothing changed.'**
  String get restoreOutcomeIncompatibleFormat;

  /// No description provided for @restoreOutcomeStorageFull.
  ///
  /// In en, this message translates to:
  /// **'Not enough storage to restore. Nothing changed.'**
  String get restoreOutcomeStorageFull;

  /// No description provided for @restoreOutcomeIoFailure.
  ///
  /// In en, this message translates to:
  /// **'The backup couldn\'t be read or written. Nothing changed.'**
  String get restoreOutcomeIoFailure;

  /// No description provided for @restoreImportFileOption.
  ///
  /// In en, this message translates to:
  /// **'Import a backup file'**
  String get restoreImportFileOption;

  /// No description provided for @restoreImportFileHint.
  ///
  /// In en, this message translates to:
  /// **'Enter its passphrase, then choose the file.'**
  String get restoreImportFileHint;

  /// No description provided for @restoreImportCancelled.
  ///
  /// In en, this message translates to:
  /// **'No file was chosen. Nothing changed.'**
  String get restoreImportCancelled;

  /// No description provided for @restoreImportPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'JaiZakat wasn\'t allowed to open that file. Nothing changed.'**
  String get restoreImportPermissionDenied;

  /// No description provided for @restoreImportUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Importing a backup file isn\'t available on this phone. Nothing changed.'**
  String get restoreImportUnavailable;

  /// No description provided for @restoreImportFailed.
  ///
  /// In en, this message translates to:
  /// **'The file couldn\'t be opened. Nothing changed.'**
  String get restoreImportFailed;

  /// No description provided for @restoreRefusalNotConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Confirm the replacement first.'**
  String get restoreRefusalNotConfirmed;

  /// No description provided for @restoreRefusalResetRequired.
  ///
  /// In en, this message translates to:
  /// **'Confirm that the unreadable records will be removed.'**
  String get restoreRefusalResetRequired;

  /// No description provided for @restoreRefusalIdentityConflict.
  ///
  /// In en, this message translates to:
  /// **'The records on this phone changed. Open the backup again.'**
  String get restoreRefusalIdentityConflict;

  /// No description provided for @restoreRefusalNotReplaceable.
  ///
  /// In en, this message translates to:
  /// **'The records on this phone can\'t be replaced right now. Use the reset on the start screen instead.'**
  String get restoreRefusalNotReplaceable;

  /// No description provided for @restoreRefusalCancelled.
  ///
  /// In en, this message translates to:
  /// **'The restore stopped because JaiZakat was closed or locked. Nothing changed.'**
  String get restoreRefusalCancelled;

  /// No description provided for @settingsBackupHeading.
  ///
  /// In en, this message translates to:
  /// **'Backups'**
  String get settingsBackupHeading;

  /// No description provided for @reportsTitle.
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get reportsTitle;

  /// No description provided for @reportsEntryAction.
  ///
  /// In en, this message translates to:
  /// **'Reports and CSV export'**
  String get reportsEntryAction;

  /// No description provided for @reportsIntro.
  ///
  /// In en, this message translates to:
  /// **'Reports are built on this phone from your records. Nothing is sent anywhere.'**
  String get reportsIntro;

  /// No description provided for @reportsSummaryTitle.
  ///
  /// In en, this message translates to:
  /// **'Ledger summary'**
  String get reportsSummaryTitle;

  /// No description provided for @reportsHistoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Transaction history'**
  String get reportsHistoryTitle;

  /// No description provided for @reportsPaymentsTitle.
  ///
  /// In en, this message translates to:
  /// **'Recorded Zakat payments'**
  String get reportsPaymentsTitle;

  /// No description provided for @reportsAssessmentsTitle.
  ///
  /// In en, this message translates to:
  /// **'Saved planning estimates'**
  String get reportsAssessmentsTitle;

  /// No description provided for @reportsAsOfLabel.
  ///
  /// In en, this message translates to:
  /// **'As of'**
  String get reportsAsOfLabel;

  /// No description provided for @reportsRecorded.
  ///
  /// In en, this message translates to:
  /// **'Recorded: {amount}'**
  String reportsRecorded(String amount);

  /// No description provided for @reportsSelectedAmount.
  ///
  /// In en, this message translates to:
  /// **'Selected: {amount}'**
  String reportsSelectedAmount(String amount);

  /// No description provided for @reportsSelectedStale.
  ///
  /// In en, this message translates to:
  /// **'Specified amount out of date: the balance changed. Confirm it again.'**
  String get reportsSelectedStale;

  /// No description provided for @reportsLastValuation.
  ///
  /// In en, this message translates to:
  /// **'Last value recorded for {date}'**
  String reportsLastValuation(String date);

  /// No description provided for @reportsUndecided.
  ///
  /// In en, this message translates to:
  /// **'Not decided yet: {names}'**
  String reportsUndecided(String names);

  /// No description provided for @reportsIssuesHeading.
  ///
  /// In en, this message translates to:
  /// **'Needs review'**
  String get reportsIssuesHeading;

  /// No description provided for @reportsDirectionIn.
  ///
  /// In en, this message translates to:
  /// **'In'**
  String get reportsDirectionIn;

  /// No description provided for @reportsDirectionOut.
  ///
  /// In en, this message translates to:
  /// **'Out'**
  String get reportsDirectionOut;

  /// No description provided for @reportsDirectionObserved.
  ///
  /// In en, this message translates to:
  /// **'Recorded value'**
  String get reportsDirectionObserved;

  /// No description provided for @reportsHistoryMovement.
  ///
  /// In en, this message translates to:
  /// **'{direction}: {account}, {amount}'**
  String reportsHistoryMovement(
    String direction,
    String account,
    String amount,
  );

  /// No description provided for @reportsHistoryFee.
  ///
  /// In en, this message translates to:
  /// **'Fee: {amount}'**
  String reportsHistoryFee(String amount);

  /// No description provided for @reportsHistoryCounterpart.
  ///
  /// In en, this message translates to:
  /// **'Other side: {name}'**
  String reportsHistoryCounterpart(String name);

  /// No description provided for @reportsHistoryShowing.
  ///
  /// In en, this message translates to:
  /// **'Showing {shown} of {total} lines'**
  String reportsHistoryShowing(String shown, String total);

  /// No description provided for @reportsPaymentsNotice.
  ///
  /// In en, this message translates to:
  /// **'Payments are listed as you recorded them in Zakat planning. JaiZakat does not work out a remaining balance.'**
  String get reportsPaymentsNotice;

  /// No description provided for @reportsPaymentTitle.
  ///
  /// In en, this message translates to:
  /// **'{amount} · {date}'**
  String reportsPaymentTitle(String amount, String date);

  /// No description provided for @reportsPaymentAlsoSpending.
  ///
  /// In en, this message translates to:
  /// **'Also recorded as spending in your ledger, so it is counted once.'**
  String get reportsPaymentAlsoSpending;

  /// No description provided for @reportsPaymentExpenseVoided.
  ///
  /// In en, this message translates to:
  /// **'The linked ledger expense was voided.'**
  String get reportsPaymentExpenseVoided;

  /// No description provided for @reportsPaymentLinked.
  ///
  /// In en, this message translates to:
  /// **'Linked saved estimates: {count}'**
  String reportsPaymentLinked(String count);

  /// No description provided for @reportsPaymentReceipt.
  ///
  /// In en, this message translates to:
  /// **'Receipt attached'**
  String get reportsPaymentReceipt;

  /// No description provided for @reportsPaymentNoReceipt.
  ///
  /// In en, this message translates to:
  /// **'No receipt attached'**
  String get reportsPaymentNoReceipt;

  /// No description provided for @reportsPaymentAdvance.
  ///
  /// In en, this message translates to:
  /// **'Recorded before its estimate\'s date. Review it in Zakat planning.'**
  String get reportsPaymentAdvance;

  /// No description provided for @reportsPaymentsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No recorded payments.'**
  String get reportsPaymentsEmpty;

  /// No description provided for @reportsBannerTitle.
  ///
  /// In en, this message translates to:
  /// **'Provisional planning output'**
  String get reportsBannerTitle;

  /// No description provided for @reportsProvisionalLabel.
  ///
  /// In en, this message translates to:
  /// **'Provisional planning estimate — not a religious ruling and not a confirmed amount.'**
  String get reportsProvisionalLabel;

  /// No description provided for @reportsUnapprovedPolicyLabel.
  ///
  /// In en, this message translates to:
  /// **'Policy {policyId}: not approved by a qualified Shafi\'i reviewer.'**
  String reportsUnapprovedPolicyLabel(String policyId);

  /// No description provided for @reportsBannerReadOnly.
  ///
  /// In en, this message translates to:
  /// **'Saved estimates are shown for reading only. Each one shows the policy it was made under.'**
  String get reportsBannerReadOnly;

  /// No description provided for @reportsAssessmentFor.
  ///
  /// In en, this message translates to:
  /// **'Saved estimate for {date}'**
  String reportsAssessmentFor(String date);

  /// No description provided for @reportsAssessmentPolicy.
  ///
  /// In en, this message translates to:
  /// **'Policy: {policyId}'**
  String reportsAssessmentPolicy(String policyId);

  /// No description provided for @reportsPolicyUnknownToBuild.
  ///
  /// In en, this message translates to:
  /// **'This build does not include this policy. The estimate is shown for reading only.'**
  String get reportsPolicyUnknownToBuild;

  /// No description provided for @reportsAssessmentProvisionalAmount.
  ///
  /// In en, this message translates to:
  /// **'Provisional estimate: {amount}'**
  String reportsAssessmentProvisionalAmount(String amount);

  /// No description provided for @reportsAssessmentIllustrativeAmount.
  ///
  /// In en, this message translates to:
  /// **'Illustrative estimate, needs review: {amount}'**
  String reportsAssessmentIllustrativeAmount(String amount);

  /// No description provided for @reportsAssessmentNoAmount.
  ///
  /// In en, this message translates to:
  /// **'No estimate amount was produced.'**
  String get reportsAssessmentNoAmount;

  /// No description provided for @reportsAssessmentAllocated.
  ///
  /// In en, this message translates to:
  /// **'Your allocations: {amount}'**
  String reportsAssessmentAllocated(String amount);

  /// No description provided for @reportsAssessmentRemaining.
  ///
  /// In en, this message translates to:
  /// **'Remaining after your allocations (provisional): {amount}'**
  String reportsAssessmentRemaining(String amount);

  /// No description provided for @reportsAssessmentRevises.
  ///
  /// In en, this message translates to:
  /// **'Replaces an earlier estimate.'**
  String get reportsAssessmentRevises;

  /// No description provided for @reportsAssessmentRevisedLater.
  ///
  /// In en, this message translates to:
  /// **'Replaced by a later estimate.'**
  String get reportsAssessmentRevisedLater;

  /// No description provided for @reportsAssessmentWithdrawn.
  ///
  /// In en, this message translates to:
  /// **'Withdrawn: {reason}'**
  String reportsAssessmentWithdrawn(String reason);

  /// No description provided for @reportsAssessmentsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No saved estimates.'**
  String get reportsAssessmentsEmpty;

  /// No description provided for @reportsUnavailableChanged.
  ///
  /// In en, this message translates to:
  /// **'Your records kept changing while the report was read. Try again.'**
  String get reportsUnavailableChanged;

  /// No description provided for @reportsPlanningNotWired.
  ///
  /// In en, this message translates to:
  /// **'Available after Zakat planning is installed.'**
  String get reportsPlanningNotWired;

  /// No description provided for @reportsPlanningNotInstalled.
  ///
  /// In en, this message translates to:
  /// **'Zakat planning has not been set up in these records yet.'**
  String get reportsPlanningNotInstalled;

  /// No description provided for @reportsExportAction.
  ///
  /// In en, this message translates to:
  /// **'Export as CSV'**
  String get reportsExportAction;

  /// No description provided for @reportsExportWarningTitle.
  ///
  /// In en, this message translates to:
  /// **'This file is not encrypted'**
  String get reportsExportWarningTitle;

  /// No description provided for @reportsExportWarning.
  ///
  /// In en, this message translates to:
  /// **'The CSV file is plain text. Anyone who can open it can read these records. JaiZakat does not keep a copy.'**
  String get reportsExportWarning;

  /// No description provided for @reportsExportAcknowledge.
  ///
  /// In en, this message translates to:
  /// **'I understand this file is not encrypted'**
  String get reportsExportAcknowledge;

  /// No description provided for @reportsExportConfirm.
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get reportsExportConfirm;

  /// No description provided for @reportsExportClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get reportsExportClose;

  /// No description provided for @reportsExportWorking.
  ///
  /// In en, this message translates to:
  /// **'Preparing the file…'**
  String get reportsExportWorking;

  /// No description provided for @reportsExportDelivered.
  ///
  /// In en, this message translates to:
  /// **'The file was handed over. JaiZakat kept no copy.'**
  String get reportsExportDelivered;

  /// No description provided for @reportsExportNotAvailable.
  ///
  /// In en, this message translates to:
  /// **'Save or share isn\'t available on this phone. No file was written.'**
  String get reportsExportNotAvailable;

  /// No description provided for @reportsExportFailed.
  ///
  /// In en, this message translates to:
  /// **'Saving or sharing failed. JaiZakat kept no copy.'**
  String get reportsExportFailed;

  /// No description provided for @reportsExportNeedsAcknowledgement.
  ///
  /// In en, this message translates to:
  /// **'Confirm that you understand the file is not encrypted.'**
  String get reportsExportNeedsAcknowledgement;

  /// No description provided for @reportsExportScope.
  ///
  /// In en, this message translates to:
  /// **'Based only on records and choices entered in JaiZakat.'**
  String get reportsExportScope;

  /// No description provided for @dailyAddRecord.
  ///
  /// In en, this message translates to:
  /// **'Add record'**
  String get dailyAddRecord;

  /// No description provided for @dailyEntryTitle.
  ///
  /// In en, this message translates to:
  /// **'Add record'**
  String get dailyEntryTitle;

  /// No description provided for @dailyEntrySpending.
  ///
  /// In en, this message translates to:
  /// **'Spending'**
  String get dailyEntrySpending;

  /// No description provided for @dailyEntryIncome.
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get dailyEntryIncome;

  /// No description provided for @dailyEntryTransfer.
  ///
  /// In en, this message translates to:
  /// **'Transfer'**
  String get dailyEntryTransfer;

  /// No description provided for @dailyEntryAmountLabel.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get dailyEntryAmountLabel;

  /// No description provided for @dailyEntryAmountHint.
  ///
  /// In en, this message translates to:
  /// **'Type the amount on the keypad'**
  String get dailyEntryAmountHint;

  /// No description provided for @dailyEntryCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get dailyEntryCategory;

  /// No description provided for @dailyEntrySuggested.
  ///
  /// In en, this message translates to:
  /// **'Suggested from your earlier record'**
  String get dailyEntrySuggested;

  /// No description provided for @dailyEntryAccount.
  ///
  /// In en, this message translates to:
  /// **'From account'**
  String get dailyEntryAccount;

  /// No description provided for @dailyEntryAccountIncome.
  ///
  /// In en, this message translates to:
  /// **'To account'**
  String get dailyEntryAccountIncome;

  /// No description provided for @dailyEntryNote.
  ///
  /// In en, this message translates to:
  /// **'Note (shop or description)'**
  String get dailyEntryNote;

  /// No description provided for @dailyEntrySave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get dailyEntrySave;

  /// No description provided for @dailyEntrySaved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get dailyEntrySaved;

  /// No description provided for @dailyEntryNeedAmount.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount above zero.'**
  String get dailyEntryNeedAmount;

  /// No description provided for @dailyEntryNeedAccount.
  ///
  /// In en, this message translates to:
  /// **'Choose an account.'**
  String get dailyEntryNeedAccount;

  /// No description provided for @dailyEntryNoAccounts.
  ///
  /// In en, this message translates to:
  /// **'Add a THB account or use Detailed entry for other currencies.'**
  String get dailyEntryNoAccounts;

  /// No description provided for @dailyEntryFailed.
  ///
  /// In en, this message translates to:
  /// **'Not saved. Your entry is still here; try again.'**
  String get dailyEntryFailed;

  /// No description provided for @dailyKeyBackspace.
  ///
  /// In en, this message translates to:
  /// **'Delete last digit'**
  String get dailyKeyBackspace;

  /// No description provided for @dailyKeyClear.
  ///
  /// In en, this message translates to:
  /// **'Clear amount'**
  String get dailyKeyClear;

  /// No description provided for @dailyKeyPlus.
  ///
  /// In en, this message translates to:
  /// **'Plus'**
  String get dailyKeyPlus;

  /// No description provided for @dailyKeyMinus.
  ///
  /// In en, this message translates to:
  /// **'Minus'**
  String get dailyKeyMinus;

  /// No description provided for @dailyKeyTimes.
  ///
  /// In en, this message translates to:
  /// **'Times'**
  String get dailyKeyTimes;

  /// No description provided for @dailyKeyDivide.
  ///
  /// In en, this message translates to:
  /// **'Divided by'**
  String get dailyKeyDivide;

  /// No description provided for @dailyKeyPoint.
  ///
  /// In en, this message translates to:
  /// **'Decimal point'**
  String get dailyKeyPoint;

  /// No description provided for @dailyCategoryFood.
  ///
  /// In en, this message translates to:
  /// **'Food'**
  String get dailyCategoryFood;

  /// No description provided for @dailyCategoryTransport.
  ///
  /// In en, this message translates to:
  /// **'Transport'**
  String get dailyCategoryTransport;

  /// No description provided for @dailyCategoryShopping.
  ///
  /// In en, this message translates to:
  /// **'Shopping'**
  String get dailyCategoryShopping;

  /// No description provided for @dailyCategoryBills.
  ///
  /// In en, this message translates to:
  /// **'Bills'**
  String get dailyCategoryBills;

  /// No description provided for @dailyCategoryHealth.
  ///
  /// In en, this message translates to:
  /// **'Health'**
  String get dailyCategoryHealth;

  /// No description provided for @dailyCategoryFamily.
  ///
  /// In en, this message translates to:
  /// **'Family'**
  String get dailyCategoryFamily;

  /// No description provided for @dailyCategorySadaqah.
  ///
  /// In en, this message translates to:
  /// **'Sadaqah'**
  String get dailyCategorySadaqah;

  /// No description provided for @dailyCategorySalary.
  ///
  /// In en, this message translates to:
  /// **'Salary'**
  String get dailyCategorySalary;

  /// No description provided for @dailyCategoryOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get dailyCategoryOther;

  /// No description provided for @dailyEntryAddTag.
  ///
  /// In en, this message translates to:
  /// **'Add a tag'**
  String get dailyEntryAddTag;

  /// No description provided for @dailyTag.
  ///
  /// In en, this message translates to:
  /// **'Tag {tag}'**
  String dailyTag(String tag);

  /// No description provided for @dailyRemoveTag.
  ///
  /// In en, this message translates to:
  /// **'Remove tag {tag}'**
  String dailyRemoveTag(String tag);

  /// No description provided for @homeActivity.
  ///
  /// In en, this message translates to:
  /// **'Recent activity'**
  String get homeActivity;

  /// No description provided for @fullEntry.
  ///
  /// In en, this message translates to:
  /// **'Detailed entry'**
  String get fullEntry;

  /// No description provided for @homeTools.
  ///
  /// In en, this message translates to:
  /// **'More tools'**
  String get homeTools;

  /// No description provided for @homeEmptyActivity.
  ///
  /// In en, this message translates to:
  /// **'Your latest records will appear here.'**
  String get homeEmptyActivity;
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
