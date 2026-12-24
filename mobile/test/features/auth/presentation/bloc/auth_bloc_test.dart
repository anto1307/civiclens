import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:civiclens/core/errors/failure.dart';
import 'package:civiclens/core/errors/result.dart';
import 'package:civiclens/features/auth/domain/entities/auth_user.dart';
import 'package:civiclens/features/auth/domain/repositories/auth_repository.dart';
import 'package:civiclens/features/auth/domain/usecases/restore_session.dart';
import 'package:civiclens/features/auth/domain/usecases/send_password_reset_email.dart';
import 'package:civiclens/features/auth/domain/usecases/sign_in_with_email.dart';
import 'package:civiclens/features/auth/domain/usecases/sign_out.dart';
import 'package:civiclens/features/auth/domain/usecases/sign_up_with_email.dart';
import 'package:civiclens/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:civiclens/features/auth/presentation/bloc/auth_event.dart';
import 'package:civiclens/features/auth/presentation/bloc/auth_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

void main() {
  late _MockAuthRepository repository;
  late StreamController<AuthUser?> authStreamController;

  const testUser = AuthUser(
    id: 'u-1',
    email: 'anthony@civiclens.in',
    displayName: 'Anthony',
    emailConfirmed: true,
    preferredLanguage: 'en',
  );

  AuthBloc buildBloc() => AuthBloc(
    authRepository: repository,
    restoreSession: RestoreSession(repository),
    signInWithEmail: SignInWithEmail(repository),
    signUpWithEmail: SignUpWithEmail(repository),
    sendPasswordResetEmail: SendPasswordResetEmail(repository),
    signOut: SignOut(repository),
  );

  setUp(() {
    repository = _MockAuthRepository();
    authStreamController = StreamController<AuthUser?>.broadcast();
    when(() => repository.authStateChanges)
        .thenAnswer((_) => authStreamController.stream);
  });

  tearDown(() async {
    await authStreamController.close();
  });

  group('AuthBloc', () {
    blocTest<AuthBloc, AuthState>(
      'restores existing session as authenticated',
      build: () {
        when(() => repository.restoreSession())
            .thenAnswer((_) async => const Success(testUser));
        return buildBloc();
      },
      act: (bloc) => bloc.add(const AuthStarted()),
      expect: () => const [
        AuthState(status: AuthStatus.authenticated, user: testUser),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'moves to unauthenticated when no session exists',
      build: () {
        when(() => repository.restoreSession())
            .thenAnswer((_) async => const Success(null));
        return buildBloc();
      },
      act: (bloc) => bloc.add(const AuthStarted()),
      expect: () => const [AuthState(status: AuthStatus.unauthenticated)],
    );

    blocTest<AuthBloc, AuthState>(
      'shows session_expired feedback when stored session cannot refresh',
      build: () {
        when(() => repository.restoreSession()).thenAnswer(
          (_) async =>
              const FailureResult(AuthFailure(message: 'session_expired')),
        );
        return buildBloc();
      },
      act: (bloc) => bloc.add(const AuthStarted()),
      expect: () => const [
        AuthState(
          status: AuthStatus.unauthenticated,
          feedbackKey: 'session_expired',
        ),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'reacts to PKCE authStateChanges stream sign-in and sign-out',
      build: () {
        when(() => repository.restoreSession())
            .thenAnswer((_) async => const Success(null));
        return buildBloc();
      },
      act: (bloc) async {
        bloc.add(const AuthStarted());
        await pumpEventQueue();
        authStreamController.add(testUser);
        await pumpEventQueue();
        authStreamController.add(null);
      },
      expect: () => const [
        AuthState(status: AuthStatus.unauthenticated),
        AuthState(status: AuthStatus.authenticated, user: testUser),
        AuthState(status: AuthStatus.unauthenticated),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'signs in with email and emits submitting then authenticated',
      build: () {
        when(
          () => repository.signInWithEmail(
            email: 'anthony@civiclens.in',
            password: 'password123',
          ),
        ).thenAnswer((_) async => const Success(testUser));
        return buildBloc();
      },
      act: (bloc) => bloc.add(
        const AuthSignInRequested(
          email: '  anthony@civiclens.in  ',
          password: 'password123',
        ),
      ),
      expect: () => const [
        AuthState(isSubmitting: true),
        AuthState(status: AuthStatus.authenticated, user: testUser),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'ignores duplicate sign-in requests while submitting',
      build: () {
        final completer = Completer<Result<AuthUser>>();
        when(
          () => repository.signInWithEmail(
            email: 'anthony@civiclens.in',
            password: 'password123',
          ),
        ).thenAnswer((_) {
          Future<void>.delayed(Duration.zero, () {
            if (!completer.isCompleted) {
              completer.complete(const Success(testUser));
            }
          });
          return completer.future;
        });
        return buildBloc();
      },
      act: (bloc) async {
        bloc
          ..add(
            const AuthSignInRequested(
              email: 'anthony@civiclens.in',
              password: 'password123',
            ),
          )
          ..add(
            const AuthSignInRequested(
              email: 'anthony@civiclens.in',
              password: 'password123',
            ),
          );
        await pumpEventQueue();
      },
      verify: (_) {
        verify(
          () => repository.signInWithEmail(
            email: 'anthony@civiclens.in',
            password: 'password123',
          ),
        ).called(1);
      },
    );

    blocTest<AuthBloc, AuthState>(
      'emits errorKey on failed login',
      build: () {
        when(
          () => repository.signInWithEmail(
            email: 'anthony@civiclens.in',
            password: 'wrongpassword',
          ),
        ).thenAnswer(
          (_) async =>
              const FailureResult(AuthFailure(message: 'invalid_credentials')),
        );
        return buildBloc();
      },
      act: (bloc) => bloc.add(
        const AuthSignInRequested(
          email: 'anthony@civiclens.in',
          password: 'wrongpassword',
        ),
      ),
      expect: () => const [
        AuthState(isSubmitting: true),
        AuthState(
          status: AuthStatus.unauthenticated,
          errorKey: 'invalid_credentials',
        ),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'moves to awaitingEmailVerification when registration requires confirmation',
      build: () {
        when(
          () => repository.signUpWithEmail(
            email: 'new@civiclens.in',
            password: 'password123',
            displayName: 'New User',
            preferredLanguage: 'ta',
          ),
        ).thenAnswer(
          (_) async => const Success(
            SignUpOutcome(user: null, requiresEmailVerification: true),
          ),
        );
        return buildBloc();
      },
      act: (bloc) => bloc.add(
        const AuthSignUpRequested(
          email: ' new@civiclens.in ',
          password: 'password123',
          displayName: ' New User ',
          preferredLanguage: 'ta',
        ),
      ),
      expect: () => const [
        AuthState(isSubmitting: true),
        AuthState(
          status: AuthStatus.awaitingEmailVerification,
          pendingEmail: 'new@civiclens.in',
          feedbackKey: 'email_verification_sent',
        ),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'emits password_reset_sent feedback on reset success',
      build: () {
        when(
          () =>
              repository.sendPasswordResetEmail(email: 'anthony@civiclens.in'),
        ).thenAnswer((_) async => const Success(null));
        return buildBloc();
      },
      seed: () => const AuthState(status: AuthStatus.unauthenticated),
      act: (bloc) => bloc.add(
        const AuthPasswordResetRequested(email: 'anthony@civiclens.in'),
      ),
      expect: () => const [
        AuthState(status: AuthStatus.unauthenticated, isSubmitting: true),
        AuthState(
          status: AuthStatus.unauthenticated,
          feedbackKey: 'password_reset_sent',
        ),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'signs out authenticated user and clears error/feedback',
      build: () {
        when(() => repository.signOut())
            .thenAnswer((_) async => const Success(null));
        return buildBloc();
      },
      seed: () =>
          const AuthState(status: AuthStatus.authenticated, user: testUser),
      act: (bloc) => bloc.add(const AuthSignOutRequested()),
      expect: () => const [
        AuthState(
          status: AuthStatus.authenticated,
          user: testUser,
          isSubmitting: true,
        ),
        AuthState(status: AuthStatus.unauthenticated),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'clears error and feedback keys on AuthFeedbackCleared',
      build: buildBloc,
      seed: () => const AuthState(
        status: AuthStatus.unauthenticated,
        errorKey: 'invalid_credentials',
        feedbackKey: 'password_reset_sent',
      ),
      act: (bloc) => bloc.add(const AuthFeedbackCleared()),
      expect: () => const [AuthState(status: AuthStatus.unauthenticated)],
    );

    test(
      'AuthSignInRequested and AuthSignUpRequested omit password from props',
      () {
        const a = AuthSignInRequested(email: 'a@b.com', password: 'secret-one');
        const b = AuthSignInRequested(email: 'a@b.com', password: 'secret-two');
        expect(a.props, b.props);
      },
    );
  });
}
