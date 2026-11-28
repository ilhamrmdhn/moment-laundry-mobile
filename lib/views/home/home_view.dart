import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../controllers/auth_controller.dart';
import '../../controllers/transaction_controller.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_config.dart';
import '../../core/constants/app_icons.dart';
import '../../routes/app_routes.dart';
import '../../services/offline_sync_service.dart';
import 'widgets/home_active_orders_section.dart';
import 'widgets/home_hero_header.dart';
import 'widgets/home_offline_sync_card.dart';
import 'widgets/home_workload_section.dart';

class HomeView extends StatelessWidget {
  const HomeView({super.key});

  @override
  Widget build(BuildContext context) {
    final txController = Get.find<TransactionController>();

    String formattedDate;
    try {
      formattedDate =
          DateFormat('EEEE, dd MMMM yyyy', 'id_ID').format(DateTime.now());
    } catch (_) {
      formattedDate = DateFormat('EEEE, dd MMMM yyyy').format(DateTime.now());
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        titleSpacing: 20,
        backgroundColor: AppColors.surface,
        title: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.15),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.asset(
                  AppConfig.appIconAsset,
                  fit: BoxFit.contain,
                ),
              ),
            ),
            const SizedBox(width: 12),
            const Text(
              AppConfig.appName,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.4,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            if (OfflineSyncService.pendingCount.value > 0) {
              unawaited(OfflineSyncService.attemptAutoSync());
            }
            await Future.wait([
              if (Get.isRegistered<AuthController>())
                Get.find<AuthController>().refreshSessionProfile(force: true),
              txController.fetchTodayStats(),
              txController.fetchTransactions(),
            ]);
          },
          color: AppColors.primary,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. Hero Header (Admin Omset / Kasir Greeting)
                HomeHeroHeader(formattedDate: formattedDate),

                // 2. Offline Pending Sync Card
                const HomeOfflineSyncCard(),

                const SizedBox(height: 8),

                // 3. Primary POS CTA: Buat Order Baru
                InkWell(
                  onTap: () => Get.toNamed(AppRoutes.createOrder),
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 18, vertical: 16),
                    decoration: BoxDecoration(
                      gradient: AppColors.primaryGradient,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withValues(alpha: 0.22),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        AppIcons.icon(
                          AppIcons.addOrder,
                          size: 24,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 14),
                        const Expanded(
                          child: Text(
                            'Buat Order Laundry Baru',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                              letterSpacing: -0.2,
                            ),
                          ),
                        ),
                        Icon(
                          Icons.arrow_forward_rounded,
                          size: 20,
                          color: Colors.white.withValues(alpha: 0.9),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                // 4. Status Beban Operasional Hari Ini
                const HomeWorkloadSection(),

                const SizedBox(height: 26),

                // 5. Cucian Aktif (Antrean & Sedang Diproses)
                const HomeActiveOrdersSection(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
