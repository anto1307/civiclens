// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'CivicLens';

  @override
  String get navFeed => 'Feed';

  @override
  String get navReport => 'Report';

  @override
  String get navProfile => 'Profile';

  @override
  String get feedTitle => 'Community Feed';

  @override
  String get feedPlaceholderTitle => 'Civic Issues Feed';

  @override
  String get feedPlaceholderDescription =>
      'Browse and track reported civic issues in your area. Backend integration comes next.';

  @override
  String get reportTitle => 'Report Issue';

  @override
  String get reportPlaceholderTitle => 'Submit a Civic Report';

  @override
  String get reportPlaceholderDescription =>
      'Capture location, photos, and details of local civic issues here.';

  @override
  String get profileTitle => 'Profile';

  @override
  String get profilePlaceholderTitle => 'Citizen Profile';

  @override
  String get profilePlaceholderDescription =>
      'View your submitted reports, tracking updates, and account preferences.';

  @override
  String get openSettings => 'Open Settings';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsLanguageSection => 'Language';

  @override
  String get settingsThemeSection => 'Appearance';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageTamil => 'தமிழ் (Tamil)';

  @override
  String get themeSystem => 'System default';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get authLoginTitle => 'Sign In';

  @override
  String get authLoginSubtitle =>
      'Sign in to report civic issues, confirm reports, and track updates.';

  @override
  String get authRegisterTitle => 'Create Account';

  @override
  String get authRegisterSubtitle =>
      'Join CivicLens to help document and track local civic issues.';

  @override
  String get authForgotPasswordTitle => 'Reset Password';

  @override
  String get authForgotPasswordSubtitle =>
      'Enter your registered email and we will send you a password reset link.';

  @override
  String get authDisplayNameLabel => 'Display name';

  @override
  String get authEmailLabel => 'Email address';

  @override
  String get authPasswordLabel => 'Password';

  @override
  String get authConfirmPasswordLabel => 'Confirm password';

  @override
  String get authShowPassword => 'Show password';

  @override
  String get authHidePassword => 'Hide password';

  @override
  String get authSignInButton => 'Sign In';

  @override
  String get authRegisterButton => 'Create Account';

  @override
  String get authSendResetLinkButton => 'Send Reset Link';

  @override
  String get authForgotPasswordLink => 'Forgot password?';

  @override
  String get authNoAccountPrompt => 'New to CivicLens?';

  @override
  String get authHaveAccountPrompt => 'Already have an account?';

  @override
  String get authBackToLogin => 'Back to Sign In';

  @override
  String get authSignOutButton => 'Sign Out';

  @override
  String get authContinueAsGuest => 'Continue browsing Feed';

  @override
  String get authIndependentDisclaimer =>
      'CivicLens is an independent community platform and is not an official government app.';

  @override
  String get authEmailVerificationBanner =>
      'Check your email to verify your account before signing in.';

  @override
  String get authPasswordResetSentBanner =>
      'If an account exists for that email, a password reset link has been sent.';

  @override
  String get authSessionExpiredBanner =>
      'Your session has expired. Please sign in again.';

  @override
  String get authEmailUnverifiedLabel => 'Email verification pending';

  @override
  String get authValidationDisplayName =>
      'Enter a name between 2 and 80 characters.';

  @override
  String get authValidationEmail => 'Enter a valid email address.';

  @override
  String get authValidationPassword =>
      'Password must be at least 8 characters.';

  @override
  String get authValidationPasswordMismatch => 'Passwords do not match.';

  @override
  String get authErrorInvalidCredentials =>
      'Incorrect email or password. Please try again.';

  @override
  String get authErrorEmailNotConfirmed =>
      'Please verify your email address before signing in.';

  @override
  String get authErrorUserAlreadyExists =>
      'An account with this email already exists.';

  @override
  String get authErrorWeakPassword =>
      'Please choose a stronger password (at least 8 characters).';

  @override
  String get authErrorRateLimited =>
      'Too many attempts. Please wait a moment and try again.';

  @override
  String get authErrorNetwork =>
      'No internet connection. Check your network and try again.';

  @override
  String get authErrorNotConfigured =>
      'Backend configuration is missing. Provide Supabase settings via .env.json.';

  @override
  String get authErrorGeneric => 'Authentication failed. Please try again.';
}
