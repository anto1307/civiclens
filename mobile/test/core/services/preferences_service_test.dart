import 'package:civiclens/core/services/preferences_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('PreferencesService', () {
    test('returns defaults when unset and persists updates', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final service = PreferencesService(prefs);

      expect(service.getLocaleCode(), isNull);
      expect(service.getThemeMode(), ThemeMode.system);

      await service.setLocaleCode('ta');
      await service.setThemeMode(ThemeMode.dark);

      expect(service.getLocaleCode(), 'ta');
      expect(service.getThemeMode(), ThemeMode.dark);

      await service.setThemeMode(ThemeMode.light);
      expect(service.getThemeMode(), ThemeMode.light);
    });
  });
}
