/// Reusable input validators for CivicLens forms (no UI strings hardcoded).
abstract final class Validators {
  static final RegExp _emailPattern = RegExp(
    r'^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$',
  );
  static final RegExp _indianMobilePattern = RegExp(r'^[6-9]\d{9}$');

  static bool isNotBlank(String? value) =>
      value != null && value.trim().isNotEmpty;

  static bool isValidEmail(String? value) =>
      isNotBlank(value) && _emailPattern.hasMatch(value!.trim());

  static bool isValidPassword(String? value) =>
      isNotBlank(value) && value!.length >= 8;

  static bool isValidDisplayName(String? value) {
    if (value == null) return false;
    final length = value.trim().length;
    return length >= 2 && length <= 80;
  }

  static bool isValidIndianMobile(String? value) {
    if (!isNotBlank(value)) return false;
    final digits = value!.replaceAll(RegExp(r'\D'), '');
    final normalized = digits.length == 12 && digits.startsWith('91')
        ? digits.substring(2)
        : digits;
    return _indianMobilePattern.hasMatch(normalized);
  }
}
