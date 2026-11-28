import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../controllers/pos_controller.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/currency_helper.dart';

class PosStickyBottomBar extends StatelessWidget {
  final PosController posController;

  const PosStickyBottomBar({
    super.key,
    required this.posController,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: const Border(
          top: BorderSide(color: AppColors.border, width: 1),
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Total Price Preview
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Total Tagihan',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Obx(
                    () => Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            CurrencyHelper.formatRupiah(posController.totalAmount),
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.4,
                              color: AppColors.primaryDark,
                            ),
                          ),
                        ),
                        Builder(
                          builder: (context) {
                            final hasItems = posController.orderItems.isNotEmpty;
                            final allItemsHaveQty = posController.orderItems
                                .every((i) => i.quantity.value > 0);

                            return Text(
                              hasItems && !allItemsHaveQty
                                  ? 'Kuantitas belum diisi'
                                  : '${posController.orderItems.length} Layanan Dipilih',
                              style: TextStyle(
                                fontSize: 11,
                                color: hasItems && !allItemsHaveQty
                                    ? AppColors.warningDark
                                    : AppColors.textMuted,
                                fontWeight: hasItems && !allItemsHaveQty
                                    ? FontWeight.w700
                                    : FontWeight.normal,
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 14),

            // Submit Button
            Expanded(
              flex: 2,
              child: Obx(
                () {
                  final hasItems = posController.orderItems.isNotEmpty;
                  final allItemsHaveQty = posController.orderItems
                      .every((item) => item.quantity.value > 0);
                  final hasCustomer =
                      posController.selectedCustomer.value != null;
                  final isPaid = posController.paymentStatus.value == 'LUNAS';
                  final hasPaymentMethod = !isPaid ||
                      (posController.selectedPaymentMethod.value != null &&
                          posController
                              .selectedPaymentMethod.value!.trim().isNotEmpty);
                  final canSubmit = hasItems &&
                      allItemsHaveQty &&
                      hasCustomer &&
                      hasPaymentMethod &&
                      !posController.isSubmitting.value;

                  return ElevatedButton(
                    onPressed: posController.isSubmitting.value
                        ? null
                        : () {
                            posController.submitTransaction();
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor:
                          canSubmit ? AppColors.primary : AppColors.border,
                      foregroundColor:
                          canSubmit ? Colors.white : AppColors.textSecondary,
                      elevation: canSubmit ? 2 : 0,
                      minimumSize: const Size(0, 50),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: posController.isSubmitting.value
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text(
                            'Simpan Transaksi',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
