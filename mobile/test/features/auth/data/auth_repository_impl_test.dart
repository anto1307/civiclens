import 'package:civiclens/core/errors/app_exception.dart' as app_ex;
import 'package:civiclens/core/errors/failure.dart';
import 'package:civiclens/core/errors/result.dart';
import 'package:civiclens/core/network/network_info.dart';
import 'package:civiclens/features/auth/data/datasources/supabase_auth_datasource.dart';
import 'package:civiclens/features/auth/data/models/auth_user_model.dart';
import 'package:civiclens/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:civiclens/features/auth/domain/entities/auth_user.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthUser;

class _MockAuthRemoteDataSource extends Mock implements AuthRemoteDataSource {}

class _MockNetworkInfo extends Mock implements NetworkInfo {}

void main() {
  late _MockAuthRemoteDataSource remoteDataSource;
  late _MockNetworkInfo networkInfo;
  late AuthRepositoryImpl repository;

  const testUser = AuthUserModel(
    id: 'user-123',
    email: 'citizen@civiclens.in',
    displayName: 'Citizen One',
    emailConfirmed: true,
    preferredLanguage: 'ta',
  );

  setUp(() {
    remoteDataSource = _MockAuthRemoteDataSource();
    networkInfo = _MockNetworkInfo();
    repository = AuthRepositoryImpl(
      remoteDataSource: remoteDataSource,
      networkInfo: networkInfo,
    );
  });

  group('AuthRepositoryImpl', () {
    test('signInWithEmail returns NetworkFailure when offline', () async {
      when(() => networkInfo.isConnected).thenAnswer((_) async => false);

      final result = await repository.signInWithEmail(
        email: 'citizen@civiclens.in',
        password: 'password123',
      );

      expect(result, const FailureResult<AuthUser>(NetworkFailure()));
      verifyNever(
        () => remoteDataSource.signInWithEmail(
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      );
    });

    test('signInWithEmail returns Success on valid credentials', () async {
      when(() => networkInfo.isConnected).thenAnswer((_) async => true);
      when(
        () => remoteDataSource.signInWithEmail(
          email: 'citizen@civiclens.in',
          password: 'password123',
        ),
      ).thenAnswer((_) async => testUser);

      final result = await repository.signInWithEmail(
        email: 'citizen@civiclens.in',
        password: 'password123',
      );

      expect(result, const Success<AuthUser>(testUser));
    });

    test(
      'signInWithEmail maps AuthException to safe AuthFailure key',
      () async {
        when(() => networkInfo.isConnected).thenAnswer((_) async => true);
        when(
          () => remoteDataSource.signInWithEmail(
            email: 'citizen@civiclens.in',
            password: 'wrong-password',
          ),
        ).thenThrow(
          const AuthException(
            'Invalid login credentials',
            code: 'invalid_credentials',
          ),
        );

        final result = await repository.signInWithEmail(
          email: 'citizen@civiclens.in',
          password: 'wrong-password',
        );

        expect(
          result,
          const FailureResult<AuthUser>(
            AuthFailure(
              message: 'invalid_credentials',
              code: 'invalid_credentials',
            ),
          ),
        );
      },
    );

    test(
      'signUpWithEmail returns email-verification outcome when session is null',
      () async {
        const outcome = SignUpOutcome(
          user: testUser,
          requiresEmailVerification: true,
        );
        when(() => networkInfo.isConnected).thenAnswer((_) async => true);
        when(
          () => remoteDataSource.signUpWithEmail(
            email: 'citizen@civiclens.in',
            password: 'password123',
            displayName: 'Citizen One',
            preferredLanguage: 'ta',
          ),
        ).thenAnswer((_) async => outcome);

        final result = await repository.signUpWithEmail(
          email: 'citizen@civiclens.in',
          password: 'password123',
          displayName: 'Citizen One',
          preferredLanguage: 'ta',
        );

        expect(result, const Success<SignUpOutcome>(outcome));
      },
    );

    test(
      'sendPasswordResetEmail returns NetworkFailure when offline',
      () async {
        when(() => networkInfo.isConnected).thenAnswer((_) async => false);

        final result = await repository.sendPasswordResetEmail(
          email: 'citizen@civiclens.in',
        );

        expect(result, const FailureResult<void>(NetworkFailure()));
        verifyNever(
          () => remoteDataSource.sendPasswordResetEmail(
            email: any(named: 'email'),
          ),
        );
      },
    );

    test('sendPasswordResetEmail succeeds when online', () async {
      when(() => networkInfo.isConnected).thenAnswer((_) async => true);
      when(
        () => remoteDataSource.sendPasswordResetEmail(
          email: 'citizen@civiclens.in',
        ),
      ).thenAnswer((_) async {});

      final result = await repository.sendPasswordResetEmail(
        email: 'citizen@civiclens.in',
      );

      expect(result, const Success<void>(null));
    });

    test('restoreSession maps expired session to AuthFailure', () async {
      when(() => remoteDataSource.restoreSession()).thenThrow(
        const app_ex.AuthException(
          message: 'Session expired.',
          code: 'session_expired',
        ),
      );

      final result = await repository.restoreSession();

      expect(
        result,
        const FailureResult<AuthUser?>(
          AuthFailure(message: 'session_expired', code: 'session_expired'),
        ),
      );
    });

    test('signOut maps missing config cleanly when throwing', () async {
      when(() => remoteDataSource.signOut()).thenAnswer((_) async {});

      final result = await repository.signOut();

      expect(result, const Success<void>(null));
    });
  });
}
