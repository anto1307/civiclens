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

    test('validates passwords with minimum length of 8 characters', () {
      expect(Validators.isValidPassword('strongpass'), isTrue);
      expect(Validators.isValidPassword('12345678'), isTrue);
      expect(Validators.isValidPassword('1234567'), isFalse);
      expect(Validators.isValidPassword('        '), isFalse);
      expect(Validators.isValidPassword(null), isFalse);
    });

    test('validates display names between 2 and 80 trimmed characters', () {
      expect(Validators.isValidDisplayName('An'), isTrue);
      expect(Validators.isValidDisplayName('A' * 80), isTrue);
      expect(Validators.isValidDisplayName('  Anthony  '), isTrue);
      expect(Validators.isValidDisplayName('A'), isFalse);
      expect(Validators.isValidDisplayName('   '), isFalse);
      expect(Validators.isValidDisplayName('A' * 81), isFalse);
      expect(Validators.isValidDisplayName(null), isFalse);
    });
  });
}
