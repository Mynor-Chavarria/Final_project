import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_es.dart';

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

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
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
    Locale('es'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Banca App'**
  String get appTitle;

  /// No description provided for @balance.
  ///
  /// In en, this message translates to:
  /// **'Balance'**
  String get balance;

  /// No description provided for @transactions.
  ///
  /// In en, this message translates to:
  /// **'Transactions'**
  String get transactions;

  /// No description provided for @welcome.
  ///
  /// In en, this message translates to:
  /// **'Welcome!'**
  String get welcome;

  /// No description provided for @login.
  ///
  /// In en, this message translates to:
  /// **'Login'**
  String get login;

  /// No description provided for @createAccount.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get createAccount;

  /// No description provided for @username.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get username;

  /// No description provided for @emailAddress.
  ///
  /// In en, this message translates to:
  /// **'Email Address'**
  String get emailAddress;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @forgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get forgotPassword;

  /// No description provided for @forgotPasswordTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset password'**
  String get forgotPasswordTitle;

  /// No description provided for @forgotPasswordDescription.
  ///
  /// In en, this message translates to:
  /// **'Enter your email and we will send you a link to create a new password.'**
  String get forgotPasswordDescription;

  /// No description provided for @forgotPasswordSend.
  ///
  /// In en, this message translates to:
  /// **'Send link'**
  String get forgotPasswordSend;

  /// No description provided for @forgotPasswordSent.
  ///
  /// In en, this message translates to:
  /// **'If the email is registered, you will receive a link to reset your password. Check your spam folder too.'**
  String get forgotPasswordSent;

  /// No description provided for @forgotPasswordFailed.
  ///
  /// In en, this message translates to:
  /// **'The email could not be sent. Please try again later.'**
  String get forgotPasswordFailed;

  /// No description provided for @notUser.
  ///
  /// In en, this message translates to:
  /// **'Don\'t have an account?'**
  String get notUser;

  /// No description provided for @registerNow.
  ///
  /// In en, this message translates to:
  /// **'Register now'**
  String get registerNow;

  /// No description provided for @alreadyHaveAccount.
  ///
  /// In en, this message translates to:
  /// **'Already have an account?'**
  String get alreadyHaveAccount;

  /// No description provided for @orContinueWith.
  ///
  /// In en, this message translates to:
  /// **'Or continue with'**
  String get orContinueWith;

  /// No description provided for @dashboard.
  ///
  /// In en, this message translates to:
  /// **'Dashboard'**
  String get dashboard;

  /// No description provided for @home.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get home;

  /// No description provided for @greeting.
  ///
  /// In en, this message translates to:
  /// **'Hello, {name}'**
  String greeting(String name);

  /// No description provided for @history.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get history;

  /// No description provided for @transfers.
  ///
  /// In en, this message translates to:
  /// **'Transfers'**
  String get transfers;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @profile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profile;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @english.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get english;

  /// No description provided for @spanish.
  ///
  /// In en, this message translates to:
  /// **'Spanish'**
  String get spanish;

  /// No description provided for @logout.
  ///
  /// In en, this message translates to:
  /// **'Log out'**
  String get logout;

  /// No description provided for @logoutConfirmDescription.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to log out?'**
  String get logoutConfirmDescription;

  /// No description provided for @loggingIn.
  ///
  /// In en, this message translates to:
  /// **'Signing in...'**
  String get loggingIn;

  /// No description provided for @loggingOut.
  ///
  /// In en, this message translates to:
  /// **'Signing out...'**
  String get loggingOut;

  /// No description provided for @creatingAccount.
  ///
  /// In en, this message translates to:
  /// **'Creating account...'**
  String get creatingAccount;

  /// No description provided for @accept.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get accept;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @emailRequired.
  ///
  /// In en, this message translates to:
  /// **'Email is required.'**
  String get emailRequired;

  /// No description provided for @emailInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address.'**
  String get emailInvalid;

  /// No description provided for @fullNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Full name is required.'**
  String get fullNameRequired;

  /// No description provided for @genderRequired.
  ///
  /// In en, this message translates to:
  /// **'Gender is required.'**
  String get genderRequired;

  /// No description provided for @usernameRequired.
  ///
  /// In en, this message translates to:
  /// **'Username is required.'**
  String get usernameRequired;

  /// No description provided for @passwordRequired.
  ///
  /// In en, this message translates to:
  /// **'Password is required.'**
  String get passwordRequired;

  /// No description provided for @passwordMinLength.
  ///
  /// In en, this message translates to:
  /// **'Password must be at least 6 characters.'**
  String get passwordMinLength;

  /// No description provided for @loginFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not sign in. Please check your credentials.'**
  String get loginFailed;

  /// No description provided for @registrationFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not create the account. Please check the data.'**
  String get registrationFailed;

  /// No description provided for @sessionExpired.
  ///
  /// In en, this message translates to:
  /// **'Your session expired. Please sign in again.'**
  String get sessionExpired;

  /// No description provided for @sessionEnded.
  ///
  /// In en, this message translates to:
  /// **'Session ended'**
  String get sessionEnded;

  /// No description provided for @fullName.
  ///
  /// In en, this message translates to:
  /// **'Full name'**
  String get fullName;

  /// No description provided for @userId.
  ///
  /// In en, this message translates to:
  /// **'User ID'**
  String get userId;

  /// No description provided for @gender.
  ///
  /// In en, this message translates to:
  /// **'Gender'**
  String get gender;

  /// No description provided for @genderFemale.
  ///
  /// In en, this message translates to:
  /// **'Female'**
  String get genderFemale;

  /// No description provided for @genderMale.
  ///
  /// In en, this message translates to:
  /// **'Male'**
  String get genderMale;

  /// No description provided for @genderOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get genderOther;

  /// No description provided for @myAccounts.
  ///
  /// In en, this message translates to:
  /// **'My products'**
  String get myAccounts;

  /// No description provided for @myCards.
  ///
  /// In en, this message translates to:
  /// **'My cards'**
  String get myCards;

  /// No description provided for @accountName.
  ///
  /// In en, this message translates to:
  /// **'Account name'**
  String get accountName;

  /// No description provided for @accountMonetary.
  ///
  /// In en, this message translates to:
  /// **'Monetary Account'**
  String get accountMonetary;

  /// No description provided for @accountSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving Account'**
  String get accountSaving;

  /// No description provided for @creditCard.
  ///
  /// In en, this message translates to:
  /// **'Credit Card'**
  String get creditCard;

  /// No description provided for @accountNumber.
  ///
  /// In en, this message translates to:
  /// **'Account number'**
  String get accountNumber;

  /// No description provided for @accountHolderName.
  ///
  /// In en, this message translates to:
  /// **'Account holder name'**
  String get accountHolderName;

  /// No description provided for @amountInQuetzales.
  ///
  /// In en, this message translates to:
  /// **'Amount in quetzales'**
  String get amountInQuetzales;

  /// No description provided for @noAccountsData.
  ///
  /// In en, this message translates to:
  /// **'No accounts available.'**
  String get noAccountsData;

  /// No description provided for @payments.
  ///
  /// In en, this message translates to:
  /// **'Payments'**
  String get payments;

  /// No description provided for @paymentServicePayment.
  ///
  /// In en, this message translates to:
  /// **'Service Payment'**
  String get paymentServicePayment;

  /// No description provided for @paymentMobileRecharge.
  ///
  /// In en, this message translates to:
  /// **'Mobile Recharge'**
  String get paymentMobileRecharge;

  /// No description provided for @accountHistory.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get accountHistory;

  /// No description provided for @allMovements.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get allMovements;

  /// No description provided for @credit.
  ///
  /// In en, this message translates to:
  /// **'Credit'**
  String get credit;

  /// No description provided for @debit.
  ///
  /// In en, this message translates to:
  /// **'Debit'**
  String get debit;

  /// No description provided for @filterFrom.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get filterFrom;

  /// No description provided for @filterTo.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get filterTo;

  /// No description provided for @noTransactions.
  ///
  /// In en, this message translates to:
  /// **'No transactions in this period.'**
  String get noTransactions;

  /// No description provided for @selectDate.
  ///
  /// In en, this message translates to:
  /// **'Select date'**
  String get selectDate;

  /// No description provided for @clearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get clearFilters;

  /// No description provided for @loadMore.
  ///
  /// In en, this message translates to:
  /// **'Load more'**
  String get loadMore;

  /// No description provided for @movementType.
  ///
  /// In en, this message translates to:
  /// **'Movement type'**
  String get movementType;

  /// No description provided for @transferThirdParty.
  ///
  /// In en, this message translates to:
  /// **'Third Party'**
  String get transferThirdParty;

  /// No description provided for @transferOwn.
  ///
  /// In en, this message translates to:
  /// **'Own Accounts'**
  String get transferOwn;

  /// No description provided for @transferACH.
  ///
  /// In en, this message translates to:
  /// **'Other Banks ACH'**
  String get transferACH;

  /// No description provided for @transferFromAccount.
  ///
  /// In en, this message translates to:
  /// **'From account'**
  String get transferFromAccount;

  /// No description provided for @transferToAccount.
  ///
  /// In en, this message translates to:
  /// **'To account'**
  String get transferToAccount;

  /// No description provided for @transferDestination.
  ///
  /// In en, this message translates to:
  /// **'Destination'**
  String get transferDestination;

  /// No description provided for @transferAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get transferAmount;

  /// No description provided for @transferNote.
  ///
  /// In en, this message translates to:
  /// **'Description (optional)'**
  String get transferNote;

  /// No description provided for @transferContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get transferContinue;

  /// No description provided for @transferConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Confirm transfer'**
  String get transferConfirmTitle;

  /// No description provided for @transferConfirmAction.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get transferConfirmAction;

  /// No description provided for @transferAccountNumber.
  ///
  /// In en, this message translates to:
  /// **'Account number'**
  String get transferAccountNumber;

  /// No description provided for @transferValidateAccount.
  ///
  /// In en, this message translates to:
  /// **'Validate'**
  String get transferValidateAccount;

  /// No description provided for @transferAccountValidated.
  ///
  /// In en, this message translates to:
  /// **'Account validated'**
  String get transferAccountValidated;

  /// No description provided for @transferValidateFirst.
  ///
  /// In en, this message translates to:
  /// **'Validate the account before continuing'**
  String get transferValidateFirst;

  /// No description provided for @transferHolderName.
  ///
  /// In en, this message translates to:
  /// **'Account holder name'**
  String get transferHolderName;

  /// No description provided for @transferBank.
  ///
  /// In en, this message translates to:
  /// **'Bank'**
  String get transferBank;

  /// No description provided for @transferAccountType.
  ///
  /// In en, this message translates to:
  /// **'Account type'**
  String get transferAccountType;

  /// No description provided for @transferTypeMonetary.
  ///
  /// In en, this message translates to:
  /// **'Checking'**
  String get transferTypeMonetary;

  /// No description provided for @transferTypeSaving.
  ///
  /// In en, this message translates to:
  /// **'Savings'**
  String get transferTypeSaving;

  /// No description provided for @transferFavorites.
  ///
  /// In en, this message translates to:
  /// **'Favorites'**
  String get transferFavorites;

  /// No description provided for @transferFavoritesEmpty.
  ///
  /// In en, this message translates to:
  /// **'You have no saved favorites yet'**
  String get transferFavoritesEmpty;

  /// No description provided for @transferFavoriteSave.
  ///
  /// In en, this message translates to:
  /// **'Save as favorite'**
  String get transferFavoriteSave;

  /// No description provided for @transferFavoriteAlias.
  ///
  /// In en, this message translates to:
  /// **'Favorite alias'**
  String get transferFavoriteAlias;

  /// No description provided for @transferFavoriteDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete favorite'**
  String get transferFavoriteDelete;

  /// No description provided for @transferFavoriteSaved.
  ///
  /// In en, this message translates to:
  /// **'Destination saved to your favorites'**
  String get transferFavoriteSaved;

  /// No description provided for @transferSuccessTitle.
  ///
  /// In en, this message translates to:
  /// **'Transfer completed'**
  String get transferSuccessTitle;

  /// No description provided for @transferReference.
  ///
  /// In en, this message translates to:
  /// **'Reference'**
  String get transferReference;

  /// No description provided for @transferBiometricReason.
  ///
  /// In en, this message translates to:
  /// **'Confirm the transfer'**
  String get transferBiometricReason;

  /// No description provided for @transferNeedTwoAccounts.
  ///
  /// In en, this message translates to:
  /// **'You need at least two active accounts to transfer between your accounts.'**
  String get transferNeedTwoAccounts;

  /// No description provided for @transferInvalidAmount.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid amount'**
  String get transferInvalidAmount;

  /// No description provided for @transferInsufficient.
  ///
  /// In en, this message translates to:
  /// **'The amount exceeds the available balance'**
  String get transferInsufficient;

  /// No description provided for @transferRequired.
  ///
  /// In en, this message translates to:
  /// **'Required field'**
  String get transferRequired;

  /// No description provided for @transferInvalidAccount.
  ///
  /// In en, this message translates to:
  /// **'Invalid account number'**
  String get transferInvalidAccount;

  /// No description provided for @transferInvalidBamAccount.
  ///
  /// In en, this message translates to:
  /// **'BAM accounts have 10 digits'**
  String get transferInvalidBamAccount;

  /// No description provided for @transferLoadError.
  ///
  /// In en, this message translates to:
  /// **'Could not load the information. Check that the server is available.'**
  String get transferLoadError;

  /// No description provided for @transferAvailable.
  ///
  /// In en, this message translates to:
  /// **'Available'**
  String get transferAvailable;

  /// No description provided for @paymentProviderService.
  ///
  /// In en, this message translates to:
  /// **'Service'**
  String get paymentProviderService;

  /// No description provided for @paymentProviderOperator.
  ///
  /// In en, this message translates to:
  /// **'Carrier'**
  String get paymentProviderOperator;

  /// No description provided for @paymentContractNumber.
  ///
  /// In en, this message translates to:
  /// **'Contract or meter number'**
  String get paymentContractNumber;

  /// No description provided for @paymentContractInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid number (3 to 30 letters, digits or hyphens)'**
  String get paymentContractInvalid;

  /// No description provided for @paymentPhoneNumber.
  ///
  /// In en, this message translates to:
  /// **'Phone number'**
  String get paymentPhoneNumber;

  /// No description provided for @paymentPhoneInvalid.
  ///
  /// In en, this message translates to:
  /// **'The phone number must have 8 digits'**
  String get paymentPhoneInvalid;

  /// No description provided for @paymentRechargeRange.
  ///
  /// In en, this message translates to:
  /// **'Top-ups must be between Q5 and Q500'**
  String get paymentRechargeRange;

  /// No description provided for @paymentQuickAmounts.
  ///
  /// In en, this message translates to:
  /// **'Quick amounts'**
  String get paymentQuickAmounts;

  /// No description provided for @paymentConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Confirm payment'**
  String get paymentConfirmTitle;

  /// No description provided for @paymentSuccessTitle.
  ///
  /// In en, this message translates to:
  /// **'Payment completed'**
  String get paymentSuccessTitle;

  /// No description provided for @rechargeSuccessTitle.
  ///
  /// In en, this message translates to:
  /// **'Top-up completed'**
  String get rechargeSuccessTitle;

  /// No description provided for @paymentBiometricReason.
  ///
  /// In en, this message translates to:
  /// **'Confirm the payment'**
  String get paymentBiometricReason;

  /// No description provided for @transferServicePayment.
  ///
  /// In en, this message translates to:
  /// **'Service Payment'**
  String get transferServicePayment;

  /// No description provided for @transferMobileRecharge.
  ///
  /// In en, this message translates to:
  /// **'Mobile Recharge'**
  String get transferMobileRecharge;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @noProfileData.
  ///
  /// In en, this message translates to:
  /// **'No profile data available.'**
  String get noProfileData;

  /// No description provided for @profileLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load your profile.'**
  String get profileLoadFailed;

  /// No description provided for @assistant.
  ///
  /// In en, this message translates to:
  /// **'Assistant'**
  String get assistant;

  /// No description provided for @assistantWelcome.
  ///
  /// In en, this message translates to:
  /// **'Hi! I can notify your bank of a trip, make deposits between your accounts and pay services. Every operation asks for your biometric confirmation.'**
  String get assistantWelcome;

  /// No description provided for @assistantHint.
  ///
  /// In en, this message translates to:
  /// **'Write to the assistant…'**
  String get assistantHint;

  /// No description provided for @assistantError.
  ///
  /// In en, this message translates to:
  /// **'The assistant could not respond. Please try again.'**
  String get assistantError;

  /// No description provided for @confirmWithBiometrics.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirmWithBiometrics;

  /// No description provided for @rejectAction.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get rejectAction;

  /// No description provided for @biometricReason.
  ///
  /// In en, this message translates to:
  /// **'Confirm this operation'**
  String get biometricReason;

  /// No description provided for @biometricFailed.
  ///
  /// In en, this message translates to:
  /// **'Confirmation was not completed. The operation was not executed.'**
  String get biometricFailed;

  /// No description provided for @actionExecuted.
  ///
  /// In en, this message translates to:
  /// **'Operation completed'**
  String get actionExecuted;

  /// No description provided for @actionRejected.
  ///
  /// In en, this message translates to:
  /// **'Operation cancelled'**
  String get actionRejected;

  /// No description provided for @actionExpired.
  ///
  /// In en, this message translates to:
  /// **'This operation expired. Ask the assistant again.'**
  String get actionExpired;

  /// No description provided for @actionFailed.
  ///
  /// In en, this message translates to:
  /// **'The operation could not be completed.'**
  String get actionFailed;

  /// No description provided for @actionTravelNotice.
  ///
  /// In en, this message translates to:
  /// **'Travel notice'**
  String get actionTravelNotice;

  /// No description provided for @actionDeposit.
  ///
  /// In en, this message translates to:
  /// **'Deposit / transfer'**
  String get actionDeposit;

  /// No description provided for @actionServicePayment.
  ///
  /// In en, this message translates to:
  /// **'Service payment'**
  String get actionServicePayment;

  /// No description provided for @actionCardBlock.
  ///
  /// In en, this message translates to:
  /// **'Block card'**
  String get actionCardBlock;

  /// No description provided for @statusActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get statusActive;

  /// No description provided for @statusBlocked.
  ///
  /// In en, this message translates to:
  /// **'Blocked'**
  String get statusBlocked;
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
      <String>['en', 'es'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
