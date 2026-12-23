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
}
