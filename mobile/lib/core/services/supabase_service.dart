import 'package:civiclens/core/config/app_config.dart';
import 'package:civiclens/core/utils/app_logger.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Thin lifecycle wrapper around [Supabase] initialization and client access.
///
/// Initialization is skipped gracefully when `SUPABASE_URL`/`SUPABASE_ANON_KEY`
/// are not supplied via `--dart-define-from-file=.env.json`.
class SupabaseService {
  SupabaseService();

  bool _isInitialized = false;

  bool get isInitialized => _isInitialized;

  SupabaseClient? get clientOrNull =>
      _isInitialized ? Supabase.instance.client : null;

  Future<void> initialize({
    String url = AppConfig.supabaseUrl,
    String anonKey = AppConfig.supabaseAnonKey,
  }) async {
    if (_isInitialized) {
      return;
    }

    if (!AppConfig.isValidConfig(url: url, anonKey: anonKey)) {
      AppLogger.debug(
        'Supabase skipped: provide SUPABASE_URL and SUPABASE_ANON_KEY via '
        '--dart-define-from-file=.env.json to enable backend features.',
        tag: 'SupabaseService',
      );
      return;
    }

    await Supabase.initialize(
      url: url.trim(),
      publishableKey: anonKey.trim(),
      authOptions: const FlutterAuthClientOptions(
        authFlowType: AuthFlowType.pkce,
      ),
      debug: kDebugMode,
    );
    _isInitialized = true;
    AppLogger.debug(
      'Supabase initialized (env: ${AppConfig.appEnv}).',
      tag: 'SupabaseService',
    );
  }
}
