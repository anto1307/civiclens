import 'package:bloc_test/bloc_test.dart';
import 'package:civiclens/features/settings/presentation/cubit/theme_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('ThemeCubit', () {
    test('defaults to ThemeMode.system', () {
      final cubit = ThemeCubit();
      expect(cubit.state.themeMode, ThemeMode.system);
      cubit.close();
    });

    blocTest<ThemeCubit, ThemeState>(
      'emits updated ThemeMode when changed',
      build: ThemeCubit.new,
      act: (cubit) {
        cubit.setThemeMode(ThemeMode.dark);
        cubit.setThemeMode(ThemeMode.dark);
        cubit.setThemeMode(ThemeMode.light);
      },
      expect: () => const [
        ThemeState(themeMode: ThemeMode.dark),
        ThemeState(themeMode: ThemeMode.light),
      ],
    );
  });
}
