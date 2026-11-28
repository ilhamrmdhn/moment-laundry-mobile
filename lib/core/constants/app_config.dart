/// Konfigurasi Branding Aplikasi Terpusat (White-label & Reusable)
/// 
/// Ketika Anda ingin menggunakan project ini untuk klien / brand laundry lain:
/// 1. Cukup ubah nilai [appName], [appAddress], dsb. di berkas ini.
/// 2. Ganti berkas gambar di [appIconAsset] (`assets/icons/icon_app.png`).
/// 3. Jalankan `dart run flutter_launcher_icons` di terminal untuk men-generate icon launcher HP.
class AppConfig {
  /// Nama Resmi Aplikasi / Brand Laundry
  static const String appName = 'MOMent Laundry';

  /// Alamat Fisik Outlet (ditampilkan di struk thermal)
  static const String appAddress =
      'Jl. STT Telkom No.3, Sukapura\nDayeuhkolot - Bandung 40287';

  /// Akun Kasir Outlet Default
  static const String defaultCashierEmail = 'kasir@momentlaundry.com';

  /// Lokasi Aset Ikon / Logo Aplikasi
  static const String appIconAsset = 'assets/icons/icon_app.png';

  /// Lokasi Aset Ilustrasi Maskot Halaman Login
  static const String loginMascotAsset = 'assets/images/login_mascot.png';

  /// Versi Aplikasi
  static const String appVersion = 'v1.0.0';

  /// Informasi Hak Cipta
  static const String copyright =
      '© 2026 MOMent Laundry. Seluruh hak cipta dilindungi.';
}
