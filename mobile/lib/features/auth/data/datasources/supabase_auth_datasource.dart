import 'package:civiclens/core/config/app_config.dart';
import 'package:civiclens/core/errors/app_exception.dart' as app_ex;
import 'package:civiclens/core/services/supabase_service.dart';
import 'package:civiclens/features/auth/data/models/auth_user_model.dart';
import 'package:civiclens/features/auth/domain/entities/auth_user.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthUser;

/// Contract for remote authentication calls (mockable in unit tests).
abstract interface class AuthRemoteDataSource {
  AuthUserModel? get currentUser;

  Stream<AuthUserModel?> get authStateChanges;

  Future<AuthUserModel?> restoreSession();

  Future<AuthUserModel> signInWithEmail({
    required String email,
    required String password,
  });

  Future<SignUpOutcome> signUpWithEmail({
    required String email,
    required String password,
    required String displayName,
    required String preferredLanguage,
  });

  Future<void> sendPasswordResetEmail({required String email});

  Future<void> signOut();
}

/// Supabase Auth implementation supporting PKCE deep links, session refresh,
/// and email verification flows.
class SupabaseAuthDataSource implements AuthRemoteDataSource {
  const SupabaseAuthDataSource(this._supabaseService);

  final SupabaseService _supabaseService;

  SupabaseClient _requireClient() {
    final client = _supabaseService.clientOrNull;
    if (client == null) {
      throw const app_ex.ServerException(
        message: 'Supabase client is not configured.',
        code: 'supabase_not_configured',
      );
    }
    return client;
  }

  @override
  AuthUserModel? get currentUser {
    final user = _supabaseService.clientOrNull?.auth.currentUser;
    return user == null ? null : AuthUserModel.fromSupabaseUser(user);
  }

  @override
  Stream<AuthUserModel?> get authStateChanges {
    final client = _supabaseService.clientOrNull;
    if (client == null) {
      return const Stream<AuthUserModel?>.empty();
    }
    return client.auth.onAuthStateChange.map((authState) {
      final user = authState.session?.user;
      return user == null ? null : AuthUserModel.fromSupabaseUser(user);
    });
  }

  @override
  Future<AuthUserModel?> restoreSession() async {
    final client = _supabaseService.clientOrNull;
    if (client == null) {
      return null;
    }

    final session = client.auth.currentSession;
    if (session == null) {
      return null;
    }

    if (session.isExpired) {
      try {
        final refreshed = await client.auth.refreshSession();
        final refreshedUser = refreshed.user;
        if (refreshedUser == null) {
          await client.auth.signOut();
          throw const app_ex.AuthException(
            message: 'Session expired.',
            code: 'session_expired',
          );
        }
        return await _hydrateUser(client, refreshedUser);
      } on AuthException {
        await client.auth.signOut();
        throw const app_ex.AuthException(
          message: 'Session expired.',
          code: 'session_expired',
        );
      }
    }

    return _hydrateUser(client, session.user);
  }

  @override
  Future<AuthUserModel> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final client = _requireClient();
    final response = await client.auth.signInWithPassword(
      email: email,
      password: password,
    );
    final user = response.user;
    if (user == null) {
      throw const app_ex.AuthException(
        message: 'Sign in returned no user.',
        code: 'invalid_credentials',
      );
    }
    return _hydrateUser(client, user);
  }

  @override
  Future<SignUpOutcome> signUpWithEmail({
    required String email,
    required String password,
    required String displayName,
    required String preferredLanguage,
  }) async {
    final client = _requireClient();
    final safeLang = preferredLanguage == 'ta' ? 'ta' : 'en';
    final response = await client.auth.signUp(
      email: email,
      password: password,
      emailRedirectTo: AppConfig.authRedirectUrl,
      data: {'display_name': displayName, 'preferred_language': safeLang},
    );

    final user = response.user;
    if (response.session == null) {
      return SignUpOutcome(
        user: user == null ? null : AuthUserModel.fromSupabaseUser(user),
        requiresEmailVerification: true,
      );
    }

    return SignUpOutcome(
      user: user == null ? null : await _hydrateUser(client, user),
      requiresEmailVerification: false,
    );
  }

  @override
  Future<void> sendPasswordResetEmail({required String email}) async {
    final client = _requireClient();
    await client.auth.resetPasswordForEmail(
      email,
      redirectTo: AppConfig.authRedirectUrl,
    );
  }

  @override
  Future<void> signOut() async {
    final client = _supabaseService.clientOrNull;
    if (client == null) {
      return;
    }
    await client.auth.signOut();
  }

  /// Reads non-private profile fields belonging to the authenticated user.
  Future<AuthUserModel> _hydrateUser(SupabaseClient client, User user) async {
    try {
      final row = await client
          .from('profiles')
          .select('display_name, preferred_language')
          .eq('id', user.id)
          .maybeSingle();

      return AuthUserModel.fromSupabaseUser(
        user,
        profileDisplayName: row?['display_name'] as String?,
        profilePreferredLanguage: row?['preferred_language'] as String?,
      );
    } on PostgrestException {
      // Fall back to Auth user metadata if profile query is transiently unavailable.
      return AuthUserModel.fromSupabaseUser(user);
    }
  }
}
