import 'package:civiclens/core/errors/result.dart';
import 'package:civiclens/features/auth/domain/repositories/auth_repository.dart';

class SendPasswordResetEmail {
  const SendPasswordResetEmail(this._repository);

  final AuthRepository _repository;

  Future<Result<void>> call({required String email}) =>
      _repository.sendPasswordResetEmail(email: email.trim());
}
