import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Thin wrapper around [SharedPreferences] for non-sensitive UI preferences.
///
/// Never store auth tokens, secrets, or PII here.
class PreferencesService {
  PreferencesService(this._prefs);

  static const String _localeKey = 'civiclens.locale_code';
  static const String _themeModeKey = 'civiclens.theme_mode';

  final SharedPreferences _prefs;

  String? getLocaleCode() => _prefs.getString(_localeKey);

  Future<void> setLocaleCode(String code) async {
    await _prefs.setString(_localeKey, code);
  }

  ThemeMode getThemeMode() {
    final raw = _prefs.getString(_themeModeKey);
    return switch (raw) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    final value = switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
    await _prefs.setString(_themeModeKey, value);
  }
}
