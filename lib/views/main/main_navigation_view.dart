import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/customer_controller.dart';
import '../../controllers/main_navigation_controller.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_icons.dart';
import '../../routes/app_routes.dart';
import '../customers/customer_list_view.dart';
import '../home/home_view.dart';
import '../profile/profile_view.dart';
import '../transactions/transaction_list_view.dart';

class MainNavigationView extends StatelessWidget {
  const MainNavigationView({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<MainNavigationController>();

    // 4 Pilar Navigasi Utama sesuai design.md:
    // 1. Beranda  2. Transaksi  3. Pelanggan  4. Profil & Pengaturan
    final List<Widget> pages = const [
      HomeView(),
      TransactionListView(),
      CustomerListView(),
      ProfileView(),
    ];

    return Obx(
      () => Scaffold(
        body: IndexedStack(
          index: controller.currentIndex.value,
          children: pages,
        ),
        floatingActionButton:
            _buildDynamicFab(context, controller.currentIndex.value),
        bottomNavigationBar: Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            border: const Border(
              top: BorderSide(color: AppColors.border, width: 1),
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF0F172A).withValues(alpha: 0.05),
                blurRadius: 16,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.12,
            child: NavigationBarTheme(
              data: NavigationBarThemeData(
                labelTextStyle: WidgetStateProperty.resolveWith((states) {
                  final selected = states.contains(WidgetState.selected);
                  return TextStyle(
                    fontSize: 11,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected
                        ? AppColors.primaryDark
                        : AppColors.textSecondary,
                    overflow: TextOverflow.ellipsis,
                  );
                }),
              ),
              child: NavigationBar(
                height: 68,
                elevation: 0,
                backgroundColor: AppColors.surface,
                indicatorColor: AppColors.primaryContainer,
                selectedIndex: controller.currentIndex.value,
                onDestinationSelected: controller.changePage,
                labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
                destinations: [
                  NavigationDestination(
                    icon: AppIcons.icon(AppIcons.home,
                        size: 22, color: AppColors.textSecondary),
                    selectedIcon: AppIcons.icon(AppIcons.home,
                        size: 22, color: AppColors.primaryDark),
                    label: 'Beranda',
                  ),
                  NavigationDestination(
                    icon: AppIcons.icon(AppIcons.receipt,
                        size: 22, color: AppColors.textSecondary),
                    selectedIcon: AppIcons.icon(AppIcons.receipt,
                        size: 22, color: AppColors.primaryDark),
                    label: 'Transaksi',
                  ),
                  NavigationDestination(
                    icon: AppIcons.icon(AppIcons.customers,
                        size: 22, color: AppColors.textSecondary),
                    selectedIcon: AppIcons.icon(AppIcons.customers,
                        size: 22, color: AppColors.primaryDark),
                    label: 'Pelanggan',
                  ),
                  NavigationDestination(
                    icon: AppIcons.icon(AppIcons.profile,
                        size: 22, color: AppColors.textSecondary),
                    selectedIcon: AppIcons.icon(AppIcons.profile,
                        size: 22, color: AppColors.primaryDark),
                    label: 'Profil',
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget? _buildDynamicFab(BuildContext context, int index) {
    if (index == 1) {
      // Tab Transaksi: Tombol Order Baru
      return FloatingActionButton.extended(
        onPressed: () => Get.toNamed(AppRoutes.createOrder),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 3,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        icon: AppIcons.icon(AppIcons.addOrder, size: 20, color: Colors.white),
        label: const Text(
          'Order Baru',
          style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.2),
        ),
      );
    } else if (index == 2) {
      // Tab Pelanggan: Tombol Pelanggan Baru
      return FloatingActionButton.extended(
        onPressed: () {
          final customerController = Get.find<CustomerController>();
          CustomerListView.showCustomerForm(context, customerController);
        },
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 3,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        icon: AppIcons.icon(AppIcons.addCustomer,
            size: 20, color: Colors.white),
        label: const Text(
          'Pelanggan Baru',
          style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.2),
        ),
      );
    }
    return null;
  }
}
