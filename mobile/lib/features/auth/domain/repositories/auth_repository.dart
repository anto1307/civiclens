import 'package:civiclens/core/errors/result.dart';
import 'package:civiclens/features/auth/domain/entities/auth_user.dart';

/// Contract for CivicLens authentication operations.
abstract interface class AuthRepository {
  AuthUser? get currentUser;

  Stream<AuthUser?> get authStateChanges;

  Future<Result<AuthUser?>> restoreSession();

  Future<Result<AuthUser>> signInWithEmail({
    required String email,
    required String password,
  });

  Future<Result<SignUpOutcome>> signUpWithEmail({
    required String email,
    required String password,
    required String displayName,
    required String preferredLanguage,
  });

  Future<Result<void>> sendPasswordResetEmail({required String email});

  Future<Result<void>> signOut();
}
