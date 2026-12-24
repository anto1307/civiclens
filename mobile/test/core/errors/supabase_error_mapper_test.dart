import 'dart:async';
import 'dart:io';

import 'package:civiclens/core/errors/app_exception.dart' as app_ex;
import 'package:civiclens/core/errors/failure.dart';
import 'package:civiclens/core/errors/supabase_error_mapper.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  group('SupabaseErrorMapper', () {
    test('maps network and timeout errors to NetworkFailure', () {
      expect(
        SupabaseErrorMapper.map(const SocketException('offline')),
        const NetworkFailure(),
      );
      expect(
        SupabaseErrorMapper.map(TimeoutException('timed out')),
        const NetworkFailure(),
      );
    });

    test('maps AuthException to safe AuthFailure keys', () {
      expect(
        SupabaseErrorMapper.map(
          const AuthException('Raw internal auth detail', statusCode: '400'),
        ),
        const AuthFailure(message: 'auth_error', code: '400'),
      );
      expect(
        SupabaseErrorMapper.map(
          const AuthException(
            'Invalid login credentials',
            code: 'invalid_credentials',
            statusCode: '400',
          ),
        ),
        const AuthFailure(
          message: 'invalid_credentials',
          code: 'invalid_credentials',
        ),
      );
      expect(
        SupabaseErrorMapper.map(
          const AuthException(
            'Email not confirmed',
            code: 'email_not_confirmed',
          ),
        ),
        const AuthFailure(
          message: 'email_not_confirmed',
          code: 'email_not_confirmed',
        ),
      );
      expect(
        SupabaseErrorMapper.map(
          const AuthException(
            'User already registered',
            code: 'user_already_exists',
          ),
        ),
        const AuthFailure(
          message: 'user_already_exists',
          code: 'user_already_exists',
        ),
      );
      expect(
        SupabaseErrorMapper.map(
          const AuthException('Weak password', code: 'weak_password'),
        ),
        const AuthFailure(message: 'weak_password', code: 'weak_password'),
      );
      expect(
        SupabaseErrorMapper.map(
          const AuthException('Too many requests', statusCode: '429'),
        ),
        const AuthFailure(message: 'rate_limited', code: '429'),
      );
      expect(
        SupabaseErrorMapper.map(
          const AuthException('JWT expired', code: 'session_expired'),
        ),
        const AuthFailure(message: 'session_expired', code: 'session_expired'),
      );
      expect(
        SupabaseErrorMapper.map(
          const AuthException('SocketException: failed host lookup'),
        ),
        const AuthFailure(message: 'network_unavailable'),
      );
    });

    test('maps internal AuthException and ServerException codes safely', () {
      expect(
        SupabaseErrorMapper.map(
          const app_ex.AuthException(
            message: 'Session expired.',
            code: 'session_expired',
          ),
        ),
        const AuthFailure(message: 'session_expired', code: 'session_expired'),
      );
      expect(
        SupabaseErrorMapper.map(
          const app_ex.ServerException(
            message: 'Missing config',
            code: 'supabase_not_configured',
          ),
        ),
        const ServerFailure(
          message: 'supabase_not_configured',
          code: 'supabase_not_configured',
        ),
      );
    });

    test('maps PostgrestException and StorageException to safe keys', () {
      expect(
        SupabaseErrorMapper.map(
          const PostgrestException(message: 'RLS denied', code: '42501'),
        ),
        const ServerFailure(message: 'permission_denied', code: '42501'),
      );
      expect(
        SupabaseErrorMapper.map(
          const PostgrestException(message: 'dup', code: '23505'),
        ),
        const ServerFailure(message: 'duplicate_record', code: '23505'),
      );
      expect(
        SupabaseErrorMapper.map(
          const StorageException('Object not found', statusCode: '404'),
        ),
        const ServerFailure(message: 'storage_error', code: '404'),
      );
    });

    test('preserves structured FunctionException detail code', () {
      final result = SupabaseErrorMapper.map(
        const FunctionException(
          status: 403,
          details: {'code': 'admin_required'},
        ),
      );
      expect(
        result,
        const ServerFailure(message: 'function_error', code: 'admin_required'),
      );
    });

    test('maps unknown errors to UnexpectedFailure', () {
      expect(
        SupabaseErrorMapper.map(StateError('boom')),
        const UnexpectedFailure(),
      );
    });
  });
}
