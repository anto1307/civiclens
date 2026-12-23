import 'dart:async';
import 'dart:io';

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

    test('maps AuthException to safe AuthFailure key', () {
      final result = SupabaseErrorMapper.map(
        const AuthException('Raw internal auth detail', statusCode: '400'),
      );
      expect(result, const AuthFailure(message: 'auth_error', code: '400'));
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
