import 'package:equatable/equatable.dart';

/// Typed domain failure returned across repository boundaries.
sealed class Failure extends Equatable {
  const Failure({required this.message, this.code});

  final String message;
  final String? code;

  @override
  List<Object?> get props => [message, code];
}

final class NetworkFailure extends Failure {
  const NetworkFailure({super.message = 'network_unavailable', super.code});
}

final class ServerFailure extends Failure {
  const ServerFailure({super.message = 'server_error', super.code});
}

final class AuthFailure extends Failure {
  const AuthFailure({super.message = 'auth_error', super.code});
}

final class ValidationFailure extends Failure {
  const ValidationFailure({required super.message, super.code});
}

final class UnexpectedFailure extends Failure {
  const UnexpectedFailure({super.message = 'unexpected_error', super.code});
}
