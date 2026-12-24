import 'dart:async';

import 'package:civiclens/core/errors/result.dart';
import 'package:civiclens/features/auth/domain/entities/auth_user.dart';
import 'package:civiclens/features/auth/domain/repositories/auth_repository.dart';
import 'package:civiclens/features/auth/domain/usecases/restore_session.dart';
import 'package:civiclens/features/auth/domain/usecases/send_password_reset_email.dart';
import 'package:civiclens/features/auth/domain/usecases/sign_in_with_email.dart';
import 'package:civiclens/features/auth/domain/usecases/sign_out.dart';
import 'package:civiclens/features/auth/domain/usecases/sign_up_with_email.dart';
import 'package:civiclens/features/auth/presentation/bloc/auth_event.dart';
import 'package:civiclens/features/auth/presentation/bloc/auth_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Coordinates authentication lifecycle, session restoration, PKCE auth-stream
/// updates, and duplicate-submission protection.
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc({
    required this._authRepository,
    required this._restoreSession,
    required this._signInWithEmail,
    required this._signUpWithEmail,
    required this._sendPasswordResetEmail,
    required this._signOut,
  }) : super(const AuthState()) {
    on<AuthStarted>(_onStarted);
    on<AuthStateChanged>(_onAuthStateChanged);
    on<AuthSignInRequested>(_onSignInRequested);
    on<AuthSignUpRequested>(_onSignUpRequested);
    on<AuthPasswordResetRequested>(_onPasswordResetRequested);
    on<AuthSignOutRequested>(_onSignOutRequested);
    on<AuthFeedbackCleared>(_onFeedbackCleared);
  }

  final AuthRepository _authRepository;
  final RestoreSession _restoreSession;
  final SignInWithEmail _signInWithEmail;
  final SignUpWithEmail _signUpWithEmail;
  final SendPasswordResetEmail _sendPasswordResetEmail;
  final SignOut _signOut;

  StreamSubscription<AuthUser?>? _authSubscription;

  Future<void> _onStarted(AuthStarted event, Emitter<AuthState> emit) async {
    _authSubscription ??= _authRepository.authStateChanges.listen(
      (user) => add(AuthStateChanged(user)),
    );

    final result = await _restoreSession();
    switch (result) {
      case Success(:final data):
        if (data != null) {
          emit(
            state.copyWith(
              status: AuthStatus.authenticated,
              user: data,
              isSubmitting: false,
              clearError: true,
              clearFeedback: true,
              clearPendingEmail: true,
            ),
          );
        } else {
          emit(
            state.copyWith(
              status: AuthStatus.unauthenticated,
              clearUser: true,
              isSubmitting: false,
              clearError: true,
            ),
          );
        }
      case FailureResult(:final failure):
        final isExpired = failure.message == 'session_expired';
        emit(
          state.copyWith(
            status: AuthStatus.unauthenticated,
            clearUser: true,
            isSubmitting: false,
            clearError: true,
            feedbackKey: isExpired ? 'session_expired' : null,
            clearFeedback: !isExpired,
          ),
        );
    }
  }

  void _onAuthStateChanged(AuthStateChanged event, Emitter<AuthState> emit) {
    final user = event.user;
    if (user != null) {
      emit(
        state.copyWith(
          status: AuthStatus.authenticated,
          user: user,
          isSubmitting: false,
          clearError: true,
          clearFeedback: true,
          clearPendingEmail: true,
        ),
      );
    } else if (state.status == AuthStatus.authenticated) {
      emit(
        state.copyWith(
          status: AuthStatus.unauthenticated,
          clearUser: true,
          isSubmitting: false,
          clearError: true,
        ),
      );
    }
  }

  Future<void> _onSignInRequested(
    AuthSignInRequested event,
    Emitter<AuthState> emit,
  ) async {
    if (state.isSubmitting) return;
    emit(
      state.copyWith(isSubmitting: true, clearError: true, clearFeedback: true),
    );

    final result = await _signInWithEmail(
      email: event.email,
      password: event.password,
    );
    switch (result) {
      case Success(:final data):
        emit(
          state.copyWith(
            status: AuthStatus.authenticated,
            user: data,
            isSubmitting: false,
            clearError: true,
            clearFeedback: true,
            clearPendingEmail: true,
          ),
        );
      case FailureResult(:final failure):
        emit(
          state.copyWith(
            status: state.status == AuthStatus.initial
                ? AuthStatus.unauthenticated
                : state.status,
            isSubmitting: false,
            errorKey: failure.message,
          ),
        );
    }
  }

  Future<void> _onSignUpRequested(
    AuthSignUpRequested event,
    Emitter<AuthState> emit,
  ) async {
    if (state.isSubmitting) return;
    emit(
      state.copyWith(isSubmitting: true, clearError: true, clearFeedback: true),
    );

    final result = await _signUpWithEmail(
      email: event.email,
      password: event.password,
      displayName: event.displayName,
      preferredLanguage: event.preferredLanguage,
    );
    switch (result) {
      case Success(:final data):
        if (data.requiresEmailVerification || data.user == null) {
          emit(
            state.copyWith(
              status: AuthStatus.awaitingEmailVerification,
              clearUser: true,
              isSubmitting: false,
              pendingEmail: event.email.trim(),
              feedbackKey: 'email_verification_sent',
              clearError: true,
            ),
          );
        } else {
          emit(
            state.copyWith(
              status: AuthStatus.authenticated,
              user: data.user,
              isSubmitting: false,
              clearError: true,
              clearFeedback: true,
              clearPendingEmail: true,
            ),
          );
        }
      case FailureResult(:final failure):
        emit(state.copyWith(isSubmitting: false, errorKey: failure.message));
    }
  }

  Future<void> _onPasswordResetRequested(
    AuthPasswordResetRequested event,
    Emitter<AuthState> emit,
  ) async {
    if (state.isSubmitting) return;
    emit(
      state.copyWith(isSubmitting: true, clearError: true, clearFeedback: true),
    );

    final result = await _sendPasswordResetEmail(email: event.email);
    switch (result) {
      case Success():
        emit(
          state.copyWith(
            isSubmitting: false,
            feedbackKey: 'password_reset_sent',
            clearError: true,
          ),
        );
      case FailureResult(:final failure):
        emit(state.copyWith(isSubmitting: false, errorKey: failure.message));
    }
  }

  Future<void> _onSignOutRequested(
    AuthSignOutRequested event,
    Emitter<AuthState> emit,
  ) async {
    if (state.isSubmitting) return;
    emit(
      state.copyWith(isSubmitting: true, clearError: true, clearFeedback: true),
    );

    final result = await _signOut();
    switch (result) {
      case Success():
        emit(
          state.copyWith(
            status: AuthStatus.unauthenticated,
            clearUser: true,
            isSubmitting: false,
            clearError: true,
            clearFeedback: true,
            clearPendingEmail: true,
          ),
        );
      case FailureResult(:final failure):
        emit(state.copyWith(isSubmitting: false, errorKey: failure.message));
    }
  }

  void _onFeedbackCleared(AuthFeedbackCleared event, Emitter<AuthState> emit) {
    emit(state.copyWith(clearError: true, clearFeedback: true));
  }

  @override
  Future<void> close() async {
    await _authSubscription?.cancel();
    return super.close();
  }
}
