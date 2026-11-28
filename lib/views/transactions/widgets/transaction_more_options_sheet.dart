import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/constants/app_colors.dart';
import '../../../models/transaction_model.dart';

/// Modal bottom sheet untuk opsi kelola dan penyesuaian transaksi.
/// Menggantikan PopupMenuButton lama menjadi antarmuka yang ramah jempol (Thumb Zone)
/// dan memisahkan aksi destruktif (Batalkan) agar aman dari salah pencet.
class TransactionMoreOptionsSheet {
  static Future<String?> show(BuildContext context, TransactionModel tx) async {
    return await Get.bottomSheet<String>(
      Container(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Top Drag Handle
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),

              // Sheet Header
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Kelola Pesanan',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          'Nota: ${tx.invoiceNumber}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Get.back(),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              // 1. Ubah Metode Pembayaran (Hanya jika transaksi sudah berstatus LUNAS)
              if (tx.isPaid) ...[
                _buildActionTile(
                  icon: Icons.payment_rounded,
                  iconColor: AppColors.primary,
                  title: 'Ubah Metode Pembayaran',
                  onTap: () => Get.back(result: 'change_payment'),
                ),
                const SizedBox(height: 10),
              ],

              // 2. Kembalikan ke Diproses (Hanya jika transaksi berstatus SIAP AMBIL)
              if (tx.isReadyForPickup) ...[
                _buildActionTile(
                  icon: Icons.replay_rounded,
                  iconColor: AppColors.warningDark,
                  title: 'Kembalikan ke Diproses',
                  onTap: () => Get.back(result: 'rollback'),
                ),
                const SizedBox(height: 10),
              ],

              if (tx.isPaid || tx.isReadyForPickup)
                const Divider(color: AppColors.border, height: 20),

              // 3. Batalkan Pesanan (Aksi Destruktif yang diamankan)
              _buildActionTile(
                icon: Icons.cancel_outlined,
                iconColor: AppColors.dangerDark,
                title: 'Batalkan Pesanan',
                isDestructive: true,
                onTap: () => Get.back(result: 'cancel'),
              ),
            ],
          ),
        ),
      ),
      isScrollControlled: true,
    );
  }

  static Widget _buildActionTile({
    required IconData icon,
    required Color iconColor,
    required String title,
    String? subtitle,
    required VoidCallback onTap,
    bool isDestructive = false,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: isDestructive
                ? AppColors.dangerContainer.withAlpha(80)
                : AppColors.background,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isDestructive ? AppColors.dangerBorder : AppColors.border,
            ),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                color: isDestructive ? AppColors.danger : AppColors.navyDark,
                size: 22,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: subtitle != null && subtitle.isNotEmpty
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: isDestructive
                                  ? AppColors.dangerDark
                                  : AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            subtitle,
                            style: TextStyle(
                              fontSize: 11,
                              color: isDestructive
                                  ? AppColors.dangerDark.withAlpha(200)
                                  : AppColors.textSecondary,
                              height: 1.3,
                            ),
                          ),
                        ],
                      )
                    : Text(
                        title,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: isDestructive
                              ? AppColors.dangerDark
                              : AppColors.textPrimary,
                        ),
                      ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: isDestructive ? AppColors.dangerDark : AppColors.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
