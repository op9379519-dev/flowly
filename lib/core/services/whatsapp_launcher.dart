import 'package:url_launcher/url_launcher.dart';

class WhatsAppLauncher {
  WhatsAppLauncher._();

  /// Normalizes phone numbers to digits suitable for wa.me (defaults 10-digit numbers to India +91).
  static String normalizePhone(String raw) {
    var digits = raw.replaceAll(RegExp(r'\D'), '');
    if (digits.startsWith('0') && digits.length == 11) {
      digits = digits.substring(1);
    }
    if (digits.length == 10) {
      digits = '91$digits';
    }
    return digits;
  }

  static String renderTemplate({
    required String template,
    required String businessName,
    String contactName = '',
  }) {
    final effectiveContact = contactName.trim().isNotEmpty
        ? contactName.trim()
        : 'there';
    return template
        .replaceAll('{business}', businessName.trim())
        .replaceAll('{contact}', effectiveContact);
  }

  static Uri buildUri({required String phone, required String message}) {
    final normalized = normalizePhone(phone);
    final encoded = Uri.encodeComponent(message);
    return Uri.parse('https://wa.me/$normalized?text=$encoded');
  }

  /// Opens WhatsApp with prefilled message. User reviews & sends manually.
  static Future<bool> open({
    required String phone,
    required String message,
  }) async {
    final normalized = normalizePhone(phone);
    if (normalized.length < 8) return false;
    final uri = buildUri(phone: normalized, message: message);
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}

class UrlService {
  UrlService._();

  static Future<bool> openUrl(String raw) async {
    var cleaned = raw.trim();
    if (cleaned.isEmpty) return false;
    if (!cleaned.startsWith('http://') &&
        !cleaned.startsWith('https://') &&
        !cleaned.startsWith('tel:') &&
        !cleaned.startsWith('mailto:')) {
      cleaned = 'https://$cleaned';
    }
    final uri = Uri.tryParse(cleaned);
    if (uri == null) return false;
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }

  static Future<bool> dialPhone(String phone) async {
    final digits = phone.replaceAll(RegExp(r'[^\d+]'), '');
    if (digits.isEmpty) return false;
    return openUrl('tel:$digits');
  }
}
