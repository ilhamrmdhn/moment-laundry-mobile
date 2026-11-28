import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../controllers/main_navigation_controller.dart';
import '../../../controllers/transaction_controller.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_icons.dart';

class HomeWorkloadSection extends StatelessWidget {
  const HomeWorkloadSection({super.key});

  @override
  Widget build(BuildContext context) {
    final navController = Get.find<MainNavigationController>();
    final txController = Get.find<TransactionController>();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Status Cucian Hari Ini',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.3,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 12),
        Obx(() {
          final masuk = txController.todayOrdersCount.value;
          final harusSelesai = txController.todayMustFinishCount.value;
          final terlambat = txController.todayOverdueCount.value;

          return Row(
            children: [
              // Pesanan Masuk
              Expanded(
                child: _buildMetricCard(
                  title: 'Masuk Hari Ini',
                  count: masuk.toString(),
                  assetIcon: AppIcons.receipt,
                  accentColor: AppColors.primary,
                  onTap: () => _navigateToFilter(txController, navController, 'HARI_INI'),
                ),
              ),
              const SizedBox(width: 10),

              // Harus Selesai
              Expanded(
                child: _buildMetricCard(
                  title: 'Harus Selesai',
                  count: harusSelesai.toString(),
                  assetIcon: AppIcons.hourglass,
                  accentColor: AppColors.warning,
                  onTap: () => _navigateToFilter(txController, navController, 'HARUS_SELESAI'),
                ),
              ),
              const SizedBox(width: 10),

              // Lewat Waktu
              Expanded(
                child: _buildMetricCard(
                  title: 'Lewat Waktu',
                  count: terlambat.toString(),
                  assetIcon: AppIcons.deliveryBox,
                  accentColor: terlambat > 0
                      ? AppColors.danger
                      : AppColors.textMuted,
                  isUrgent: terlambat > 0,
                  onTap: () => _navigateToFilter(txController, navController, 'LEWAT_WAKTU'),
                ),
              ),
            ],
          );
        }),
      ],
    );
  }

  void _navigateToFilter(
    TransactionController tx,
    MainNavigationController nav,
    String filter,
  ) {
    tx.searchController.clear();
    tx.searchQuery.value = '';
    tx.applyFilter(filter);
    nav.changePage(1);
  }

  Widget _buildMetricCard({
    required String title,
    required String count,
    required String assetIcon,
    required Color accentColor,
    bool isUrgent = false,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        decoration: BoxDecoration(
          color: isUrgent ? AppColors.dangerContainer : AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isUrgent
                ? AppColors.danger.withValues(alpha: 0.4)
                : AppColors.border,
            width: isUrgent ? 1.5 : 1,
          ),
          boxShadow: AppColors.cardShadow,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppIcons.icon(assetIcon, size: 20, color: accentColor),
            const SizedBox(height: 12),
            Text(
              count,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: isUrgent ? AppColors.danger : AppColors.textPrimary,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              title,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: isUrgent ? AppColors.dangerDark : AppColors.textSecondary,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
