import 'dart:ui' show Locale;

import 'package:civiclens/core/constants/app_constants.dart';
import 'package:civiclens/l10n/generated/app_localizations.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class LocaleState extends Equatable {
  const LocaleState({required this.locale});

  final Locale locale;

  @override
  List<Object> get props => [locale];
}

/// Manages the active application language (English default, Tamil supported).
class LocaleCubit extends Cubit<LocaleState> {
  LocaleCubit({
    Locale initialLocale = const Locale(AppConstants.defaultLocaleCode),
  }) : super(LocaleState(locale: Locale(initialLocale.languageCode)));

  void setLocale(Locale locale) {
    final normalizedCode = locale.languageCode;
    final isSupported = AppLocalizations.supportedLocales.any(
      (supported) => supported.languageCode == normalizedCode,
    );
    if (!isSupported || state.locale.languageCode == normalizedCode) {
      return;
    }
    emit(LocaleState(locale: Locale(normalizedCode)));
  }

  void toggleLocale() {
    final nextCode = state.locale.languageCode == AppConstants.defaultLocaleCode
        ? AppConstants.tamilLocaleCode
        : AppConstants.defaultLocaleCode;
    emit(LocaleState(locale: Locale(nextCode)));
  }
}
