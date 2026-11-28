import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/auth_controller.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_config.dart';
import '../../core/constants/app_icons.dart';
import '../../routes/app_routes.dart';
import 'widgets/account_management_sheet.dart';

class ProfileView extends StatelessWidget {
  const ProfileView({super.key});

  @override
  Widget build(BuildContext context) {
    final authController = Get.find<AuthController>();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Profil & Pengaturan'),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () => authController.refreshSessionProfile(force: true),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // User Info Card
              Obx(() {
                final user = authController.currentUser.value;
                final email = authController.currentUserEmail;
                final isAdmin = authController.isAdmin;
                final displayName = user?.fullName.isNotEmpty == true
                    ? user!.fullName
                    : (isAdmin ? 'Owner' : 'Petugas Kasir');

                return Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border),
                    boxShadow: AppColors.cardShadow,
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 24,
                        backgroundColor:
                            isAdmin ? AppColors.primary : AppColors.navyDark,
                        child: Text(
                          _getInitials(displayName),
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              displayName,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary,
                                letterSpacing: -0.2,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              email.isNotEmpty
                                  ? email
                                  : (isAdmin
                                      ? 'owner@momentlaundry.com'
                                      : AppConfig.defaultCashierEmail),
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.textSecondary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 7, vertical: 2),
                              decoration: BoxDecoration(
                                color: isAdmin
                                    ? AppColors.primaryContainer
                                    : AppColors.successContainer,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                isAdmin ? 'OWNER' : 'KASIR',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.3,
                                  color: isAdmin
                                      ? AppColors.primary
                                      : AppColors.successDark,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }),

              // Menu Khusus Admin (Disembunyikan 100% dari Kasir)
              Obx(() {
                final isAdmin = authController.isAdmin;
                if (!isAdmin) return const SizedBox.shrink();

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 24),
                    const Text(
                      'Data Master & Keuangan',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.border),
                        boxShadow: AppColors.cardShadow,
                      ),
                      child: Column(
                        children: [
                          _buildSettingsTile(
                            assetIcon: AppIcons.iron,
                            title: 'Manajemen Layanan & Tarif',
                            onTap: () => Get.toNamed(AppRoutes.services),
                          ),
                          const Divider(height: 1),
                          _buildSettingsTile(
                            assetIcon: AppIcons.moneyBag,
                            title: 'Metode Pembayaran',
                            onTap: () => Get.toNamed(AppRoutes.paymentMethods),
                          ),
                          const Divider(height: 1),
                          _buildSettingsTile(
                            assetIcon: AppIcons.reports,
                            title: 'Laporan Keuangan & Arus Kas',
                            onTap: () => Get.toNamed(AppRoutes.reports),
                          ),
                          const Divider(height: 1),
                          _buildSettingsTile(
                            icon: Icons.receipt_long_rounded,
                            title: 'Catatan & Ketentuan Nota',
                            onTap: () => Get.toNamed(AppRoutes.receiptSettings),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              }),

              const SizedBox(height: 24),

              // Sistem & Pengaturan (Bisa Diakses Admin & Kasir)
              const Text(
                'Sistem & Pengaturan',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 10),

              Container(
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                  boxShadow: AppColors.cardShadow,
                ),
                child: Column(
                  children: [
                    _buildSettingsTile(
                      icon: Icons.print_rounded,
                      title: 'Pengaturan Printer Thermal',
                      onTap: () => Get.toNamed(AppRoutes.printerSettings),
                    ),
                    Obx(() {
                      if (!authController.isAdmin) {
                        return const SizedBox.shrink();
                      }
                      return Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Divider(height: 1),
                          _buildSettingsTile(
                            icon: Icons.manage_accounts_rounded,
                            title: 'Kelola Akun & Kata Sandi',
                            onTap: () => AccountManagementSheet.show(
                                context, authController),
                          ),
                        ],
                      );
                    }),
                    const Divider(height: 1),
                    _buildSettingsTile(
                      icon: Icons.info_outline_rounded,
                      title: 'Tentang Kami',
                      trailingText: AppConfig.appVersion,
                      onTap: () => Get.toNamed(AppRoutes.aboutApp),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Keluar dari Akun (Seragam ukuran & bentuknya)
              Container(
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: AppColors.dangerBorder.withValues(alpha: 0.6),
                  ),
                ),
                child: _buildSettingsTile(
                  icon: Icons.logout_rounded,
                  iconColor: AppColors.danger,
                  title: 'Keluar dari Akun',
                  titleColor: AppColors.danger,
                  onTap: () =>
                      _showLogoutConfirmDialog(context, authController),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
        ),
      ),
    );
  }

  static String _getInitials(String name) {
    if (name.trim().isEmpty) return 'U';
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return parts[0].substring(0, parts[0].length >= 2 ? 2 : 1).toUpperCase();
  }

  Widget _buildSettingsTile({
    IconData? icon,
    String? assetIcon,
    Color? iconColor,
    required String title,
    Color? titleColor,
    String? trailingText,
    required VoidCallback onTap,
  }) {
    final effectiveColor = iconColor ?? AppColors.primary;

    return ListTile(
      dense: true,
      visualDensity: const VisualDensity(horizontal: 0, vertical: -1),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      leading: SizedBox(
        width: 24,
        height: 24,
        child: Center(
          child: assetIcon != null
              ? AppIcons.icon(assetIcon, size: 21, color: effectiveColor)
              : Icon(icon, color: effectiveColor, size: 21),
        ),
      ),
      title: Text(
        title,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: titleColor ?? AppColors.textPrimary,
        ),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (trailingText != null) ...[
            Text(
              trailingText,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(width: 4),
          ],
          Icon(
            Icons.chevron_right_rounded,
            size: 20,
            color: titleColor ?? AppColors.textMuted,
          ),
        ],
      ),
      onTap: onTap,
    );
  }

  void _showLogoutConfirmDialog(
      BuildContext context, AuthController authController) {
    Get.dialog(
      Dialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        child: Padding(
          padding: const EdgeInsets.all(22.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Keluar dari Akun?',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Sesi Anda akan berakhir. Anda perlu masuk kembali menggunakan email dan kata sandi untuk mengakses kasir.',
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 22),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Get.back(),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        side: const BorderSide(color: AppColors.border),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'Batal',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        Get.back();
                        authController.logout();
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.danger,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 0,
                      ),
                      child: const Text(
                        'Ya, Keluar',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
