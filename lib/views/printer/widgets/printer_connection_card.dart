import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../controllers/printer_controller.dart';
import '../../../core/constants/app_colors.dart';

class PrinterConnectionCard extends StatelessWidget {
  final PrinterController controller;

  const PrinterConnectionCard({
    super.key,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final isConnected = controller.isConnected.value;
      final isConnecting = controller.isConnecting.value;
      final deviceName = controller.connectedDeviceName.value;
      final deviceMac = controller.connectedDeviceMac.value;

      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isConnected
                ? AppColors.success.withValues(alpha: 0.4)
                : (isConnecting
                    ? AppColors.primary.withValues(alpha: 0.4)
                    : AppColors.border),
            width: (isConnected || isConnecting) ? 1.5 : 1,
          ),
          boxShadow: AppColors.cardShadow,
        ),
        child: Column(
          children: [
            Row(
              children: [
                isConnecting
                    ? const SizedBox(
                        width: 28,
                        height: 28,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: AppColors.primary,
                        ),
                      )
                    : Icon(
                        Icons.print_rounded,
                        size: 30,
                        color: isConnected
                            ? AppColors.success
                            : AppColors.textMuted,
                      ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isConnecting
                            ? 'Menghubungkan Printer...'
                            : (isConnected
                                ? (deviceName.isNotEmpty
                                    ? deviceName
                                    : 'Printer Terhubung')
                                : 'Printer Belum Terhubung'),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        isConnecting
                            ? 'Sedang menyambungkan ke Bluetooth...'
                            : (isConnected && deviceMac.isNotEmpty
                                ? 'MAC: $deviceMac'
                                : 'Sambungkan printer Bluetooth kasir Anda'),
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: isConnecting
                        ? AppColors.primaryContainer
                        : (isConnected
                            ? AppColors.successContainer
                            : const Color(0xFFF1F5F9)),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    isConnecting
                        ? 'PROSES'
                        : (isConnected ? 'AKTIF' : 'OFFLINE'),
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: isConnecting
                          ? AppColors.primary
                          : (isConnected
                              ? AppColors.success
                              : AppColors.textMuted),
                    ),
                  ),
                ),
              ],
            ),
            if (isConnected) ...[
              const SizedBox(height: 14),
              const Divider(height: 1),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => controller.disconnect(),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.danger,
                    side: const BorderSide(color: AppColors.danger),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.link_off_rounded, size: 18),
                  label: const Text(
                    'Putuskan Sambungan',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ],
        ),
      );
    });
  }
}
