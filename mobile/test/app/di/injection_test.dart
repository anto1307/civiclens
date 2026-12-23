import 'package:civiclens/app/di/injection.dart';
import 'package:civiclens/core/network/network_info.dart';
import 'package:civiclens/core/services/preferences_service.dart';
import 'package:civiclens/core/services/supabase_service.dart';
import 'package:civiclens/features/settings/presentation/cubit/locale_cubit.dart';
import 'package:civiclens/features/settings/presentation/cubit/theme_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await sl.reset();
  });

  tearDown(() async {
    await sl.reset();
  });

  group('configureDependencies', () {
    test('registers core services and cubit singletons', () async {
      await configureDependencies();

      expect(sl.isRegistered<PreferencesService>(), isTrue);
      expect(sl.isRegistered<NetworkInfo>(), isTrue);
      expect(sl.isRegistered<SupabaseService>(), isTrue);
      expect(sl.isRegistered<LocaleCubit>(), isTrue);
      expect(sl.isRegistered<ThemeCubit>(), isTrue);
      expect(sl<LocaleCubit>().isClosed, isFalse);
      expect(sl<ThemeCubit>().isClosed, isFalse);
    });

    test('is idempotent when called multiple times', () async {
      await configureDependencies();
      final firstLocaleCubit = sl<LocaleCubit>();
      final firstThemeCubit = sl<ThemeCubit>();
      final firstSupabase = sl<SupabaseService>();

      await configureDependencies();

      expect(identical(sl<LocaleCubit>(), firstLocaleCubit), isTrue);
      expect(identical(sl<ThemeCubit>(), firstThemeCubit), isTrue);
      expect(identical(sl<SupabaseService>(), firstSupabase), isTrue);
    });

    test('disposes registered cubits when service locator resets', () async {
      await configureDependencies();
      final localeCubit = sl<LocaleCubit>();
      final themeCubit = sl<ThemeCubit>();

      await sl.reset();

      expect(localeCubit.isClosed, isTrue);
      expect(themeCubit.isClosed, isTrue);
    });

    test('persists and restores locale and theme across resets', () async {
      await configureDependencies();
      sl<LocaleCubit>().setLocale(const Locale('ta'));
      sl<ThemeCubit>().setThemeMode(ThemeMode.dark);
      await pumpEventQueue();

      await sl.reset();
      await configureDependencies();

      expect(sl<LocaleCubit>().state.locale, const Locale('ta'));
      expect(sl<ThemeCubit>().state.themeMode, ThemeMode.dark);
    });
  });
}
