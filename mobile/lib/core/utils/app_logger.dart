import 'package:flutter/foundation.dart';

/// Debug-only logger to avoid leaking operational details or PII in release builds.
abstract final class AppLogger {
  static void debug(String message, {String tag = 'CivicLens'}) {
    if (kDebugMode) {
      debugPrint('[$tag] $message');
    }
  }

  static void error(
    String message, {
    Object? error,
    StackTrace? stackTrace,
    String tag = 'CivicLens',
  }) {
    if (kDebugMode) {
      debugPrint('[$tag][ERROR] $message${error != null ? ' | $error' : ''}');
      if (stackTrace != null) {
        debugPrint(stackTrace.toString());
      }
    }
  }
}
