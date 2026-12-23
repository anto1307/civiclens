import 'dart:ui' show Locale;

import 'package:bloc_test/bloc_test.dart';
import 'package:civiclens/features/settings/presentation/cubit/locale_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('LocaleCubit', () {
    test('defaults to English locale', () {
      final cubit = LocaleCubit();
      expect(cubit.state.locale, const Locale('en'));
      cubit.close();
    });

    test('normalizes country code on initialLocale', () {
      final cubit = LocaleCubit(initialLocale: const Locale('ta', 'IN'));
      expect(cubit.state.locale, const Locale('ta'));
      cubit.close();
    });

    test('falls back to English when initialLocale is unsupported', () {
      final cubit = LocaleCubit(initialLocale: const Locale('fr'));
      expect(cubit.state.locale, const Locale('en'));
      cubit.close();
    });

    blocTest<LocaleCubit, LocaleState>(
      'emits Tamil locale when setLocale is called with ta',
      build: LocaleCubit.new,
      act: (cubit) => cubit.setLocale(const Locale('ta')),
      expect: () => const [LocaleState(locale: Locale('ta'))],
    );

    blocTest<LocaleCubit, LocaleState>(
      'normalizes country code in setLocale',
      build: LocaleCubit.new,
      act: (cubit) => cubit.setLocale(const Locale('ta', 'IN')),
      expect: () => const [LocaleState(locale: Locale('ta'))],
    );

    blocTest<LocaleCubit, LocaleState>(
      'does not re-emit when setting the already active locale',
      build: LocaleCubit.new,
      act: (cubit) => cubit.setLocale(const Locale('en', 'US')),
      expect: () => const <LocaleState>[],
    );

    blocTest<LocaleCubit, LocaleState>(
      'ignores unsupported locales',
      build: LocaleCubit.new,
      act: (cubit) => cubit.setLocale(const Locale('fr')),
      expect: () => const <LocaleState>[],
    );

    blocTest<LocaleCubit, LocaleState>(
      'toggles between English and Tamil',
      build: LocaleCubit.new,
      act: (cubit) {
        cubit.toggleLocale();
        cubit.toggleLocale();
      },
      expect: () => const [
        LocaleState(locale: Locale('ta')),
        LocaleState(locale: Locale('en')),
      ],
    );
  });
}
