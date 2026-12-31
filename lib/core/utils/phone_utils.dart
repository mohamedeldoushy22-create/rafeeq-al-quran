/// Normalizes phone numbers (especially Egyptian 01x numbers) for WhatsApp links.
class PhoneUtils {
  PhoneUtils._();

  static String digitsOnly(String raw) {
    return raw.replaceAll(RegExp(r'[^0-9+]'), '');
  }

  /// Returns digits suitable for `https://wa.me/<number>` (no leading `+`).
  static String normalizeForWhatsApp(String raw, {String defaultCountryCode = '20'}) {
    var cleaned = raw.trim().replaceAll(RegExp(r'[^0-9+]'), '');
    if (cleaned.isEmpty) return '';
    if (cleaned.startsWith('+')) {
      return cleaned.substring(1);
    }
    if (cleaned.startsWith('00')) {
      return cleaned.substring(2);
    }
    if (cleaned.startsWith('0') && cleaned.length == 11) {
      // Egyptian mobile: 010..., 011..., 012..., 015...
      return '$defaultCountryCode${cleaned.substring(1)}';
    }
    if (cleaned.length == 10 && cleaned.startsWith('1')) {
      return '$defaultCountryCode$cleaned';
    }
    return cleaned;
  }

  static bool isValidPhone(String raw) {
    final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    return digits.length >= 8 && digits.length <= 15;
  }
}
