import 'package:equatable/equatable.dart';

/// Pure domain representation of an authenticated CivicLens user.
///
/// Role values are intentionally omitted here so authorization always stays
/// enforced server-side by PostgreSQL Row Level Security (RLS).
class AuthUser extends Equatable {
  const AuthUser({
    required this.id,
    required this.email,
    required this.displayName,
    required this.emailConfirmed,
    this.preferredLanguage = 'en',
  });

  final String id;
  final String email;
  final String displayName;
  final bool emailConfirmed;
  final String preferredLanguage;

  @override
  List<Object> get props => [
    id,
    email,
    displayName,
    emailConfirmed,
    preferredLanguage,
  ];
}

/// Outcome returned when registering a new account with email and password.
class SignUpOutcome extends Equatable {
  const SignUpOutcome({required this.requiresEmailVerification, this.user});

  final AuthUser? user;
  final bool requiresEmailVerification;

  @override
  List<Object?> get props => [user, requiresEmailVerification];
}
