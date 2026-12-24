import 'package:civiclens/features/auth/domain/entities/auth_user.dart';
import 'package:equatable/equatable.dart';

enum AuthStatus {
  initial,
  unauthenticated,
  authenticated,
  awaitingEmailVerification,
}

class AuthState extends Equatable {
  const AuthState({
    this.status = AuthStatus.initial,
    this.user,
    this.isSubmitting = false,
    this.errorKey,
    this.feedbackKey,
    this.pendingEmail,
  });

  final AuthStatus status;
  final AuthUser? user;
  final bool isSubmitting;
  final String? errorKey;
  final String? feedbackKey;
  final String? pendingEmail;

  bool get isAuthenticated =>
      status == AuthStatus.authenticated && user != null;

  AuthState copyWith({
    AuthStatus? status,
    AuthUser? user,
    bool clearUser = false,
    bool? isSubmitting,
    String? errorKey,
    bool clearError = false,
    String? feedbackKey,
    bool clearFeedback = false,
    String? pendingEmail,
    bool clearPendingEmail = false,
  }) {
    return AuthState(
      status: status ?? this.status,
      user: clearUser ? null : (user ?? this.user),
      isSubmitting: isSubmitting ?? this.isSubmitting,
      errorKey: clearError ? null : (errorKey ?? this.errorKey),
      feedbackKey: clearFeedback ? null : (feedbackKey ?? this.feedbackKey),
      pendingEmail: clearPendingEmail
          ? null
          : (pendingEmail ?? this.pendingEmail),
    );
  }

  @override
  List<Object?> get props => [
    status,
    user,
    isSubmitting,
    errorKey,
    feedbackKey,
    pendingEmail,
  ];
}
