import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../controllers/auth_controller.dart';
import '../../routes/app_routes.dart';
import 'snackbar_helper.dart';

/// Helper terpusat untuk menangani deep link recovery kata sandi secara atomik
/// tanpa race condition antara Cold Start (SplashView) dan Warm Start (main.dart).
class DeepLinkHelper {
  static String? _lastHandledUri;
  static DateTime? _lastHandledTime;
  static bool isHandling = false;

  /// Memproses deep link recovery password secara atomik.
  /// Mengembalikan `true` jika URI adalah tautan recovery dan telah ditangani.
  static Future<bool> handleRecoveryUri(Uri uri) async {
    final uriStr = uri.toString();
    if (!uriStr.contains('reset-password') && !uriStr.contains('recovery')) {
      return false;
    }

    final now = DateTime.now();
    if (_lastHandledUri == uriStr &&
        _lastHandledTime != null &&
        now.difference(_lastHandledTime!).inSeconds < 5) {
      return true; // Sudah atau sedang diproses, abaikan pemanggilan ganda
    }
    _lastHandledUri = uriStr;
    _lastHandledTime = now;
    isHandling = true;

    FlutterNativeSplash.remove();

    // 1. Bersihkan sesi aktif lama dan status login sebelum masuk alur pemulihan
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(AuthController.keyIsLoggedIn, false);
      await Supabase.instance.client.auth.signOut();
    } catch (_) {}

    // 2. Tukar token URL recovery dengan sesi sementara Supabase
    try {
      await Supabase.instance.client.auth.getSessionFromUrl(uri);
      Get.offAllNamed(AppRoutes.resetPassword);
      return true;
    } catch (_) {
      SnackbarHelper.error(
        'Tautan reset password sudah kedaluwarsa atau sudah pernah digunakan.',
        title: 'Tautan Tidak Berlaku',
      );
      if (Get.currentRoute != AppRoutes.login &&
          Get.currentRoute != AppRoutes.splash &&
          Get.currentRoute != '/') {
        Get.offAllNamed(AppRoutes.login);
      }
      return false;
    } finally {
      isHandling = false;
    }
  }
}
