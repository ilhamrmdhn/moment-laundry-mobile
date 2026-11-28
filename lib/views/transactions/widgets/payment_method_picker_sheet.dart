import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../controllers/payment_method_controller.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/snackbar_helper.dart';

class PaymentMethodPickerSheet {
  static Future<String?> show() async {
    final pmController = Get.find<PaymentMethodController>();

    if (pmController.isLoading.value || pmController.paymentMethods.isEmpty) {
      await pmController.fetchPaymentMethods();
    }

    final activeMethods = pmController.activePaymentMethods;
    if (activeMethods.isEmpty) {
      SnackbarHelper.warning(
        'Tidak ada metode pembayaran aktif yang tersedia.',
        title: 'Metode Pembayaran Kosong',
      );
      return null;
    }

    String? selectedMethod;

    return await Get.bottomSheet<String>(
      StatefulBuilder(
        builder: (context, setState) => Container(
          padding: const EdgeInsets.all(20),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Expanded(
                      child: Text(
                        'Pilih Metode Pembayaran',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => Get.back(),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                const Text(
                  'Pilih metode pembayaran lalu tekan Konfirmasi untuk melunasi tagihan.',
                  style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 16),
                Flexible(
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: activeMethods.map((m) {
                        final isCash = m.isCash;
                        final isSelected = selectedMethod == m.name;
                        return Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          child: ListTile(
                            onTap: () => setState(() => selectedMethod = m.name),
                            tileColor: isSelected
                                ? AppColors.primaryContainer.withValues(alpha: 0.45)
                                : AppColors.surface,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                              side: BorderSide(
                                color: isSelected
                                    ? AppColors.primary
                                    : AppColors.border,
                                width: isSelected ? 1.5 : 1,
                              ),
                            ),
                            leading: Icon(
                              isCash
                                  ? Icons.payments_outlined
                                  : Icons.qr_code_2_rounded,
                              color: isCash
                                  ? AppColors.success
                                  : AppColors.primary,
                              size: 22,
                            ),
                            title: Text(
                              m.name,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            subtitle: m.description != null &&
                                    m.description!.isNotEmpty
                                ? Text(m.description!,
                                    style: const TextStyle(fontSize: 11))
                                : null,
                            trailing: Icon(
                              isSelected
                                  ? Icons.check_circle_rounded
                                  : Icons.radio_button_unchecked_rounded,
                              color: isSelected
                                  ? AppColors.primary
                                  : AppColors.textMuted,
                              size: 22,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      flex: 1,
                      child: OutlinedButton(
                        onPressed: () => Get.back(),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          side: const BorderSide(color: AppColors.border),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          'Batal',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton(
                        onPressed: selectedMethod == null
                            ? null
                            : () => Get.back(result: selectedMethod),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(
                          selectedMethod == null
                              ? 'Konfirmasi Pembayaran'
                              : 'Konfirmasi ($selectedMethod)',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
      isScrollControlled: true,
    );
  }
}
