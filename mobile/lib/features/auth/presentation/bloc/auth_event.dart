import 'package:civiclens/features/auth/domain/entities/auth_user.dart';
import 'package:equatable/equatable.dart';

sealed class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object?> get props => [];
}

final class AuthStarted extends AuthEvent {
  const AuthStarted();
}

final class AuthStateChanged extends AuthEvent {
  const AuthStateChanged(this.user);

  final AuthUser? user;

  @override
  List<Object?> get props => [user];
}

final class AuthSignInRequested extends AuthEvent {
  const AuthSignInRequested({required this.email, required this.password});

  final String email;
  final String password;

  @override
  List<Object?> get props => [email]; // Never expose passwords in props/logs.
}

final class AuthSignUpRequested extends AuthEvent {
  const AuthSignUpRequested({
    required this.email,
    required this.password,
    required this.displayName,
    required this.preferredLanguage,
  });

  final String email;
  final String password;
  final String displayName;
  final String preferredLanguage;

  @override
  List<Object?> get props => [email, displayName, preferredLanguage];
}

final class AuthPasswordResetRequested extends AuthEvent {
  const AuthPasswordResetRequested({required this.email});

  final String email;

  @override
  List<Object?> get props => [email];
}

final class AuthSignOutRequested extends AuthEvent {
  const AuthSignOutRequested();
}

final class AuthFeedbackCleared extends AuthEvent {
  const AuthFeedbackCleared();
}
