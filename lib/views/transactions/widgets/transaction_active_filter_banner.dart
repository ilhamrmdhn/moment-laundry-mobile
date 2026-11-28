import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../controllers/transaction_controller.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_icons.dart';

class TransactionActiveFilterBanner extends StatelessWidget {
  final TransactionController controller;
  final ScrollController scrollController;

  const TransactionActiveFilterBanner({
    super.key,
    required this.controller,
    required this.scrollController,
  });

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final current = controller.selectedFilter.value.toUpperCase();
      final count = controller.filteredTransactions.length;

      final Color bg;
      final Color border;
      final Color textColor;
      final String iconPath;
      final String labelText;

      if (const {'LEWAT_WAKTU', 'LEWAT WAKTU', 'TERLAMBAT', 'OVERDUE'}
          .contains(current)) {
        bg = AppColors.dangerContainer;
        border = AppColors.danger.withValues(alpha: 0.35);
        textColor = AppColors.danger;
        iconPath = AppIcons.deliveryBox;
        labelText = 'Filter: $count Cucian Lewat Waktu';
      } else if (const {'HARUS_SELESAI', 'HARUS SELESAI'}.contains(current)) {
        bg = AppColors.warningContainer;
        border = AppColors.warning.withValues(alpha: 0.4);
        textColor = AppColors.warningDark;
        iconPath = AppIcons.hourglass;
        labelText = 'Filter: $count Harus Selesai Hari Ini';
      } else if (const {'HARI_INI', 'HARI INI', 'MASUK HARI INI'}
          .contains(current)) {
        bg = AppColors.primaryContainer;
        border = AppColors.primary.withValues(alpha: 0.35);
        textColor = AppColors.primaryDark;
        iconPath = AppIcons.receipt;
        labelText = 'Filter: $count Masuk Hari Ini';
      } else {
        return const SizedBox.shrink();
      }

      return Container(
        margin: const EdgeInsets.fromLTRB(16, 10, 16, 0),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: border),
        ),
        child: Row(
          children: [
            AppIcons.icon(iconPath, size: 16, color: textColor),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                labelText,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: textColor,
                ),
              ),
            ),
            InkWell(
              onTap: () {
                controller.applyFilter('SEMUA');
                if (scrollController.hasClients) {
                  scrollController.jumpTo(0);
                }
              },
              borderRadius: BorderRadius.circular(16),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.75),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Reset',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: textColor,
                      ),
                    ),
                    const SizedBox(width: 3),
                    Icon(Icons.close_rounded, size: 13, color: textColor),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    });
  }
}
