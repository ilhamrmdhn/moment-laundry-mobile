import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/constants/app_config.dart';
import '../core/utils/error_helper.dart';
import '../core/utils/snackbar_helper.dart';
import '../models/user_model.dart';
import '../routes/app_routes.dart';
import 'customer_controller.dart';
import 'payment_method_controller.dart';
import 'service_controller.dart';
import 'transaction_controller.dart';

enum OwnerPinVerifyResult {
  valid,
  invalid,
  notConfigured,
  offlineUnavailable,
  lockedOut,
}

class AuthController extends GetxController {
  final SupabaseClient? _customClient;
  SupabaseClient get _supabase => _customClient ?? Supabase.instance.client;

  AuthController({SupabaseClient? supabaseClient})
      : _customClient = supabaseClient;

  static const String keyRememberMe = 'auth_remember_me';
  static const String keyIsLoggedIn = 'auth_is_logged_in';
  static const String keySavedEmail = 'auth_saved_email';
  static const String keySavedPassword = 'auth_saved_password';
  static const String keyOwnerPin = 'auth_owner_pin';
  static const String keyCachedUser = 'auth_cached_user';
  static const String keyHasCashierAccount = 'auth_has_cashier_account';
  static const String defaultOwnerPin = '123456';
  static const int maxFailedPinAttempts = 5;
  static const Duration pinLockoutDuration = Duration(seconds: 30);

  // Cooldown anti-brute-force PIN di memori aplikasi
  int _failedPinAttempts = 0;
  DateTime? _pinLockoutUntil;

  int get pinLockoutRemainingSeconds {
    final until = _pinLockoutUntil;
    if (until == null) return 0;
    final diff = until.difference(DateTime.now());
    if (diff.inMilliseconds <= 0) {
      _pinLockoutUntil = null;
      _failedPinAttempts = 0;
      return 0;
    }
    return (diff.inMilliseconds / 1000).ceil();
  }

  void resetPinAttemptGuard() {
    _failedPinAttempts = 0;
    _pinLockoutUntil = null;
  }

  void _recordFailedPinAttempt() {
    _failedPinAttempts++;
    if (_failedPinAttempts >= maxFailedPinAttempts) {
      _pinLockoutUntil = DateTime.now().add(pinLockoutDuration);
    }
  }

  // Form Controllers
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final nameController = TextEditingController();

  final loginFormKey = GlobalKey<FormState>();
  final registerFormKey = GlobalKey<FormState>();

  // Observables
  final RxBool isLoading = false.obs;
  final RxBool isPasswordHidden = true.obs;
  final RxBool rememberMe = false.obs;
  final RxBool hasCashierAccount = false.obs;
  final RxBool hasOwnerPin = false.obs;
  final Rxn<UserModel> currentUser = Rxn<UserModel>();

  bool _profileSyncedFromServer = false;
  bool _isRefreshingProfile = false;
  bool get needsProfileSync => !_profileSyncedFromServer;

  bool get isAdmin => currentUser.value?.isAdmin ?? false;
  bool get isOwner => isAdmin;

  @override
  void onInit() {
    super.onInit();
    _checkCurrentUser();
    loadSavedCredentials();
    _listenAuthEvents();
  }

  void _listenAuthEvents() {
    try {
      _supabase.auth.onAuthStateChange.listen((data) {
        if (data.event == AuthChangeEvent.passwordRecovery) {
          Get.toNamed(AppRoutes.resetPassword);
        } else if ((data.event == AuthChangeEvent.tokenRefreshed ||
                data.event == AuthChangeEvent.signedIn) &&
            data.session != null &&
            !_profileSyncedFromServer) {
          refreshSessionProfile();
        }
      });
    } catch (_) {}
  }

  /// Load credentials if "Ingat Saya" was previously enabled
  Future<void> loadSavedCredentials() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final isRemembered = prefs.getBool(keyRememberMe) ?? false;
      rememberMe.value = isRemembered;
      if (isRemembered) {
        final savedEmail = prefs.getString(keySavedEmail) ?? '';
        if (savedEmail.isNotEmpty) {
          emailController.text = savedEmail;
        }
        // Hapus sisa kata sandi plaintext dari penyimpanan lokal jika pernah tersimpan
        if (prefs.containsKey(keySavedPassword)) {
          await prefs.remove(keySavedPassword);
        }
      }
    } catch (_) {}
  }

  String get currentUserEmail {
    try {
      return _supabase.auth.currentUser?.email ?? emailController.text.trim();
    } catch (_) {
      return emailController.text.trim();
    }
  }

  Future<void> cacheUserProfile(UserModel user) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(keyCachedUser, jsonEncode(user.toJson()));
    } catch (_) {}
  }

  Future<UserModel?> loadCachedUserProfile({String? expectedUserId}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(keyCachedUser);
      if (raw == null || raw.isEmpty) return null;
      final cached = UserModel.fromJson(
        Map<String, dynamic>.from(jsonDecode(raw) as Map),
      );
      if (expectedUserId != null && cached.id != expectedUserId) {
        return null;
      }
      currentUser.value = cached;
      final cachedPin = prefs.getString(keyOwnerPin);
      hasOwnerPin.value = cachedPin != null && cachedPin.trim().isNotEmpty;
      hasCashierAccount.value = prefs.getBool(keyHasCashierAccount) ?? false;
      return cached;
    } catch (_) {
      return null;
    }
  }

  Future<void> clearCachedUserProfile() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(keyCachedUser);
    } catch (_) {}
  }

  Future<void> _checkCurrentUser() async {
    try {
      final session = _supabase.auth.currentSession;
      if (session != null) {
        await loadCachedUserProfile(expectedUserId: session.user.id);
        await _loadUserProfile(session.user.id);
        syncMasterDataAfterLogin();
      }
    } catch (_) {}
  }

  /// Sinkronkan master data (Pelanggan, Layanan, Metode Bayar) setelah sesi login aktif
  void syncMasterDataAfterLogin() {
    if (Get.isRegistered<CustomerController>()) {
      Get.find<CustomerController>().fetchCustomers();
    }
    if (Get.isRegistered<ServiceController>()) {
      Get.find<ServiceController>().fetchServices();
    }
    if (Get.isRegistered<PaymentMethodController>()) {
      Get.find<PaymentMethodController>().fetchPaymentMethods();
    }
    if (Get.isRegistered<TransactionController>()) {
      Get.find<TransactionController>().fetchTodayStats();
      Get.find<TransactionController>().fetchTransactions();
    }
  }

  void togglePasswordVisibility() {
    isPasswordHidden.value = !isPasswordHidden.value;
  }

  void toggleRememberMe(bool? value) async {
    rememberMe.value = value ?? !rememberMe.value;
    if (!rememberMe.value) {
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool(keyRememberMe, false);
        await prefs.remove(keySavedEmail);
        await prefs.remove(keySavedPassword);
      } catch (_) {}
    }
  }

  Future<void> _loadUserProfile(String userId) async {
    try {
      final data = await _supabase
          .from('users')
          .select()
          .eq('id', userId)
          .maybeSingle()
          .timeout(const Duration(seconds: 6));

      if (data != null) {
        final profile = UserModel.fromJson(data);
        currentUser.value = profile;
        _profileSyncedFromServer = true;
        await cacheUserProfile(profile);
        if (profile.isAdmin) {
          checkCashierAccount();
          final rawPin = data['owner_pin']?.toString().trim() ?? '';
          hasOwnerPin.value = rawPin.isNotEmpty;
          try {
            final prefs = await SharedPreferences.getInstance();
            if (rawPin.isNotEmpty) {
              await prefs.setString(keyOwnerPin, rawPin);
            } else {
              await prefs.remove(keyOwnerPin);
            }
          } catch (_) {}
        }
      } else {
        // Sesi yatim: akun user ini sudah tidak ada di database Supabase
        await clearCachedUserProfile();
        await _supabase.auth.signOut();
        currentUser.value = null;
        _profileSyncedFromServer = false;
        final hasAdmin = await checkHasAdmin();
        Get.offAllNamed(hasAdmin ? AppRoutes.login : AppRoutes.register);
      }
    } catch (_) {
      // Tetap gunakan cache profil lokal saat offline; tandai belum sync agar di-refresh saat online
    }
  }

  /// Muat ulang profil pengguna aktif dari Supabase (dipanggil saat koneksi kembali pulih atau tab dibuka)
  Future<void> refreshSessionProfile({bool force = false}) async {
    if (_isRefreshingProfile) return;
    final session = _supabase.auth.currentSession;
    if (session == null) return;
    if (!force && _profileSyncedFromServer && currentUser.value != null) return;

    _isRefreshingProfile = true;
    try {
      if (currentUser.value == null) {
        await loadCachedUserProfile(expectedUserId: session.user.id);
      }
      final wasSynced = _profileSyncedFromServer;
      await _loadUserProfile(session.user.id);
      if (_profileSyncedFromServer && (!wasSynced || force)) {
        syncMasterDataAfterLogin();
      }
    } finally {
      _isRefreshingProfile = false;
    }
  }

  /// FR-01: Login using Email and Password
  Future<void> login() async {
    if (!loginFormKey.currentState!.validate()) return;

    isLoading.value = true;
    try {
      final email = emailController.text.trim().toLowerCase();
      final password = passwordController.text.trim();

      final response = await _supabase.auth.signInWithPassword(
        email: email,
        password: password,
      );

      final user = response.user;
      if (user != null) {
        await _loadUserProfile(user.id);
        syncMasterDataAfterLogin();

        // Simpan email terakhir secara otomatis agar mempermudah login berikutnya
        try {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setBool(keyRememberMe, true);
          await prefs.setBool(keyIsLoggedIn, true);
          await prefs.setString(keySavedEmail, email);
          await prefs.remove(keySavedPassword);
        } catch (_) {}

        // Bersihkan controller password demi keamanan memori
        passwordController.clear();

        // Navigate directly to Home
        Get.offAllNamed(AppRoutes.home);

        SnackbarHelper.success('Selamat datang kembali!', title: 'Login Berhasil');
      }
    } on AuthException catch (e) {
      SnackbarHelper.error(
        ErrorHelper.getHumanReadableMessage(e),
        title: 'Gagal Masuk',
      );
    } on SocketException {
      // NFR-02: Offline awareness
      SnackbarHelper.warning(
        'Tidak ada koneksi internet. Periksa jaringan Anda.',
        title: 'Koneksi Terputus',
      );
    } catch (e) {
      SnackbarHelper.error(
        ErrorHelper.getHumanReadableMessage(e),
        title: 'Terjadi Kesalahan',
      );
    } finally {
      isLoading.value = false;
    }
  }

  /// Memeriksa apakah sudah ada akun ADMIN terdaftar di sistem
  Future<bool> checkHasAdmin() async {
    try {
      final res = await _supabase.rpc('has_registered_admin');
      return res == true;
    } catch (_) {
      try {
        final data = await _supabase
            .from('users')
            .select('id')
            .eq('role', 'ADMIN')
            .limit(1);
        return (data as List).isNotEmpty;
      } catch (_) {
        return true; // Fallback aman
      }
    }
  }

  /// FR-02: Register new user (Set Password + Role ADMIN instan tanpa OTP)
  Future<void> register() async {
    if (!registerFormKey.currentState!.validate()) return;

    isLoading.value = true;
    try {
      final email = emailController.text.trim().toLowerCase();
      final password = passwordController.text;
      final fullName = nameController.text.trim();

      final res = await _supabase.auth.signUp(
        email: email,
        password: password,
      );

      final user = res.user;
      if (user != null) {
        final hasAdmin = await checkHasAdmin();
        final assignedRole = hasAdmin ? 'KASIR' : 'ADMIN';

        await _supabase.from('users').upsert({
          'id': user.id,
          'full_name': fullName,
          'role': assignedRole,
        });

        SnackbarHelper.success(
          'Akun Owner berhasil didaftarkan. Silakan masuk.',
          title: 'Registrasi Berhasil',
        );

        Get.offAllNamed(AppRoutes.login);
      }
    } on AuthException catch (e) {
      SnackbarHelper.error(
        ErrorHelper.getHumanReadableMessage(e),
        title: 'Pendaftaran Gagal',
      );
    } catch (e) {
      SnackbarHelper.error(
        ErrorHelper.getHumanReadableMessage(e),
        title: 'Terjadi Kesalahan',
      );
    } finally {
      isLoading.value = false;
    }
  }

  static DateTime? _lastResetRequestTime;

  /// FR-03: Reset Password
  Future<void> sendPasswordReset(String email) async {
    final cleanEmail = email.trim();
    if (cleanEmail.isEmpty || !GetUtils.isEmail(cleanEmail)) {
      SnackbarHelper.warning(
        'Masukkan format email yang valid.',
        title: 'Email Tidak Valid',
      );
      return;
    }

    if (_lastResetRequestTime != null) {
      final elapsed = DateTime.now().difference(_lastResetRequestTime!);
      if (elapsed < const Duration(seconds: 60)) {
        final remaining = 60 - elapsed.inSeconds;
        SnackbarHelper.warning(
          'Tautan pemulihan baru saja dikirim. Tunggu $remaining detik sebelum meminta lagi.',
          title: 'Mohon Tunggu',
        );
        return;
      }
    }

    isLoading.value = true;
    try {
      // 1. Verifikasi terlebih dahulu apakah email benar-benar milik akun Owner
      final isAdmin = await _supabase.rpc('verify_is_admin_email', params: {
        'input_email': cleanEmail,
      }).timeout(const Duration(seconds: 4));

      if (isAdmin != true) {
        SnackbarHelper.error(
          'Email tersebut tidak terdaftar sebagai akun Owner MOMent Laundry.',
          title: 'Email Tidak Dikenali',
        );
        return;
      }

      // 2. Jika valid, kirim tautan reset kata sandi via Supabase Auth
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(keyIsLoggedIn, false);
      await _supabase.auth.resetPasswordForEmail(
        cleanEmail,
        redirectTo: 'momentlaundry://reset-password',
      );
      _lastResetRequestTime = DateTime.now();
      Get.back(); // Close dialog or page
      SnackbarHelper.success(
        'Tautan reset kata sandi telah dikirim ke $cleanEmail. Buka email di HP ini untuk langsung mengatur kata sandi baru.',
        title: 'Email Terkirim',
        duration: const Duration(seconds: 5),
      );
    } on AuthException catch (e) {
      SnackbarHelper.error(
        ErrorHelper.getHumanReadableMessage(e),
        title: 'Gagal Reset',
      );
    } catch (e) {
      SnackbarHelper.error(
        ErrorHelper.getHumanReadableMessage(e),
        title: 'Gagal',
      );
    } finally {
      isLoading.value = false;
    }
  }

  /// Ganti Password Admin Sendiri
  Future<bool> updateAdminPassword(String newPassword) async {
    if (newPassword.length < 6) {
      SnackbarHelper.warning(
        'Kata sandi baru minimal 6 karakter.',
        title: 'Kata Sandi Terlalu Pendek',
      );
      return false;
    }

    isLoading.value = true;
    try {
      await _supabase.auth.updateUser(UserAttributes(password: newPassword));
      SnackbarHelper.success('Kata sandi Owner berhasil diperbarui.');
      return true;
    } catch (e) {
      SnackbarHelper.error(
        ErrorHelper.getHumanReadableMessage(e),
        title: 'Gagal Memperbarui',
      );
      return false;
    } finally {
      isLoading.value = false;
    }
  }

  /// Cek keberadaan akun kasir di database (dengan fallback cache lokal saat offline)
  Future<void> checkCashierAccount() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.containsKey(keyHasCashierAccount)) {
        hasCashierAccount.value = prefs.getBool(keyHasCashierAccount) ?? false;
      }
    } catch (_) {}

    try {
      final res = await _supabase
          .from('users')
          .select('id')
          .eq('role', 'KASIR')
          .limit(1)
          .timeout(const Duration(seconds: 4));
      final exists = (res as List).isNotEmpty;
      hasCashierAccount.value = exists;
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool(keyHasCashierAccount, exists);
      } catch (_) {}
    } catch (_) {}
  }

  /// Cek apakah PIN otorisasi Owner sudah disetel di database / cache lokal
  Future<void> checkOwnerPinStatus() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final localPin = prefs.getString(keyOwnerPin);
      if (localPin != null && localPin.trim().isNotEmpty) {
        hasOwnerPin.value = true;
      }
    } catch (_) {}

    try {
      final session = _supabase.auth.currentSession;
      if (session == null) return;

      final data = await _supabase
          .from('users')
          .select('owner_pin')
          .eq('id', session.user.id)
          .maybeSingle()
          .timeout(const Duration(seconds: 4));

      if (data != null) {
        final rawPin = data['owner_pin']?.toString().trim() ?? '';
        hasOwnerPin.value = rawPin.isNotEmpty;
        try {
          final prefs = await SharedPreferences.getInstance();
          if (rawPin.isNotEmpty) {
            await prefs.setString(keyOwnerPin, rawPin);
          } else {
            await prefs.remove(keyOwnerPin);
          }
        } catch (_) {}
      }
    } catch (_) {}
  }

  /// Ganti Password / Buat Akun Kasir Bersama (Hanya Admin yang berhak)
  Future<bool> updateCashierPassword(
    String newPassword, {
    String cashierEmail = AppConfig.defaultCashierEmail,
  }) async {
    if (newPassword.length < 6) {
      SnackbarHelper.warning(
        'Kata sandi kasir minimal 6 karakter.',
        title: 'Kata Sandi Terlalu Pendek',
      );
      return false;
    }

    isLoading.value = true;
    try {
      final res = await _supabase.rpc('admin_ensure_cashier_account', params: {
        'cashier_email': cashierEmail,
        'cashier_password': newPassword,
        'cashier_name': 'Petugas Kasir',
      });

      if (res == true) {
        hasCashierAccount.value = true;
        try {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setBool(keyHasCashierAccount, true);
        } catch (_) {}
        SnackbarHelper.success(
          'Kata sandi akun kasir berhasil disimpan.',
          title: 'Akun Kasir Siap',
        );
        return true;
      }
      return false;
    } catch (e) {
      SnackbarHelper.error(
        ErrorHelper.getHumanReadableMessage(e),
        title: 'Gagal Memperbarui',
      );
      return false;
    } finally {
      isLoading.value = false;
    }
  }

  /// FR-Anti-Fraud: Verifikasi PIN Otorisasi 6 digit Owner untuk pembatalan pesanan oleh kasir
  Future<OwnerPinVerifyResult> verifyOwnerPinDetailed(String pin) async {
    if (pinLockoutRemainingSeconds > 0) {
      return OwnerPinVerifyResult.lockedOut;
    }

    final cleanPin = pin.trim();
    if (cleanPin.length != 6 || int.tryParse(cleanPin) == null) {
      return OwnerPinVerifyResult.invalid;
    }

    final pinHash = sha256.convert(utf8.encode(cleanPin)).toString();

    try {
      final res = await _supabase.rpc('verify_owner_pin_status', params: {
        'input_pin': cleanPin,
      }).timeout(const Duration(seconds: 4));

      if (res == 'VALID') {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(keyOwnerPin, pinHash);
        hasOwnerPin.value = true;
        resetPinAttemptGuard();
        return OwnerPinVerifyResult.valid;
      }

      if (res == 'NOT_SET') {
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove(keyOwnerPin);
        hasOwnerPin.value = false;
        return OwnerPinVerifyResult.notConfigured;
      }

      _recordFailedPinAttempt();
      return pinLockoutRemainingSeconds > 0
          ? OwnerPinVerifyResult.lockedOut
          : OwnerPinVerifyResult.invalid;
    } catch (_) {
      try {
        final prefs = await SharedPreferences.getInstance();
        final localPin = prefs.getString(keyOwnerPin);
        if (localPin == null || localPin.isEmpty) {
          // Tolak jika belum ada PIN yang pernah diverifikasi/disimpan oleh Owner
          return OwnerPinVerifyResult.offlineUnavailable;
        }
        // Bandingkan dengan hash SHA-256 (atau plain text jika ada legacy cache)
        if (pinHash == localPin || cleanPin == localPin) {
          resetPinAttemptGuard();
          return OwnerPinVerifyResult.valid;
        }
        _recordFailedPinAttempt();
        return pinLockoutRemainingSeconds > 0
            ? OwnerPinVerifyResult.lockedOut
            : OwnerPinVerifyResult.invalid;
      } catch (_) {
        return OwnerPinVerifyResult.offlineUnavailable;
      }
    }
  }

  /// Pesan kesalahan kontekstual untuk hasil verifikasi PIN Owner
  String getOwnerPinErrorMessage(OwnerPinVerifyResult result) {
    switch (result) {
      case OwnerPinVerifyResult.notConfigured:
        return 'PIN Otorisasi belum diatur oleh Owner. Atur PIN di menu Profil Owner.';
      case OwnerPinVerifyResult.offlineUnavailable:
        return 'Koneksi internet diperlukan untuk verifikasi PIN pertama kali.';
      case OwnerPinVerifyResult.lockedOut:
        return 'Terlalu banyak percobaan salah. Coba lagi dalam $pinLockoutRemainingSeconds detik.';
      case OwnerPinVerifyResult.invalid:
        return 'PIN Otorisasi Owner salah. Hubungi Owner.';
      case OwnerPinVerifyResult.valid:
        return '';
    }
  }

  /// Wrapper boolean untuk kompatibilitas pemanggil sederhana
  Future<bool> verifyOwnerPin(String pin) async {
    return (await verifyOwnerPinDetailed(pin)) == OwnerPinVerifyResult.valid;
  }

  /// FR-Anti-Fraud: Ubah PIN Otorisasi 6 digit Owner (Hanya Admin yang berhak)
  Future<bool> updateOwnerPin(String newPin) async {
    final cleanPin = newPin.trim();
    if (cleanPin.length != 6 || int.tryParse(cleanPin) == null) {
      SnackbarHelper.warning(
        'PIN harus berupa 6 digit angka.',
        title: 'PIN Tidak Valid',
      );
      return false;
    }

    final pinHash = sha256.convert(utf8.encode(cleanPin)).toString();

    isLoading.value = true;
    try {
      final res = await _supabase.rpc('update_owner_pin', params: {
        'new_pin': cleanPin,
      }).timeout(const Duration(seconds: 4));

      if (res == true) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(keyOwnerPin, pinHash);
        hasOwnerPin.value = true;
        resetPinAttemptGuard();

        SnackbarHelper.success(
          'PIN otorisasi Owner berhasil disimpan.',
          title: 'PIN Diperbarui',
        );
        return true;
      }
      return false;
    } catch (e) {
      SnackbarHelper.error(
        ErrorHelper.getHumanReadableMessage(e),
        title: 'Gagal Memperbarui PIN',
      );
      return false;
    } finally {
      isLoading.value = false;
    }
  }

  /// Logout
  Future<void> logout() async {
    await _supabase.auth.signOut();
    currentUser.value = null;
    hasCashierAccount.value = false;
    hasOwnerPin.value = false;
    _profileSyncedFromServer = false;
    resetPinAttemptGuard();
    await clearCachedUserProfile();

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(keyIsLoggedIn, false);
      await prefs.remove(keyHasCashierAccount);
      final isRemembered = prefs.getBool(keyRememberMe) ?? false;
      rememberMe.value = isRemembered;

      if (isRemembered) {
        emailController.text = prefs.getString(keySavedEmail) ?? '';
        passwordController.text = prefs.getString(keySavedPassword) ?? '';
      } else {
        emailController.clear();
        passwordController.clear();
      }
    } catch (_) {
      emailController.clear();
      passwordController.clear();
    }

    Get.offAllNamed(AppRoutes.login);
  }

  @override
  void onClose() {
    emailController.dispose();
    passwordController.dispose();
    nameController.dispose();
    super.onClose();
  }
}
