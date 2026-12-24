import 'dart:async';
import 'dart:io';

import 'package:civiclens/core/errors/app_exception.dart' as app_ex;
import 'package:civiclens/core/errors/failure.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Maps Supabase, network, and internal exceptions into typed domain [Failure]s
/// using safe localization-ready error keys rather than exposing raw messages.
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
      return AuthFailure(
        message: _mapAuthErrorKey(error),
        code: error.code ?? error.statusCode,
      );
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
      return AuthFailure(
        message: _mapInternalAuthKey(error.code),
        code: error.code,
      );
    }
    if (error is app_ex.ServerException) {
      return ServerFailure(
        message: error.code == 'supabase_not_configured'
            ? 'supabase_not_configured'
            : 'server_error',
        code: error.code,
      );
    }
    return const UnexpectedFailure();
  }

  static String _mapAuthErrorKey(AuthException error) {
    final code = error.code?.toLowerCase();
    final msg = error.message.toLowerCase();

    if (error.statusCode == '429' ||
        code == 'over_email_send_rate_limit' ||
        code == 'over_request_rate_limit' ||
        msg.contains('rate limit')) {
      return 'rate_limited';
    }
    if (code == 'invalid_credentials' ||
        msg.contains('invalid login credentials')) {
      return 'invalid_credentials';
    }
    if (code == 'email_not_confirmed' || msg.contains('email not confirmed')) {
      return 'email_not_confirmed';
    }
    if (code == 'user_already_exists' ||
        code == 'email_exists' ||
        msg.contains('already registered') ||
        msg.contains('already exists')) {
      return 'user_already_exists';
    }
    if (code == 'weak_password' || msg.contains('weak password')) {
      return 'weak_password';
    }
    if (code == 'session_expired' ||
        code == 'refresh_token_not_found' ||
        code == 'refresh_token_already_used' ||
        msg.contains('session expired') ||
        msg.contains('jwt expired')) {
      return 'session_expired';
    }
    if (msg.contains('socketexception') ||
        msg.contains('failed host lookup') ||
        msg.contains('network')) {
      return 'network_unavailable';
    }
    return 'auth_error';
  }

  static String _mapInternalAuthKey(String? code) => switch (code) {
    'session_expired' => 'session_expired',
    'invalid_credentials' => 'invalid_credentials',
    'email_not_confirmed' => 'email_not_confirmed',
    'supabase_not_configured' => 'supabase_not_configured',
    _ => 'auth_error',
  };
}
