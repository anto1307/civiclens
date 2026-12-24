/// Runtime configuration sourced strictly from `--dart-define-from-file=.env.json`.
///
/// Never commit real keys or place a Supabase `service_role` key in this app.
abstract final class AppConfig {
  static const String appEnv = String.fromEnvironment(
    'APP_ENV',
    defaultValue: 'development',
  );

  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');

  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
  );

  /// Deep-link callback matching AndroidManifest.xml and supabase/config.toml.
  static const String authRedirectUrl = 'in.civiclens.app://auth-callback';

  /// True when both non-placeholder Supabase URL and anon key are provided.
  static bool get isSupabaseConfigured =>
      isValidConfig(url: supabaseUrl, anonKey: supabaseAnonKey, env: appEnv);

  /// Requires HTTPS outside the `development` environment (L3).
  static bool isValidConfig({
    required String url,
    required String anonKey,
    String env = appEnv,
  }) {
    final trimmedUrl = url.trim();
    final trimmedKey = anonKey.trim();
    if (trimmedUrl.isEmpty || trimmedKey.isEmpty) {
      return false;
    }
    if (trimmedUrl.contains('your-project-ref') ||
        trimmedKey.contains('your-public-anon-key')) {
      return false;
    }
    final uri = Uri.tryParse(trimmedUrl);
    if (uri == null || !uri.hasAuthority) {
      return false;
    }
    if (uri.scheme == 'https') {
      return true;
    }
    return env == 'development' && uri.scheme == 'http';
  }
}
