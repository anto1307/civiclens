import 'dart:async';
import 'dart:ui' show Locale;

import 'package:civiclens/core/constants/app_constants.dart';
import 'package:civiclens/core/network/network_info.dart';
import 'package:civiclens/core/network/network_info_impl.dart';
import 'package:civiclens/core/services/preferences_service.dart';
import 'package:civiclens/core/services/supabase_service.dart';
import 'package:civiclens/core/utils/app_logger.dart';
import 'package:civiclens/features/auth/data/datasources/supabase_auth_datasource.dart';
import 'package:civiclens/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:civiclens/features/auth/domain/repositories/auth_repository.dart';
import 'package:civiclens/features/auth/domain/usecases/restore_session.dart';
import 'package:civiclens/features/auth/domain/usecases/send_password_reset_email.dart';
import 'package:civiclens/features/auth/domain/usecases/sign_in_with_email.dart';
import 'package:civiclens/features/auth/domain/usecases/sign_out.dart';
import 'package:civiclens/features/auth/domain/usecases/sign_up_with_email.dart';
import 'package:civiclens/features/auth/presentation/bloc/auth_bloc.dart';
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
  AuthRepository? authRepository,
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

  if (!sl.isRegistered<AuthRemoteDataSource>()) {
    sl.registerLazySingleton<AuthRemoteDataSource>(
      () => SupabaseAuthDataSource(sl<SupabaseService>()),
    );
  }

  if (!sl.isRegistered<AuthRepository>()) {
    sl.registerLazySingleton<AuthRepository>(
      () =>
          authRepository ??
          AuthRepositoryImpl(
            remoteDataSource: sl<AuthRemoteDataSource>(),
            networkInfo: sl<NetworkInfo>(),
          ),
    );
  }

  if (!sl.isRegistered<RestoreSession>()) {
    sl.registerLazySingleton<RestoreSession>(
      () => RestoreSession(sl<AuthRepository>()),
    );
  }

  if (!sl.isRegistered<SignInWithEmail>()) {
    sl.registerLazySingleton<SignInWithEmail>(
      () => SignInWithEmail(sl<AuthRepository>()),
    );
  }

  if (!sl.isRegistered<SignUpWithEmail>()) {
    sl.registerLazySingleton<SignUpWithEmail>(
      () => SignUpWithEmail(sl<AuthRepository>()),
    );
  }

  if (!sl.isRegistered<SendPasswordResetEmail>()) {
    sl.registerLazySingleton<SendPasswordResetEmail>(
      () => SendPasswordResetEmail(sl<AuthRepository>()),
    );
  }

  if (!sl.isRegistered<SignOut>()) {
    sl.registerLazySingleton<SignOut>(() => SignOut(sl<AuthRepository>()));
  }

  if (!sl.isRegistered<AuthBloc>()) {
    sl.registerLazySingleton<AuthBloc>(
      () => AuthBloc(
        authRepository: sl<AuthRepository>(),
        restoreSession: sl<RestoreSession>(),
        signInWithEmail: sl<SignInWithEmail>(),
        signUpWithEmail: sl<SignUpWithEmail>(),
        sendPasswordResetEmail: sl<SendPasswordResetEmail>(),
        signOut: sl<SignOut>(),
      ),
      dispose: (bloc) => bloc.close(),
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
