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
    this._onLocaleChanged,
  }) : super(
         LocaleState(
           locale: Locale(_resolveSupportedCode(initialLocale.languageCode)),
         ),
       );

  final void Function(String languageCode)? _onLocaleChanged;

  static String _resolveSupportedCode(String code) {
    final isSupported = AppLocalizations.supportedLocales.any(
      (supported) => supported.languageCode == code,
    );
    return isSupported ? code : AppConstants.defaultLocaleCode;
  }

  void setLocale(Locale locale) {
    final normalizedCode = locale.languageCode;
    final isSupported = AppLocalizations.supportedLocales.any(
      (supported) => supported.languageCode == normalizedCode,
    );
    if (!isSupported || state.locale.languageCode == normalizedCode) {
      return;
    }
    emit(LocaleState(locale: Locale(normalizedCode)));
    _onLocaleChanged?.call(normalizedCode);
  }

  void toggleLocale() {
    final nextCode = state.locale.languageCode == AppConstants.defaultLocaleCode
        ? AppConstants.tamilLocaleCode
        : AppConstants.defaultLocaleCode;
    emit(LocaleState(locale: Locale(nextCode)));
    _onLocaleChanged?.call(nextCode);
  }
}
