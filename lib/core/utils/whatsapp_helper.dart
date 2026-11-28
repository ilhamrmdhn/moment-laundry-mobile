import 'package:url_launcher/url_launcher.dart';
import 'snackbar_helper.dart';

class WhatsAppHelper {
  /// Clean and format phone number to international 62 format
  static String formatPhone(String phone) {
    String clean = phone.replaceAll(RegExp(r'\D'), '');
    if (clean.startsWith('0')) {
      clean = '62${clean.substring(1)}';
    } else if (clean.startsWith('8')) {
      clean = '62$clean';
    } else if (!clean.startsWith('62')) {
      clean = '62$clean';
    }
    return clean;
  }

  /// Convert phone digits to Indonesian local 08 format (e.g. 62812 -> 0812)
  static String to08(String phone) {
    String clean = phone.replaceAll(RegExp(r'\D'), '');
    if (clean.startsWith('62')) {
      return '0${clean.substring(2)}';
    } else if (clean.startsWith('8')) {
      return '0$clean';
    }
    return clean;
  }

  /// Format phone number into human-readable chunks for UI display (e.g. 0815-9827-491)
  static String formatDisplayPhone(String phone) {
    final clean = to08(phone);
    if (clean.length == 10 || clean.length == 11) {
      return '${clean.substring(0, 4)}-${clean.substring(4, 7)}-${clean.substring(7)}';
    } else if (clean.length >= 12) {
      return '${clean.substring(0, 4)}-${clean.substring(4, 8)}-${clean.substring(8)}';
    }
    return clean;
  }

  /// Check if query matches stored phone number, supporting 08, 62, +62, and partial numbers
  static bool isPhoneMatch(String? storedPhone, String query) {
    if (storedPhone == null || storedPhone.trim().isEmpty) return false;
    final storedDigits = storedPhone.replaceAll(RegExp(r'\D'), '');
    final queryDigits = query.replaceAll(RegExp(r'\D'), '');

    if (queryDigits.isEmpty) return false;

    // 1. Direct match on raw digits
    if (storedDigits.contains(queryDigits)) return true;

    // 2. Local 08 vs International 62 normalization
    final s08 = to08(storedDigits);
    final s62 = formatPhone(storedDigits);

    final q08 = to08(queryDigits);
    final q62 = formatPhone(queryDigits);

    return s08.contains(queryDigits) ||
        s62.contains(queryDigits) ||
        s08.contains(q08) ||
        s62.contains(q62);
  }

  /// Launch WhatsApp or WhatsApp Business seamlessly
  static Future<void> launchWhatsApp({
    required String phone,
    required String message,
  }) async {
    final cleanPhone = formatPhone(phone);
    final encodedMessage = Uri.encodeComponent(message);

    // 1. WhatsApp native URI (Direct intent to WhatsApp or WhatsApp Business)
    final nativeUri =
        Uri.parse('whatsapp://send?phone=$cleanPhone&text=$encodedMessage');

    // 2. Fallback web deep links
    final waMeUri =
        Uri.parse('https://wa.me/$cleanPhone?text=$encodedMessage');
    final apiWaUri =
        Uri.parse('https://api.whatsapp.com/send?phone=$cleanPhone&text=$encodedMessage');

    try {
      // Try native intent first (opens WhatsApp or WhatsApp Business directly)
      if (await canLaunchUrl(nativeUri)) {
        await launchUrl(nativeUri, mode: LaunchMode.externalApplication);
        return;
      }

      // Try wa.me
      if (await canLaunchUrl(waMeUri)) {
        await launchUrl(waMeUri, mode: LaunchMode.externalApplication);
        return;
      }

      // If canLaunchUrl returned false (e.g. package visibility quirk on Android 11+),
      // still attempt to launch native intent directly
      final directLaunch =
          await launchUrl(nativeUri, mode: LaunchMode.externalApplication);
      if (directLaunch) return;

      // Fallback: try waMeUri directly
      final webLaunch =
          await launchUrl(waMeUri, mode: LaunchMode.externalApplication);
      if (webLaunch) return;

      // Final fallback: api.whatsapp.com
      await launchUrl(apiWaUri, mode: LaunchMode.externalApplication);
    } catch (_) {
      try {
        // Last attempt via browser
        await launchUrl(waMeUri, mode: LaunchMode.externalApplication);
      } catch (e) {
        SnackbarHelper.warning(
          'Pastikan WhatsApp atau WhatsApp Business terpasang di HP Anda.',
          title: 'Gagal Membuka WhatsApp',
        );
      }
    }
  }
}
