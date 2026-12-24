import 'package:civiclens/features/auth/domain/entities/auth_user.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthUser;

/// Data-layer mapper converting Supabase [User] and optional profile metadata
/// into a pure domain [AuthUser].
class AuthUserModel extends AuthUser {
  const AuthUserModel({
    required super.id,
    required super.email,
    required super.displayName,
    required super.emailConfirmed,
    super.preferredLanguage,
  });

  factory AuthUserModel.fromSupabaseUser(
    User user, {
    String? profileDisplayName,
    String? profilePreferredLanguage,
  }) {
    final metadata = user.userMetadata ?? const <String, dynamic>{};
    final metaName = metadata['display_name'];
    final metaLang = metadata['preferred_language'];

    final rawName =
        (profileDisplayName != null && profileDisplayName.trim().isNotEmpty)
        ? profileDisplayName.trim()
        : (metaName is String ? metaName.trim() : '');

    final rawLang =
        (profilePreferredLanguage == 'ta' || profilePreferredLanguage == 'en')
        ? profilePreferredLanguage!
        : (metaLang == 'ta' || metaLang == 'en' ? metaLang as String : 'en');

    return AuthUserModel(
      id: user.id,
      email: user.email ?? '',
      displayName: rawName,
      emailConfirmed: user.emailConfirmedAt != null,
      preferredLanguage: rawLang,
    );
  }
}
