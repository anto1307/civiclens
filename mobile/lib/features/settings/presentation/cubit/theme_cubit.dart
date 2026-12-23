import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

class ThemeState extends Equatable {
  const ThemeState({required this.themeMode});

  final ThemeMode themeMode;

  @override
  List<Object> get props => [themeMode];
}

/// Manages light, dark, and system theme modes across the application.
class ThemeCubit extends Cubit<ThemeState> {
  ThemeCubit({
    ThemeMode initialThemeMode = ThemeMode.system,
    this._onThemeModeChanged,
  }) : super(ThemeState(themeMode: initialThemeMode));

  final void Function(ThemeMode mode)? _onThemeModeChanged;

  void setThemeMode(ThemeMode themeMode) {
    if (state.themeMode == themeMode) {
      return;
    }
    emit(ThemeState(themeMode: themeMode));
    _onThemeModeChanged?.call(themeMode);
  }
}
