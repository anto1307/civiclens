import 'package:civiclens/core/errors/failure.dart';
import 'package:civiclens/core/errors/result.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Result', () {
    test('Success supports value equality and reports isSuccess', () {
      const a = Success<int>(42);
      const b = Success<int>(42);
      const c = Success<int>(99);

      expect(a, equals(b));
      expect(a.hashCode, equals(b.hashCode));
      expect(a, isNot(equals(c)));
      expect(a.isSuccess, isTrue);
      expect(a.isFailure, isFalse);
      expect(a.data, 42);
    });

    test('FailureResult supports value equality and reports isFailure', () {
      const failureA = NetworkFailure(code: 'offline');
      const failureB = NetworkFailure(code: 'offline');
      const failureC = ServerFailure(code: '500');

      const a = FailureResult<int>(failureA);
      const b = FailureResult<int>(failureB);
      const c = FailureResult<int>(failureC);

      expect(a, equals(b));
      expect(a.hashCode, equals(b.hashCode));
      expect(a, isNot(equals(c)));
      expect(a.isFailure, isTrue);
      expect(a.isSuccess, isFalse);
      expect(a.failure, failureA);
    });

    test('Success and FailureResult are never equal', () {
      const Result<String> success = Success<String>('ok');
      const Result<String> failure = FailureResult<String>(UnexpectedFailure());

      expect(success, isNot(equals(failure)));
    });
  });
}
