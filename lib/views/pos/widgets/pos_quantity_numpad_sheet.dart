import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../controllers/pos_controller.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/currency_helper.dart';

class PosQuantityNumpadSheet {
  static void show(PosOrderItem item) {
    final initialStr = item.formattedQuantity;
    final inputString = initialStr.obs;
    final isFirstInput = true.obs;

    void onDigitPress(String digit) {
      if (isFirstInput.value) {
        if (digit == '.') {
          if (!item.allowsDecimal) return;
          inputString.value = '0.';
        } else {
          inputString.value = digit;
        }
        isFirstInput.value = false;
        return;
      }

      if (inputString.value == '0' && digit != '.') {
        inputString.value = digit;
        return;
      }

      if (digit == '.') {
        if (!item.allowsDecimal || inputString.value.contains('.')) return;
      }

      if (inputString.value.length < 6) {
        inputString.value += digit;
      }
    }

    void onBackspace() {
      if (isFirstInput.value) {
        inputString.value = '0';
        isFirstInput.value = true;
        return;
      }

      if (inputString.value.length > 1) {
        inputString.value =
            inputString.value.substring(0, inputString.value.length - 1);
      } else {
        inputString.value = '0';
        isFirstInput.value = true;
      }
    }

    Get.bottomSheet(
      Container(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.service.name,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        'Tarif: ${CurrencyHelper.formatRupiah(item.service.price)} / ${item.unitLabel.toLowerCase()}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.successDark,
                          fontWeight: FontWeight.w600,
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
            const SizedBox(height: 10),
            Obx(() {
              final parsedVal = double.tryParse(inputString.value) ?? 0.0;
              final rawSubtotal = parsedVal * item.service.price;
              final subtotal = rawSubtotal <= 0
                  ? 0
                  : (rawSubtotal / 500).round() * 500;

              return Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Estimasi Subtotal',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.textMuted,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          CurrencyHelper.formatRupiah(subtotal),
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primaryDark,
                          ),
                        ),
                      ],
                    ),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          inputString.value,
                          style: const TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.w900,
                            color: AppColors.textPrimary,
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          item.unitLabel.toLowerCase(),
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            }),
            const SizedBox(height: 14),
            Column(
              children: [
                Row(
                  children: [
                    _buildKey('1', () => onDigitPress('1')),
                    const SizedBox(width: 8),
                    _buildKey('2', () => onDigitPress('2')),
                    const SizedBox(width: 8),
                    _buildKey('3', () => onDigitPress('3')),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _buildKey('4', () => onDigitPress('4')),
                    const SizedBox(width: 8),
                    _buildKey('5', () => onDigitPress('5')),
                    const SizedBox(width: 8),
                    _buildKey('6', () => onDigitPress('6')),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _buildKey('7', () => onDigitPress('7')),
                    const SizedBox(width: 8),
                    _buildKey('8', () => onDigitPress('8')),
                    const SizedBox(width: 8),
                    _buildKey('9', () => onDigitPress('9')),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    item.allowsDecimal
                        ? _buildKey('.', () => onDigitPress('.'))
                        : _buildKey('C', () {
                            inputString.value = '0';
                            isFirstInput.value = true;
                          }),
                    const SizedBox(width: 8),
                    _buildKey('0', () => onDigitPress('0')),
                    const SizedBox(width: 8),
                    _buildKey('⌫', onBackspace, icon: Icons.backspace_outlined),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () {
                final val = double.tryParse(inputString.value);
                if (val != null && val > 0) {
                  item.setQuantity(val);
                }
                Get.back();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 50),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                elevation: 1,
              ),
              child: const Text(
                'Terapkan Kuantitas',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
      isScrollControlled: true,
    );
  }

  static Widget _buildKey(
    String label,
    VoidCallback onTap, {
    IconData? icon,
  }) {
    return Expanded(
      child: Material(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: icon != null
                ? Icon(icon, size: 20, color: AppColors.textPrimary)
                : Text(
                    label,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
