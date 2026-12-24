import 'package:civiclens/core/errors/result.dart';
import 'package:civiclens/features/auth/domain/entities/auth_user.dart';
import 'package:civiclens/features/auth/domain/repositories/auth_repository.dart';

class SignUpWithEmail {
  const SignUpWithEmail(this._repository);

  final AuthRepository _repository;

  Future<Result<SignUpOutcome>> call({
    required String email,
    required String password,
    required String displayName,
    required String preferredLanguage,
  }) => _repository.signUpWithEmail(
    email: email.trim(),
    password: password,
    displayName: displayName.trim(),
    preferredLanguage: preferredLanguage,
  );
}
