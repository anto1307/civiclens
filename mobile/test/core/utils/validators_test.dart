import 'package:civiclens/core/utils/validators.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Validators', () {
    test('validates non-blank text', () {
      expect(Validators.isNotBlank('CivicLens'), isTrue);
      expect(Validators.isNotBlank('   '), isFalse);
      expect(Validators.isNotBlank(null), isFalse);
    });

    test('validates email addresses', () {
      expect(Validators.isValidEmail('citizen@civiclens.in'), isTrue);
      expect(Validators.isValidEmail('invalid-email'), isFalse);
    });

    test('validates Indian mobile numbers with or without +91 prefix', () {
      expect(Validators.isValidIndianMobile('9876543210'), isTrue);
      expect(Validators.isValidIndianMobile('+91 98765 43210'), isTrue);
      expect(Validators.isValidIndianMobile('12345'), isFalse);
      expect(Validators.isValidIndianMobile('5876543210'), isFalse);
    });
  });
}
