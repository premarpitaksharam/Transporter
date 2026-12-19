/// Form validators. Each returns `null` when the value is valid, or an
/// error message to show under the text field.
class Validators {
  Validators._();

  static String? required(String? value, {String field = 'This field'}) {
    if (value == null || value.trim().isEmpty) return '$field is required';
    return null;
  }

  /// Indian mobile numbers: 10 digits starting with 6, 7, 8 or 9.
  static String? indianMobile(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Enter your mobile number';
    if (!RegExp(r'^[6-9]\d{9}$').hasMatch(v)) {
      return 'Enter a valid 10-digit mobile number';
    }
    return null;
  }

  static String? email(String? value, {bool optional = false}) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return optional ? null : 'Enter your email';
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v)) {
      return 'Enter a valid email address';
    }
    return null;
  }

  /// GSTIN format: 2 digits state code + 10 char PAN + 1 entity + Z + 1 check.
  static String? gstin(String? value, {bool optional = true}) {
    final v = value?.trim().toUpperCase() ?? '';
    if (v.isEmpty) return optional ? null : 'Enter GSTIN';
    if (!RegExp(r'^\d{2}[A-Z]{5}\d{4}[A-Z][1-9A-Z]Z[0-9A-Z]$').hasMatch(v)) {
      return 'Enter a valid 15-character GSTIN';
    }
    return null;
  }

  /// PAN format: ABCDE1234F
  static String? pan(String? value, {bool optional = true}) {
    final v = value?.trim().toUpperCase() ?? '';
    if (v.isEmpty) return optional ? null : 'Enter PAN';
    if (!RegExp(r'^[A-Z]{5}\d{4}[A-Z]$').hasMatch(v)) {
      return 'Enter a valid 10-character PAN';
    }
    return null;
  }

  /// A positive decimal number, e.g. a dimension or weight.
  static String? positiveNumber(String? value, {String field = 'Value'}) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return '$field is required';
    final n = double.tryParse(v);
    if (n == null) return 'Enter a number';
    if (n <= 0) return '$field must be more than 0';
    return null;
  }
}
