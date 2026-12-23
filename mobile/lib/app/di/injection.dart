import 'dart:async';
import 'dart:ui' show Locale;

import 'package:civiclens/core/constants/app_constants.dart';
import 'package:civiclens/core/network/network_info.dart';
import 'package:civiclens/core/network/network_info_impl.dart';
import 'package:civiclens/core/services/preferences_service.dart';
import 'package:civiclens/core/services/supabase_service.dart';
import 'package:civiclens/core/utils/app_logger.dart';
import 'package:civiclens/features/settings/presentation/cubit/locale_cubit.dart';
import 'package:civiclens/features/settings/presentation/cubit/theme_cubit.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Global service locator for CivicLens dependencies.
final GetIt sl = GetIt.instance;

/// Initializes application-wide dependencies before running the widget tree.
Future<void> configureDependencies({
  SharedPreferences? sharedPreferences,
  SupabaseService? supabaseService,
  NetworkInfo? networkInfo,
}) async {
  if (!sl.isRegistered<PreferencesService>()) {
    final prefs = sharedPreferences ?? await SharedPreferences.getInstance();
    sl.registerSingleton<PreferencesService>(PreferencesService(prefs));
  }

  if (!sl.isRegistered<NetworkInfo>()) {
    sl.registerLazySingleton<NetworkInfo>(
      () => networkInfo ?? NetworkInfoImpl(Connectivity()),
    );
  }

  if (!sl.isRegistered<SupabaseService>()) {
    sl.registerLazySingleton<SupabaseService>(
      () => supabaseService ?? SupabaseService(),
    );
  }

  final prefsService = sl<PreferencesService>();

  if (!sl.isRegistered<LocaleCubit>()) {
    final savedCode =
        prefsService.getLocaleCode() ?? AppConstants.defaultLocaleCode;
    sl.registerLazySingleton<LocaleCubit>(
      () => LocaleCubit(
        initialLocale: Locale(savedCode),
        onLocaleChanged: (code) => unawaited(
          prefsService
              .setLocaleCode(code)
              .catchError(
                (Object e, StackTrace st) => AppLogger.error(
                  'Failed to persist locale preference',
                  error: e,
                  stackTrace: st,
                ),
              ),
        ),
      ),
      dispose: (cubit) => cubit.close(),
    );
  }

  if (!sl.isRegistered<ThemeCubit>()) {
    sl.registerLazySingleton<ThemeCubit>(
      () => ThemeCubit(
        initialThemeMode: prefsService.getThemeMode(),
        onThemeModeChanged: (mode) => unawaited(
          prefsService
              .setThemeMode(mode)
              .catchError(
                (Object e, StackTrace st) => AppLogger.error(
                  'Failed to persist theme preference',
                  error: e,
                  stackTrace: st,
                ),
              ),
        ),
      ),
      dispose: (cubit) => cubit.close(),
    );
  }
}
