/// Base exception thrown by data sources before mapping into domain [Failure]s.
sealed class AppException implements Exception {
  const AppException({required this.message, this.code});

  final String message;
  final String? code;

  @override
  String toString() => '$runtimeType(code: $code, message: $message)';
}

final class NetworkException extends AppException {
  const NetworkException({
    super.message = 'No internet connection.',
    super.code,
  });
}

final class ServerException extends AppException {
  const ServerException({
    super.message = 'Unexpected server error.',
    super.code,
  });
}

final class AuthException extends AppException {
  const AuthException({super.message = 'Authentication failed.', super.code});
}

final class CacheException extends AppException {
  const CacheException({super.message = 'Local storage error.', super.code});
}
