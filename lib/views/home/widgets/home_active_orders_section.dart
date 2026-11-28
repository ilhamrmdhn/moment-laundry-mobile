import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../controllers/main_navigation_controller.dart';
import '../../../controllers/transaction_controller.dart';
import '../../../core/constants/app_colors.dart';
import '../../transactions/transaction_detail_view.dart';

class HomeActiveOrdersSection extends StatelessWidget {
  const HomeActiveOrdersSection({super.key});

  @override
  Widget build(BuildContext context) {
    final navController = Get.find<MainNavigationController>();
    final txController = Get.find<TransactionController>();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Cucian Aktif',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.3,
                color: AppColors.textPrimary,
              ),
            ),
            Obx(() {
              final activeCount =
                  txController.transactions.where((t) => t.isActive).length;

              if (activeCount == 0) return const SizedBox.shrink();

              return Text(
                '$activeCount Pesanan',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              );
            }),
          ],
        ),
        const SizedBox(height: 12),
        Obx(() {
          final allActive =
              txController.transactions.where((t) => t.isActive).toList();

          if (allActive.isEmpty) {
            return Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
                boxShadow: AppColors.cardShadow,
              ),
              child: Column(
                children: [
                  const Icon(
                    Icons.check_circle_outline_rounded,
                    size: 32,
                    color: AppColors.textMuted,
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Semua Cucian Terkendali',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Tidak ada antrean tertunda saat ini. Siap menerima order baru.',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            );
          }

          final displayOrders = allActive.take(4).toList();
          final hasMore = allActive.length > 4;

          return Column(
            children: [
              ...displayOrders.map((tx) {
                final firstItem = tx.items?.firstOrNull;
                final serviceName =
                    firstItem?.service?.name ?? 'Layanan Laundry';
                final count = tx.items?.length ?? 1;

                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border),
                    boxShadow: AppColors.softShadow,
                  ),
                  child: InkWell(
                    onTap: () =>
                        Get.to(() => TransactionDetailView(transaction: tx)),
                    borderRadius: BorderRadius.circular(14),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 18,
                          backgroundColor: tx.orderStatusBgColor,
                          child: Text(
                            (tx.customer?.name.isNotEmpty == true)
                                ? tx.customer!.name[0].toUpperCase()
                                : 'P',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: tx.orderStatusColor,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                tx.customer?.name ?? 'Pelanggan Umum',
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textPrimary,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                count > 1
                                    ? '$serviceName + ${count - 1} layanan lain'
                                    : serviceName,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: tx.orderStatusBgColor,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            tx.orderStatusDisplayName,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: tx.orderStatusColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
              if (hasMore) ...[
                const SizedBox(height: 4),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      txController.searchController.clear();
                      txController.searchQuery.value = '';
                      txController.applyFilter('SEMUA');
                      navController.changePage(1);
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      side: BorderSide(
                        color: AppColors.primary.withValues(alpha: 0.35),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.arrow_forward_rounded, size: 16),
                    iconAlignment: IconAlignment.end,
                    label: const Text(
                      'Lihat Semua',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          );
        }),
      ],
    );
  }
}
