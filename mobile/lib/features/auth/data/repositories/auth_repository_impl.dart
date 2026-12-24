import 'package:civiclens/core/errors/failure.dart';
import 'package:civiclens/core/errors/result.dart';
import 'package:civiclens/core/errors/supabase_error_mapper.dart';
import 'package:civiclens/core/network/network_info.dart';
import 'package:civiclens/features/auth/data/datasources/supabase_auth_datasource.dart';
import 'package:civiclens/features/auth/domain/entities/auth_user.dart';
import 'package:civiclens/features/auth/domain/repositories/auth_repository.dart';

/// Concrete [AuthRepository] coordinating network checks, remote data source,
/// and safe domain [Failure] mapping.
class AuthRepositoryImpl implements AuthRepository {
  const AuthRepositoryImpl({
    required this._remoteDataSource,
    required this._networkInfo,
  });

  final AuthRemoteDataSource _remoteDataSource;
  final NetworkInfo _networkInfo;

  @override
  AuthUser? get currentUser => _remoteDataSource.currentUser;

  @override
  Stream<AuthUser?> get authStateChanges => _remoteDataSource.authStateChanges;

  @override
  Future<Result<AuthUser?>> restoreSession() async {
    try {
      final user = await _remoteDataSource.restoreSession();
      return Success(user);
    } catch (error) {
      return FailureResult(SupabaseErrorMapper.map(error));
    }
  }

  @override
  Future<Result<AuthUser>> signInWithEmail({
    required String email,
    required String password,
  }) async {
    if (!await _networkInfo.isConnected) {
      return const FailureResult(NetworkFailure());
    }
    try {
      final user = await _remoteDataSource.signInWithEmail(
        email: email,
        password: password,
      );
      return Success(user);
    } catch (error) {
      return FailureResult(SupabaseErrorMapper.map(error));
    }
  }

  @override
  Future<Result<SignUpOutcome>> signUpWithEmail({
    required String email,
    required String password,
    required String displayName,
    required String preferredLanguage,
  }) async {
    if (!await _networkInfo.isConnected) {
      return const FailureResult(NetworkFailure());
    }
    try {
      final outcome = await _remoteDataSource.signUpWithEmail(
        email: email,
        password: password,
        displayName: displayName,
        preferredLanguage: preferredLanguage,
      );
      return Success(outcome);
    } catch (error) {
      return FailureResult(SupabaseErrorMapper.map(error));
    }
  }

  @override
  Future<Result<void>> sendPasswordResetEmail({required String email}) async {
    if (!await _networkInfo.isConnected) {
      return const FailureResult(NetworkFailure());
    }
    try {
      await _remoteDataSource.sendPasswordResetEmail(email: email);
      return const Success(null);
    } catch (error) {
      return FailureResult(SupabaseErrorMapper.map(error));
    }
  }

  @override
  Future<Result<void>> signOut() async {
    try {
      await _remoteDataSource.signOut();
      return const Success(null);
    } catch (error) {
      return FailureResult(SupabaseErrorMapper.map(error));
    }
  }
}
