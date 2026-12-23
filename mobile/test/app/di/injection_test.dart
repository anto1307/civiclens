import 'package:civiclens/app/di/injection.dart';
import 'package:civiclens/features/settings/presentation/cubit/locale_cubit.dart';
import 'package:civiclens/features/settings/presentation/cubit/theme_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUp(() async {
    await sl.reset();
  });

  tearDown(() async {
    await sl.reset();
  });

  group('configureDependencies', () {
    test('registers LocaleCubit and ThemeCubit singletons', () async {
      await configureDependencies();

      expect(sl.isRegistered<LocaleCubit>(), isTrue);
      expect(sl.isRegistered<ThemeCubit>(), isTrue);
      expect(sl<LocaleCubit>().isClosed, isFalse);
      expect(sl<ThemeCubit>().isClosed, isFalse);
    });

    test('is idempotent when called multiple times', () async {
      await configureDependencies();
      final firstLocaleCubit = sl<LocaleCubit>();
      final firstThemeCubit = sl<ThemeCubit>();

      await configureDependencies();

      expect(identical(sl<LocaleCubit>(), firstLocaleCubit), isTrue);
      expect(identical(sl<ThemeCubit>(), firstThemeCubit), isTrue);
    });

    test('disposes registered cubits when service locator resets', () async {
      await configureDependencies();
      final localeCubit = sl<LocaleCubit>();
      final themeCubit = sl<ThemeCubit>();

      await sl.reset();

      expect(localeCubit.isClosed, isTrue);
      expect(themeCubit.isClosed, isTrue);
    });
  });
}
