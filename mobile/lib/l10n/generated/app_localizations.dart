import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ta.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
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
    Locale('ta'),
  ];

  /// Application display title
  ///
  /// In en, this message translates to:
  /// **'CivicLens'**
  String get appTitle;

  /// Bottom navigation label for the civic issues feed
  ///
  /// In en, this message translates to:
  /// **'Feed'**
  String get navFeed;

  /// Bottom navigation label for reporting a civic issue
  ///
  /// In en, this message translates to:
  /// **'Report'**
  String get navReport;

  /// Bottom navigation label for the user profile
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get navProfile;

  /// App bar title for the Feed screen
  ///
  /// In en, this message translates to:
  /// **'Community Feed'**
  String get feedTitle;

  /// Placeholder heading on the Feed screen
  ///
  /// In en, this message translates to:
  /// **'Civic Issues Feed'**
  String get feedPlaceholderTitle;

  /// Placeholder description on the Feed screen
  ///
  /// In en, this message translates to:
  /// **'Browse and track reported civic issues in your area. Backend integration comes next.'**
  String get feedPlaceholderDescription;

  /// App bar title for the Report screen
  ///
  /// In en, this message translates to:
  /// **'Report Issue'**
  String get reportTitle;

  /// Placeholder heading on the Report screen
  ///
  /// In en, this message translates to:
  /// **'Submit a Civic Report'**
  String get reportPlaceholderTitle;

  /// Placeholder description on the Report screen
  ///
  /// In en, this message translates to:
  /// **'Capture location, photos, and details of local civic issues here.'**
  String get reportPlaceholderDescription;

  /// App bar title for the Profile screen
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profileTitle;

  /// Placeholder heading on the Profile screen
  ///
  /// In en, this message translates to:
  /// **'Citizen Profile'**
  String get profilePlaceholderTitle;

  /// Placeholder description on the Profile screen
  ///
  /// In en, this message translates to:
  /// **'View your submitted reports, tracking updates, and account preferences.'**
  String get profilePlaceholderDescription;

  /// Button label to navigate to Settings from Profile
  ///
  /// In en, this message translates to:
  /// **'Open Settings'**
  String get openSettings;

  /// App bar title for the Settings screen
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// Section heading for language selection in Settings
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguageSection;

  /// Section heading for theme mode selection in Settings
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get settingsThemeSection;

  /// English language option label
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// Tamil language option label
  ///
  /// In en, this message translates to:
  /// **'தமிழ் (Tamil)'**
  String get languageTamil;

  /// System theme mode option label
  ///
  /// In en, this message translates to:
  /// **'System default'**
  String get themeSystem;

  /// Light theme mode option label
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// Dark theme mode option label
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// Title for the login screen
  ///
  /// In en, this message translates to:
  /// **'Sign In'**
  String get authLoginTitle;

  /// Subtitle explaining why users sign in on CivicLens
  ///
  /// In en, this message translates to:
  /// **'Sign in to report civic issues, confirm reports, and track updates.'**
  String get authLoginSubtitle;

  /// Title for the registration screen
  ///
  /// In en, this message translates to:
  /// **'Create Account'**
  String get authRegisterTitle;

  /// Subtitle on the registration screen
  ///
  /// In en, this message translates to:
  /// **'Join CivicLens to help document and track local civic issues.'**
  String get authRegisterSubtitle;

  /// Title for the forgot password screen
  ///
  /// In en, this message translates to:
  /// **'Reset Password'**
  String get authForgotPasswordTitle;

  /// Subtitle on the forgot password screen
  ///
  /// In en, this message translates to:
  /// **'Enter your registered email and we will send you a password reset link.'**
  String get authForgotPasswordSubtitle;

  /// Input label for display name
  ///
  /// In en, this message translates to:
  /// **'Display name'**
  String get authDisplayNameLabel;

  /// Input label for email address
  ///
  /// In en, this message translates to:
  /// **'Email address'**
  String get authEmailLabel;

  /// Input label for password
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get authPasswordLabel;

  /// Input label for confirming password
  ///
  /// In en, this message translates to:
  /// **'Confirm password'**
  String get authConfirmPasswordLabel;

  /// Accessibility tooltip to reveal password text
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get authShowPassword;

  /// Accessibility tooltip to mask password text
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get authHidePassword;

  /// Primary button label to submit login
  ///
  /// In en, this message translates to:
  /// **'Sign In'**
  String get authSignInButton;

  /// Primary button label to submit registration
  ///
  /// In en, this message translates to:
  /// **'Create Account'**
  String get authRegisterButton;

  /// Primary button label to request a password reset email
  ///
  /// In en, this message translates to:
  /// **'Send Reset Link'**
  String get authSendResetLinkButton;

  /// Link label navigating from login to forgot password
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get authForgotPasswordLink;

  /// Prompt text before the Create Account link on login
  ///
  /// In en, this message translates to:
  /// **'New to CivicLens?'**
  String get authNoAccountPrompt;

  /// Prompt text before the Sign In link on registration
  ///
  /// In en, this message translates to:
  /// **'Already have an account?'**
  String get authHaveAccountPrompt;

  /// Navigation link returning to the login screen
  ///
  /// In en, this message translates to:
  /// **'Back to Sign In'**
  String get authBackToLogin;

  /// Button label to sign out of the current account
  ///
  /// In en, this message translates to:
  /// **'Sign Out'**
  String get authSignOutButton;

  /// Action allowing users to return to public browsing
  ///
  /// In en, this message translates to:
  /// **'Continue browsing Feed'**
  String get authContinueAsGuest;

  /// Short disclaimer shown on auth screens
  ///
  /// In en, this message translates to:
  /// **'CivicLens is an independent community platform and is not an official government app.'**
  String get authIndependentDisclaimer;

  /// Message shown after registration when email confirmation is required
  ///
  /// In en, this message translates to:
  /// **'Check your email to verify your account before signing in.'**
  String get authEmailVerificationBanner;

  /// Neutral confirmation message after requesting password reset
  ///
  /// In en, this message translates to:
  /// **'If an account exists for that email, a password reset link has been sent.'**
  String get authPasswordResetSentBanner;

  /// Banner shown when stored auth session expired and could not be refreshed
  ///
  /// In en, this message translates to:
  /// **'Your session has expired. Please sign in again.'**
  String get authSessionExpiredBanner;

  /// Badge text when signed-in user email is not yet confirmed
  ///
  /// In en, this message translates to:
  /// **'Email verification pending'**
  String get authEmailUnverifiedLabel;

  /// Validation error for display name field
  ///
  /// In en, this message translates to:
  /// **'Enter a name between 2 and 80 characters.'**
  String get authValidationDisplayName;

  /// Validation error for email field
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address.'**
  String get authValidationEmail;

  /// Validation error for password field
  ///
  /// In en, this message translates to:
  /// **'Password must be at least 8 characters.'**
  String get authValidationPassword;

  /// Validation error when confirm password does not match
  ///
  /// In en, this message translates to:
  /// **'Passwords do not match.'**
  String get authValidationPasswordMismatch;

  /// Safe error message for invalid login credentials
  ///
  /// In en, this message translates to:
  /// **'Incorrect email or password. Please try again.'**
  String get authErrorInvalidCredentials;

  /// Error when signing in with an unconfirmed email
  ///
  /// In en, this message translates to:
  /// **'Please verify your email address before signing in.'**
  String get authErrorEmailNotConfirmed;

  /// Error when registering with an already-used email
  ///
  /// In en, this message translates to:
  /// **'An account with this email already exists.'**
  String get authErrorUserAlreadyExists;

  /// Error when backend rejects weak password
  ///
  /// In en, this message translates to:
  /// **'Please choose a stronger password (at least 8 characters).'**
  String get authErrorWeakPassword;

  /// Error when rate limit is hit
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Please wait a moment and try again.'**
  String get authErrorRateLimited;

  /// Error when device is offline
  ///
  /// In en, this message translates to:
  /// **'No internet connection. Check your network and try again.'**
  String get authErrorNetwork;

  /// Error shown when Supabase URL/key are not configured at runtime
  ///
  /// In en, this message translates to:
  /// **'Backend configuration is missing. Provide Supabase settings via .env.json.'**
  String get authErrorNotConfigured;

  /// Generic safe authentication error message
  ///
  /// In en, this message translates to:
  /// **'Authentication failed. Please try again.'**
  String get authErrorGeneric;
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
      <String>['en', 'ta'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'ta':
      return AppLocalizationsTa();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
