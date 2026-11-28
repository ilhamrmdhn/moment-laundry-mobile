import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../controllers/printer_controller.dart';
import '../../../core/constants/app_colors.dart';

class PrinterPaperSelector extends StatelessWidget {
  final PrinterController controller;

  const PrinterPaperSelector({
    super.key,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Ukuran Kertas Printer',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 10),
        Obx(() {
          final currentSize = controller.paperSize.value;

          return Row(
            children: [
              // 58 mm
              Expanded(
                child: InkWell(
                  onTap: () => controller.setPaperSize('58'),
                  borderRadius: BorderRadius.circular(14),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: currentSize == '58'
                          ? AppColors.primaryContainer.withValues(alpha: 0.35)
                          : AppColors.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: currentSize == '58'
                            ? AppColors.primary
                            : AppColors.border,
                        width: currentSize == '58' ? 1.8 : 1,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              '58 mm',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            Icon(
                              currentSize == '58'
                                  ? Icons.radio_button_checked_rounded
                                  : Icons.radio_button_unchecked_rounded,
                              color: currentSize == '58'
                                  ? AppColors.primary
                                  : AppColors.textSecondary,
                              size: 22,
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          'Standar Portabel Bluetooth (32 Kolom)',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),

              // 80 mm
              Expanded(
                child: InkWell(
                  onTap: () => controller.setPaperSize('80'),
                  borderRadius: BorderRadius.circular(14),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: currentSize == '80'
                          ? AppColors.primaryContainer.withValues(alpha: 0.35)
                          : AppColors.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: currentSize == '80'
                            ? AppColors.primary
                            : AppColors.border,
                        width: currentSize == '80' ? 1.8 : 1,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              '80 mm',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            Icon(
                              currentSize == '80'
                                  ? Icons.radio_button_checked_rounded
                                  : Icons.radio_button_unchecked_rounded,
                              color: currentSize == '80'
                                  ? AppColors.primary
                                  : AppColors.textSecondary,
                              size: 22,
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          'Printer Kasir Meja POS (48 Kolom)',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        }),
        const SizedBox(height: 8),
        const Row(
          children: [
            Icon(Icons.check_circle_outline_rounded,
                size: 13, color: AppColors.success),
            SizedBox(width: 5),
            Text(
              'Ukuran kertas tersimpan otomatis saat dipilih',
              style: TextStyle(
                fontSize: 11,
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
