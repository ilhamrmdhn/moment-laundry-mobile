import 'package:app_links/app_links.dart';
import 'package:flutter/material.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:get/get.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_config.dart';
import '../../core/utils/deep_link_helper.dart';
import '../../controllers/auth_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../routes/app_routes.dart';

class SplashView extends StatefulWidget {
  const SplashView({super.key});

  @override
  State<SplashView> createState() => _SplashViewState();
}

class _SplashViewState extends State<SplashView> {
  bool _hasNavigated = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initAndNavigate();
    });
  }

  void _safeNavigate(String route) {
    if (_hasNavigated || !mounted) return;
    _hasNavigated = true;
    FlutterNativeSplash.remove();
    Get.offAllNamed(route);
  }

  Future<void> _initAndNavigate() async {
    // 1. Cek apakah ada Deep Link saat aplikasi dibuka dari kondisi mati (Cold Start)
    try {
      final initialUri = await AppLinks().getInitialLink().timeout(
        const Duration(milliseconds: 1500),
        onTimeout: () => null,
      );
      if (initialUri != null) {
        final handled = await DeepLinkHelper.handleRecoveryUri(initialUri);
        if (handled) return;
      }
    } catch (_) {}

    // Cegah navigasi ganda jika deep-link sedang diproses atau route sudah berpindah
    if (DeepLinkHelper.isHandling || Get.currentRoute != AppRoutes.splash || _hasNavigated) {
      return;
    }

    // 2. Cek ketersediaan admin di database
    try {
      final hasAdmin = await Supabase.instance.client
          .rpc('has_registered_admin')
          .timeout(const Duration(seconds: 3));

      if (hasAdmin == false) {
        await Supabase.instance.client.auth.signOut();
        _safeNavigate(AppRoutes.register);
        return;
      }
    } catch (_) {}

    if (DeepLinkHelper.isHandling || Get.currentRoute != AppRoutes.splash || _hasNavigated) {
      return;
    }

    // 3. Cek sesi login aktif (Hanya masuk home jika pengguna sudah pernah login resmi)
    try {
      final prefs = await SharedPreferences.getInstance();
      final isLoggedIn = prefs.getBool(AuthController.keyIsLoggedIn) ?? false;
      final session = Supabase.instance.client.auth.currentSession;

      if (session != null && isLoggedIn) {
        _safeNavigate(AppRoutes.home);
      } else {
        // Jika ada sesi tersisa tapi isLoggedIn == false (misal token recovery yang ditinggalkan):
        if (session != null) {
          try {
            await Supabase.instance.client.auth.signOut();
          } catch (_) {}
        }
        _safeNavigate(AppRoutes.login);
      }
    } catch (_) {
      _safeNavigate(AppRoutes.login);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset(
              'assets/icons/icon_splash.png',
              width: 140,
              height: 140,
              fit: BoxFit.contain,
            ),
            const SizedBox(height: 20),
            const Text(
              AppConfig.appName,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
