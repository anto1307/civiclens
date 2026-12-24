import 'package:civiclens/app/di/injection.dart';
import 'package:civiclens/core/network/network_info.dart';
import 'package:civiclens/core/services/preferences_service.dart';
import 'package:civiclens/core/services/supabase_service.dart';
import 'package:civiclens/features/auth/data/datasources/supabase_auth_datasource.dart';
import 'package:civiclens/features/auth/domain/repositories/auth_repository.dart';
import 'package:civiclens/features/auth/domain/usecases/restore_session.dart';
import 'package:civiclens/features/auth/domain/usecases/send_password_reset_email.dart';
import 'package:civiclens/features/auth/domain/usecases/sign_in_with_email.dart';
import 'package:civiclens/features/auth/domain/usecases/sign_out.dart';
import 'package:civiclens/features/auth/domain/usecases/sign_up_with_email.dart';
import 'package:civiclens/features/auth/presentation/bloc/auth_bloc.dart';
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
    test('registers core services, auth stack, and cubit singletons', () async {
      await configureDependencies();

      expect(sl.isRegistered<PreferencesService>(), isTrue);
      expect(sl.isRegistered<NetworkInfo>(), isTrue);
      expect(sl.isRegistered<SupabaseService>(), isTrue);
      expect(sl.isRegistered<AuthRemoteDataSource>(), isTrue);
      expect(sl.isRegistered<AuthRepository>(), isTrue);
      expect(sl.isRegistered<RestoreSession>(), isTrue);
      expect(sl.isRegistered<SignInWithEmail>(), isTrue);
      expect(sl.isRegistered<SignUpWithEmail>(), isTrue);
      expect(sl.isRegistered<SendPasswordResetEmail>(), isTrue);
      expect(sl.isRegistered<SignOut>(), isTrue);
      expect(sl.isRegistered<AuthBloc>(), isTrue);
      expect(sl.isRegistered<LocaleCubit>(), isTrue);
      expect(sl.isRegistered<ThemeCubit>(), isTrue);
      expect(sl<AuthBloc>().isClosed, isFalse);
      expect(sl<LocaleCubit>().isClosed, isFalse);
      expect(sl<ThemeCubit>().isClosed, isFalse);
    });

    test('is idempotent when called multiple times', () async {
      await configureDependencies();
      final firstAuthBloc = sl<AuthBloc>();
      final firstAuthRepo = sl<AuthRepository>();
      final firstLocaleCubit = sl<LocaleCubit>();
      final firstThemeCubit = sl<ThemeCubit>();
      final firstSupabase = sl<SupabaseService>();

      await configureDependencies();

      expect(identical(sl<AuthBloc>(), firstAuthBloc), isTrue);
      expect(identical(sl<AuthRepository>(), firstAuthRepo), isTrue);
      expect(identical(sl<LocaleCubit>(), firstLocaleCubit), isTrue);
      expect(identical(sl<ThemeCubit>(), firstThemeCubit), isTrue);
      expect(identical(sl<SupabaseService>(), firstSupabase), isTrue);
    });

    test('disposes registered blocs and cubits when locator resets', () async {
      await configureDependencies();
      final authBloc = sl<AuthBloc>();
      final localeCubit = sl<LocaleCubit>();
      final themeCubit = sl<ThemeCubit>();

      await sl.reset();

      expect(authBloc.isClosed, isTrue);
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
