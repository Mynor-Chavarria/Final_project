// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Banca App';

  @override
  String get balance => 'Balance';

  @override
  String get transactions => 'Transactions';

  @override
  String get welcome => 'Welcome!';

  @override
  String get login => 'Login';

  @override
  String get createAccount => 'Create account';

  @override
  String get username => 'Username';

  @override
  String get emailAddress => 'Email Address';

  @override
  String get password => 'Password';

  @override
  String get forgotPassword => 'Forgot password?';

  @override
  String get forgotPasswordTitle => 'Reset password';

  @override
  String get forgotPasswordDescription =>
      'Enter your email and we will send you a link to create a new password.';

  @override
  String get forgotPasswordSend => 'Send link';

  @override
  String get forgotPasswordSent =>
      'If the email is registered, you will receive a link to reset your password. Check your spam folder too.';

  @override
  String get forgotPasswordFailed =>
      'The email could not be sent. Please try again later.';

  @override
  String get notUser => 'Don\'t have an account?';

  @override
  String get registerNow => 'Register now';

  @override
  String get alreadyHaveAccount => 'Already have an account?';

  @override
  String get orContinueWith => 'Or continue with';

  @override
  String get dashboard => 'Dashboard';

  @override
  String get home => 'Home';

  @override
  String greeting(String name) {
    return 'Hello, $name';
  }

  @override
  String get history => 'History';

  @override
  String get transfers => 'Transfers';

  @override
  String get settings => 'Settings';

  @override
  String get profile => 'Profile';

  @override
  String get language => 'Language';

  @override
  String get english => 'English';

  @override
  String get spanish => 'Spanish';

  @override
  String get logout => 'Log out';

  @override
  String get logoutConfirmDescription => 'Are you sure you want to log out?';

  @override
  String get loggingIn => 'Signing in...';

  @override
  String get loggingOut => 'Signing out...';

  @override
  String get creatingAccount => 'Creating account...';

  @override
  String get accept => 'Accept';

  @override
  String get cancel => 'Cancel';

  @override
  String get emailRequired => 'Email is required.';

  @override
  String get emailInvalid => 'Enter a valid email address.';

  @override
  String get fullNameRequired => 'Full name is required.';

  @override
  String get genderRequired => 'Gender is required.';

  @override
  String get usernameRequired => 'Username is required.';

  @override
  String get passwordRequired => 'Password is required.';

  @override
  String get passwordMinLength => 'Password must be at least 6 characters.';

  @override
  String get loginFailed => 'Could not sign in. Please check your credentials.';

  @override
  String get registrationFailed =>
      'Could not create the account. Please check the data.';

  @override
  String get sessionExpired => 'Your session expired. Please sign in again.';

  @override
  String get sessionEnded => 'Session ended';

  @override
  String get fullName => 'Full name';

  @override
  String get userId => 'User ID';

  @override
  String get gender => 'Gender';

  @override
  String get genderFemale => 'Female';

  @override
  String get genderMale => 'Male';

  @override
  String get genderOther => 'Other';

  @override
  String get myAccounts => 'My products';

  @override
  String get myCards => 'My cards';

  @override
  String get accountName => 'Account name';

  @override
  String get accountMonetary => 'Monetary Account';

  @override
  String get accountSaving => 'Saving Account';

  @override
  String get creditCard => 'Credit Card';

  @override
  String get accountNumber => 'Account number';

  @override
  String get accountHolderName => 'Account holder name';

  @override
  String get amountInQuetzales => 'Amount in quetzales';

  @override
  String get noAccountsData => 'No accounts available.';

  @override
  String get payments => 'Payments';

  @override
  String get paymentServicePayment => 'Service Payment';

  @override
  String get paymentMobileRecharge => 'Mobile Recharge';

  @override
  String get accountHistory => 'History';

  @override
  String get allMovements => 'All';

  @override
  String get credit => 'Credit';

  @override
  String get debit => 'Debit';

  @override
  String get filterFrom => 'From';

  @override
  String get filterTo => 'To';

  @override
  String get noTransactions => 'No transactions in this period.';

  @override
  String get selectDate => 'Select date';

  @override
  String get clearFilters => 'Clear filters';

  @override
  String get loadMore => 'Load more';

  @override
  String get movementType => 'Movement type';

  @override
  String get transferThirdParty => 'Third Party';

  @override
  String get transferOwn => 'Own Accounts';

  @override
  String get transferACH => 'Other Banks ACH';

  @override
  String get transferFromAccount => 'From account';

  @override
  String get transferToAccount => 'To account';

  @override
  String get transferDestination => 'Destination';

  @override
  String get transferAmount => 'Amount';

  @override
  String get transferNote => 'Description (optional)';

  @override
  String get transferContinue => 'Continue';

  @override
  String get transferConfirmTitle => 'Confirm transfer';

  @override
  String get transferConfirmAction => 'Confirm';

  @override
  String get transferAccountNumber => 'Account number';

  @override
  String get transferValidateAccount => 'Validate';

  @override
  String get transferAccountValidated => 'Account validated';

  @override
  String get transferValidateFirst => 'Validate the account before continuing';

  @override
  String get transferHolderName => 'Account holder name';

  @override
  String get transferBank => 'Bank';

  @override
  String get transferAccountType => 'Account type';

  @override
  String get transferTypeMonetary => 'Checking';

  @override
  String get transferTypeSaving => 'Savings';

  @override
  String get transferFavorites => 'Favorites';

  @override
  String get transferFavoritesEmpty => 'You have no saved favorites yet';

  @override
  String get transferFavoriteSave => 'Save as favorite';

  @override
  String get transferFavoriteAlias => 'Favorite alias';

  @override
  String get transferFavoriteDelete => 'Delete favorite';

  @override
  String get transferFavoriteSaved => 'Destination saved to your favorites';

  @override
  String get transferSuccessTitle => 'Transfer completed';

  @override
  String get transferReference => 'Reference';

  @override
  String get transferBiometricReason => 'Confirm the transfer';

  @override
  String get transferNeedTwoAccounts =>
      'You need at least two active accounts to transfer between your accounts.';

  @override
  String get transferInvalidAmount => 'Enter a valid amount';

  @override
  String get transferInsufficient => 'The amount exceeds the available balance';

  @override
  String get transferRequired => 'Required field';

  @override
  String get transferInvalidAccount => 'Invalid account number';

  @override
  String get transferInvalidBamAccount => 'BAM accounts have 10 digits';

  @override
  String get transferLoadError =>
      'Could not load the information. Check that the server is available.';

  @override
  String get transferAvailable => 'Available';

  @override
  String get paymentProviderService => 'Service';

  @override
  String get paymentProviderOperator => 'Carrier';

  @override
  String get paymentContractNumber => 'Contract or meter number';

  @override
  String get paymentContractInvalid =>
      'Enter a valid number (3 to 30 letters, digits or hyphens)';

  @override
  String get paymentPhoneNumber => 'Phone number';

  @override
  String get paymentPhoneInvalid => 'The phone number must have 8 digits';

  @override
  String get paymentRechargeRange => 'Top-ups must be between Q5 and Q500';

  @override
  String get paymentQuickAmounts => 'Quick amounts';

  @override
  String get paymentConfirmTitle => 'Confirm payment';

  @override
  String get paymentSuccessTitle => 'Payment completed';

  @override
  String get rechargeSuccessTitle => 'Top-up completed';

  @override
  String get paymentBiometricReason => 'Confirm the payment';

  @override
  String get transferServicePayment => 'Service Payment';

  @override
  String get transferMobileRecharge => 'Mobile Recharge';

  @override
  String get retry => 'Retry';

  @override
  String get noProfileData => 'No profile data available.';

  @override
  String get profileLoadFailed => 'Could not load your profile.';

  @override
  String get assistant => 'Assistant';

  @override
  String get assistantWelcome =>
      'Hi! I can notify your bank of a trip, make deposits between your accounts and pay services. Every operation asks for your biometric confirmation.';

  @override
  String get assistantHint => 'Write to the assistant…';

  @override
  String get assistantError =>
      'The assistant could not respond. Please try again.';

  @override
  String get confirmWithBiometrics => 'Confirm';

  @override
  String get rejectAction => 'Cancel';

  @override
  String get biometricReason => 'Confirm this operation';

  @override
  String get biometricFailed =>
      'Confirmation was not completed. The operation was not executed.';

  @override
  String get actionExecuted => 'Operation completed';

  @override
  String get actionRejected => 'Operation cancelled';

  @override
  String get actionExpired =>
      'This operation expired. Ask the assistant again.';

  @override
  String get actionFailed => 'The operation could not be completed.';

  @override
  String get actionTravelNotice => 'Travel notice';

  @override
  String get actionDeposit => 'Deposit / transfer';

  @override
  String get actionServicePayment => 'Service payment';

  @override
  String get actionCardBlock => 'Block card';

  @override
  String get statusActive => 'Active';

  @override
  String get statusBlocked => 'Blocked';
}
