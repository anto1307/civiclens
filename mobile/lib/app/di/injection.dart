import 'package:civiclens/features/settings/presentation/cubit/locale_cubit.dart';
import 'package:civiclens/features/settings/presentation/cubit/theme_cubit.dart';
import 'package:get_it/get_it.dart';

/// Global service locator for CivicLens dependencies.
final GetIt sl = GetIt.instance;

/// Initializes application-wide dependencies before running the widget tree.
///
/// Feature repositories, data sources, use cases, and BLoCs will be registered
/// here in upcoming phases (including Supabase client wiring).
Future<void> configureDependencies() async {
  if (!sl.isRegistered<LocaleCubit>()) {
    sl.registerLazySingleton<LocaleCubit>(
      LocaleCubit.new,
      dispose: (cubit) => cubit.close(),
    );
  }

  if (!sl.isRegistered<ThemeCubit>()) {
    sl.registerLazySingleton<ThemeCubit>(
      ThemeCubit.new,
      dispose: (cubit) => cubit.close(),
    );
  }
}
