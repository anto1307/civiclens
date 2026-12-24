import 'package:civiclens/core/errors/result.dart';
import 'package:civiclens/features/auth/domain/entities/auth_user.dart';
import 'package:civiclens/features/auth/domain/repositories/auth_repository.dart';

class RestoreSession {
  const RestoreSession(this._repository);

  final AuthRepository _repository;

  Future<Result<AuthUser?>> call() => _repository.restoreSession();
}
