import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../controllers/pos_controller.dart';
import '../../../controllers/printer_controller.dart';
import '../../../controllers/transaction_controller.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_icons.dart';
import '../../../models/transaction_model.dart';
import 'order_status_dialogs.dart';
import 'payment_method_picker_sheet.dart';
import 'transaction_status_badges.dart';

class TransactionActionButtons extends StatelessWidget {
  final Rx<TransactionModel> tx;
  final TransactionController? txController;

  const TransactionActionButtons({
    super.key,
    required this.tx,
    this.txController,
  });

  TransactionController get _effectiveController =>
      txController ?? Get.find<TransactionController>();

  void _printReceipt(TransactionModel tx) {
    final printerController = Get.find<PrinterController>();
    printerController.printReceipt(tx);
  }

  void _showWhatsAppFormatPicker(TransactionModel liveTx) {
    final isReady = liveTx.isReadyForPickup;

    Get.bottomSheet(
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Pilih Format Pesan WhatsApp',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            if (isReady) ...[
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.successContainer,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.notifications_active_rounded,
                    color: AppColors.success,
                    size: 22,
                  ),
                ),
                title: const Text(
                  'Kirim Pengingat Siap Ambil',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                ),
                subtitle: const Text(
                  'Kabar bahwa cucian sudah selesai & siap diambil',
                  style: TextStyle(fontSize: 12),
                ),
                onTap: () {
                  Get.back();
                  PosController.sendWhatsAppPickupReminder(liveTx);
                },
              ),
              const Divider(),
            ],
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.primaryContainer,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.receipt_long_rounded,
                  color: AppColors.primary,
                  size: 22,
                ),
              ),
              title: const Text(
                'Kirim Nota Lengkap (Invoice)',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
              subtitle: const Text(
                'Nota transaksi awal beserta rincian & S&K',
                style: TextStyle(fontSize: 12),
              ),
              onTap: () {
                Get.back();
                PosController.sendWhatsAppReceipt(liveTx, forceReceipt: true);
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = _effectiveController;

    return Obx(() {
      final liveTx = tx.value;

      if (liveTx.isCancelled) {
        return const SizedBox.shrink();
      }

      final printerController = Get.find<PrinterController>();
      final isPrinting = printerController.isPrinting.value;

      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(
            top: BorderSide(color: AppColors.border),
          ),
        ),
        child: Row(
          children: [
            // Tool 1: Cetak Struk (Square 48x48)
            Tooltip(
              message: 'Cetak Struk Thermal',
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: isPrinting ? null : () => _printReceipt(liveTx),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: AppColors.primaryContainer.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppColors.primary.withValues(alpha: 0.3),
                        width: 1.5,
                      ),
                    ),
                    child: Center(
                      child: isPrinting
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.primary,
                              ),
                            )
                          : const Icon(
                              Icons.print_rounded,
                              color: AppColors.primary,
                              size: 22,
                            ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),

            // Tool 2: WhatsApp Share (Square 48x48)
            Tooltip(
              message: liveTx.isReadyForPickup
                  ? 'Kirim Pengingat Siap Ambil'
                  : 'Kirim Nota WhatsApp',
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () => PosController.sendWhatsAppReceipt(liveTx),
                  onLongPress: () => _showWhatsAppFormatPicker(liveTx),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: AppColors.successContainer.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppColors.success.withValues(alpha: 0.35),
                        width: 1.5,
                      ),
                    ),
                    child: Center(
                      child: AppIcons.icon(
                        AppIcons.whatsapp,
                        size: 22,
                        color: AppColors.success,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),

            // Tool 3: Primary Workflow Action Button (Expanded)
            Expanded(
              child: _buildFlowActionButton(context, controller, liveTx),
            ),
          ],
        ),
      );
    });
  }

  Widget _buildFlowActionButton(
    BuildContext context,
    TransactionController controller,
    TransactionModel currentTx,
  ) {
    final status = currentTx.orderStatusDisplayName;
    final isPaid = currentTx.isPaid;

    // Terminal State: SELESAI
    if (status == 'SELESAI') {
      return Container(
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: AppColors.successContainer,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.success.withValues(alpha: 0.3)),
        ),
        alignment: Alignment.center,
        child: const Text(
          'Pesanan Selesai',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: AppColors.successDark,
          ),
        ),
      );
    }

    // Step 1: ANTREAN -> DIPROSES
    if (status == 'ANTREAN') {
      return ElevatedButton(
        onPressed: () => applyOptimisticTxUpdate(
          tx: tx,
          txController: controller,
          optimistic: currentTx.copyWith(orderStatus: 'DIPROSES'),
          execute: () => controller.updateOrderStatus(currentTx.id, 'DIPROSES'),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          minimumSize: const Size(0, 48),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          elevation: 0,
        ),
        child: const Text(
          'Mulai Proses Cuci',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
        ),
      );
    }

    // Step 2: DIPROSES -> SIAP AMBIL
    if (status == 'DIPROSES') {
      return ElevatedButton(
        onPressed: () => applyOptimisticTxUpdate(
          tx: tx,
          txController: controller,
          optimistic: currentTx.copyWith(orderStatus: 'SIAP AMBIL'),
          execute: () =>
              controller.updateOrderStatus(currentTx.id, 'SIAP AMBIL'),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.purpleDark,
          foregroundColor: Colors.white,
          minimumSize: const Size(0, 48),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          elevation: 0,
        ),
        child: const Text(
          'Tandai Siap Ambil',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
        ),
      );
    }

    // Step 3: SIAP AMBIL -> SELESAI
    // Kasus A: Sudah Lunas -> Konfirmasi aman serahkan cucian
    if (isPaid) {
      return ElevatedButton(
        onPressed: () async {
          final confirm = await OrderStatusDialogs.confirmCompleteOrder(
            context,
            currentTx,
          );
          if (!confirm) return;

          await applyOptimisticTxUpdate(
            tx: tx,
            txController: controller,
            optimistic: currentTx.copyWith(orderStatus: 'SELESAI'),
            execute: () => controller.updateOrderStatus(currentTx.id, 'SELESAI'),
          );
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.success,
          foregroundColor: Colors.white,
          minimumSize: const Size(0, 48),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          elevation: 0,
        ),
        child: const Text(
          'Serahkan Cucian',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
        ),
      );
    }

    // Kasus B: Belum Lunas -> Terima Bayar & Selesaikan (1-Step Atomic)
    return ElevatedButton(
      onPressed: () async {
        final chosen = await PaymentMethodPickerSheet.show();
        if (chosen == null) return;

        await applyOptimisticTxUpdate(
          tx: tx,
          txController: controller,
          optimistic: currentTx.copyWith(
            orderStatus: 'SELESAI',
            paymentStatus: 'LUNAS',
            paymentMethod: chosen,
          ),
          execute: () => controller.completeAndPayOrder(
            currentTx.id,
            paymentMethod: chosen,
          ),
        );
      },
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.success,
        foregroundColor: Colors.white,
        minimumSize: const Size(0, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        elevation: 0,
      ),
      child: const Text(
        'Bayar & Serahkan',
        style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
      ),
    );
  }
}
