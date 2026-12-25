class Validators {
  Validators._();

  static String? requiredText(String? value, {String label = 'Field'}) {
    if (value == null || value.trim().isEmpty) return '$label is required';
    return null;
  }

  static String? positiveAmount(String? value) {
    if (value == null || value.trim().isEmpty) return 'Enter an amount';
    final clean = value.replaceAll(',', '').replaceAll('₹', '').trim();
    final parsed = double.tryParse(clean);
    if (parsed == null || parsed <= 0) return 'Enter a valid positive amount';
    return null;
  }

  static String? phoneOptional(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final digits = value.replaceAll(RegExp(r'\D'), '');
    if (digits.length < 7 || digits.length > 15) {
      return 'Enter a valid phone number';
    }
    return null;
  }

  static String? phoneRequired(String? value) {
    if (value == null || value.trim().isEmpty) return 'Phone is required';
    return phoneOptional(value);
  }
}
