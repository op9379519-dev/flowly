import 'package:intl/intl.dart';

class CurrencyFormatter {
  CurrencyFormatter._();

  static final NumberFormat _inrCompact = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 0,
  );

  static final NumberFormat _inrExact = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 2,
  );

  static String formatPaise(int paise, {bool showDecimalsIfNeeded = true}) {
    final rupees = paise / 100.0;
    if (showDecimalsIfNeeded && paise % 100 != 0) {
      return _inrExact.format(rupees);
    }
    return _inrCompact.format(rupees.round());
  }

  static String formatPaiseExact(int paise) => _inrExact.format(paise / 100.0);

  static String formatRupeesPlain(int paise) {
    if (paise % 100 == 0) return (paise ~/ 100).toString();
    return (paise / 100.0).toStringAsFixed(2);
  }

  /// Parses user money strings like "200", "1,500.50", "15k", "₹2,400".
  static int? parseToPaise(String raw) {
    var clean = raw
        .trim()
        .toLowerCase()
        .replaceAll('₹', '')
        .replaceAll('rs.', '')
        .replaceAll('rs', '')
        .replaceAll('inr', '')
        .replaceAll(',', '')
        .replaceAll(' ', '');
    if (clean.isEmpty) return null;
    double multiplier = 1;
    if (clean.endsWith('k')) {
      multiplier = 1000;
      clean = clean.substring(0, clean.length - 1);
    } else if (clean.endsWith('l') || clean.endsWith('lac')) {
      multiplier = 100000;
      clean = clean.replaceAll(RegExp(r'lac$'), '').replaceAll(RegExp(r'l$'), '');
    }
    final value = double.tryParse(clean);
    if (value == null || value.isNaN || value.isInfinite) return null;
    return (value * multiplier * 100).round();
  }
}
