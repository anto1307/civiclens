import 'dart:async';
import 'dart:io';

import 'package:civiclens/core/errors/app_exception.dart' as app_ex;
import 'package:civiclens/core/errors/failure.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Maps Supabase, network, and internal exceptions into typed domain [Failure]s
/// using safe error keys rather than exposing raw backend messages to UI (L4).
abstract final class SupabaseErrorMapper {
  static Failure map(Object error) {
    if (error is Failure) {
      return error;
    }
    if (error is app_ex.NetworkException ||
        error is SocketException ||
        error is TimeoutException) {
      return const NetworkFailure();
    }
    if (error is AuthException) {
      return AuthFailure(message: 'auth_error', code: error.statusCode);
    }
    if (error is PostgrestException) {
      return ServerFailure(
        message: switch (error.code) {
          '42501' => 'permission_denied',
          '23505' => 'duplicate_record',
          _ => 'server_error',
        },
        code: error.code,
      );
    }
    if (error is StorageException) {
      return ServerFailure(message: 'storage_error', code: error.statusCode);
    }
    if (error is FunctionException) {
      final details = error.details;
      final detailCode = details is Map && details['code'] is String
          ? details['code'] as String
          : error.status.toString();
      return ServerFailure(message: 'function_error', code: detailCode);
    }
    if (error is app_ex.AuthException) {
      return AuthFailure(message: 'auth_error', code: error.code);
    }
    if (error is app_ex.ServerException) {
      return ServerFailure(message: 'server_error', code: error.code);
    }
    return const UnexpectedFailure();
  }
}
