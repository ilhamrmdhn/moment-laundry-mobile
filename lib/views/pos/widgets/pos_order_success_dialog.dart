import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../controllers/main_navigation_controller.dart';
import '../../../controllers/pos_controller.dart';
import '../../../controllers/printer_controller.dart';
import '../../../controllers/transaction_controller.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_icons.dart';
import '../../../core/utils/currency_helper.dart';
import '../../../models/transaction_model.dart';
import '../../../routes/app_routes.dart';

class PosOrderSuccessDialog {
  static void show(TransactionModel tx, {bool isOffline = false}) {
    final offlineMode = isOffline || tx.isOffline;

    void onFinish() {
      if (Get.isRegistered<TransactionController>()) {
        final txCtrl = Get.find<TransactionController>();
        txCtrl.fetchTodayStats();
        txCtrl.fetchTransactions();
      }
      if (Get.isRegistered<MainNavigationController>()) {
        Get.find<MainNavigationController>().changePage(0);
      }
      Get.until((route) =>
          route.settings.name == AppRoutes.home || route.isFirst);
    }

    Get.bottomSheet(
      _PosOrderSuccessSheet(
        tx: tx,
        offlineMode: offlineMode,
        onFinish: onFinish,
      ),
      isDismissible: false,
      enableDrag: false,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
    );
  }
}

class _PosOrderSuccessSheet extends StatelessWidget {
  final TransactionModel tx;
  final bool offlineMode;
  final VoidCallback onFinish;

  const _PosOrderSuccessSheet({
    required this.tx,
    required this.offlineMode,
    required this.onFinish,
  });

  @override
  Widget build(BuildContext context) {
    final customerName = tx.customer?.name ?? 'Pelanggan Umum';

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        20,
        20,
        MediaQuery.of(context).padding.bottom + 20,
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header: Status & Close Button
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            offlineMode
                                ? Icons.cloud_off_rounded
                                : Icons.check_circle_rounded,
                            size: 20,
                            color: offlineMode
                                ? AppColors.warningDark
                                : AppColors.success,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            offlineMode
                                ? 'Transaksi Offline Tersimpan'
                                : 'Transaksi Berhasil',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.3,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        tx.invoiceNumber,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(
                    Icons.close_rounded,
                    size: 22,
                    color: AppColors.textSecondary,
                  ),
                  onPressed: onFinish,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Minimalist Receipt Summary Card
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Total Pembayaran',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            CurrencyHelper.formatRupiah(tx.totalAmount),
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.5,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: tx.paymentStatusBgColor,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: tx.isPaid
                                ? AppColors.successBorder
                                : AppColors.dangerBorder,
                            width: 1,
                          ),
                        ),
                        child: Text(
                          tx.isPaid ? 'LUNAS' : 'BELUM BAYAR',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.3,
                            color: tx.isPaid
                                ? AppColors.successDark
                                : AppColors.dangerDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 10),
                    child: Divider(height: 1),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Pelanggan',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      Text(
                        customerName,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            if (offlineMode) ...[
              const SizedBox(height: 12),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                decoration: BoxDecoration(
                  color: AppColors.warningContainer.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppColors.warningBorder.withValues(alpha: 0.6),
                  ),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.wifi_off_rounded,
                      size: 15,
                      color: AppColors.warningDark,
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Tersimpan di HP & otomatis sinkron saat online.',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                          color: AppColors.warningDark,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 18),

            // Quick Actions: Cetak Struk & Kirim WA
            if (!offlineMode) ...[
              Row(
                children: [
                  Expanded(
                    child: Obx(() {
                      final printerController = Get.find<PrinterController>();
                      final isPrinting = printerController.isPrinting.value;

                      return OutlinedButton.icon(
                        onPressed: isPrinting
                            ? null
                            : () => printerController.printReceipt(tx),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          side: const BorderSide(color: AppColors.border),
                          backgroundColor: AppColors.background,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: isPrinting
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.primary,
                                ),
                              )
                            : const Icon(Icons.print_rounded, size: 18),
                        label: Text(
                          isPrinting ? 'Mencetak...' : 'Cetak Struk',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => PosController.sendWhatsAppReceipt(tx),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.successDark,
                        side: const BorderSide(color: AppColors.border),
                        backgroundColor: AppColors.background,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: AppIcons.icon(
                        AppIcons.whatsapp,
                        size: 18,
                        color: AppColors.successDark,
                      ),
                      label: const Text(
                        'Kirim WA',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ] else ...[
              Obx(() {
                final printerController = Get.find<PrinterController>();
                final isPrinting = printerController.isPrinting.value;

                return OutlinedButton.icon(
                  onPressed: isPrinting
                      ? null
                      : () => printerController.printReceipt(tx),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    side: const BorderSide(color: AppColors.border),
                    backgroundColor: AppColors.background,
                    minimumSize: const Size(double.infinity, 48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: isPrinting
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.primary,
                          ),
                        )
                      : const Icon(Icons.print_rounded, size: 18),
                  label: Text(
                    isPrinting ? 'Mencetak...' : 'Cetak Struk Bluetooth',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                );
              }),
            ],
            const SizedBox(height: 12),

            // Primary Full-Width CTA
            ElevatedButton(
              onPressed: onFinish,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                elevation: 0,
                minimumSize: const Size(double.infinity, 48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'Selesai',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.1,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
