import 'dart:math' as math;

import 'package:civiclens/core/theme/app_colors.dart';
import 'package:civiclens/core/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

double _relativeLuminance(Color color) {
  double linearize(double channel) {
    return channel <= 0.03928
        ? channel / 12.92
        : math.pow((channel + 0.055) / 1.055, 2.4).toDouble();
  }

  return 0.2126 * linearize(color.r) +
      0.7152 * linearize(color.g) +
      0.0722 * linearize(color.b);
}

double _contrastRatio(Color a, Color b) {
  final l1 = _relativeLuminance(a);
  final l2 = _relativeLuminance(b);
  final lighter = math.max(l1, l2);
  final darker = math.min(l1, l2);
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  group('AppTheme', () {
    test('configures expected brightness and explicit brand colors', () {
      final light = AppTheme.lightTheme;
      final dark = AppTheme.darkTheme;

      expect(light.brightness, Brightness.light);
      expect(light.colorScheme.brightness, Brightness.light);
      expect(light.colorScheme.primary, AppColors.primary);
      expect(light.colorScheme.onPrimary, Colors.white);
      expect(light.colorScheme.onError, Colors.white);

      expect(dark.brightness, Brightness.dark);
      expect(dark.colorScheme.brightness, Brightness.dark);
      expect(dark.colorScheme.primary, AppColors.primaryLight);
      expect(dark.colorScheme.onPrimary, AppColors.darkBackground);
      expect(dark.colorScheme.onError, Colors.white);
    });

    test('meets WCAG AA (>= 4.5:1) contrast for core color pairs', () {
      for (final theme in [AppTheme.lightTheme, AppTheme.darkTheme]) {
        final scheme = theme.colorScheme;
        expect(
          _contrastRatio(scheme.primary, scheme.onPrimary),
          greaterThanOrEqualTo(4.5),
          reason: '${theme.brightness} primary/onPrimary contrast too low',
        );
        expect(
          _contrastRatio(scheme.error, scheme.onError),
          greaterThanOrEqualTo(4.5),
          reason: '${theme.brightness} error/onError contrast too low',
        );
        expect(
          _contrastRatio(scheme.surface, scheme.onSurface),
          greaterThanOrEqualTo(4.5),
          reason: '${theme.brightness} surface/onSurface contrast too low',
        );
      }
    });
  });
}
