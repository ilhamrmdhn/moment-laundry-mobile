import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/auth_controller.dart';
import '../../controllers/service_controller.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_icons.dart';
import '../../core/utils/currency_helper.dart';
import '../../models/service_model.dart';
import 'widgets/service_form_sheet.dart';
import '../widgets/admin_access_denied_scaffold.dart';

class ServiceListView extends StatefulWidget {
  const ServiceListView({super.key});

  static void showServiceForm(
    BuildContext context,
    ServiceController controller,
    ServiceModel? service,
  ) => ServiceFormSheet.show(context, controller, service);

  @override
  State<ServiceListView> createState() => _ServiceListViewState();
}

class _ServiceListViewState extends State<ServiceListView> {
  @override
  void dispose() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (Get.isRegistered<ServiceController>()) {
        final ctrl = Get.find<ServiceController>();
        if (ctrl.selectedFilter.value != 'ALL') {
          ctrl.applyFilter('ALL');
        }
      }
    });
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authController = Get.find<AuthController>();

    if (!authController.isAdmin) {
      return const AdminAccessDeniedScaffold(
        title: 'Layanan & Tarif',
        featureName: 'Pengaturan Layanan & Tarif',
      );
    }

    final controller = Get.find<ServiceController>();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Daftar Layanan Laundry')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () =>
            ServiceListView.showServiceForm(context, controller, null),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'Tambah Layanan',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Filter Tabs (Semua / Kg / Pcs / Meter)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              color: AppColors.surface,
              child: Obx(
                () => Row(
                  children: [
                    _buildFilterChip('Semua', 'ALL', controller),
                    const SizedBox(width: 8),
                    _buildFilterChip('Kg', 'KILOAN', controller),
                    const SizedBox(width: 8),
                    _buildFilterChip('Pcs', 'SATUAN', controller),
                    const SizedBox(width: 8),
                    _buildFilterChip('Meter', 'METER', controller),
                  ],
                ),
              ),
            ),

            // Services List
            Expanded(
              child: RefreshIndicator(
                onRefresh: controller.fetchServices,
                child: Obx(() {
                  if (controller.isLoading.value) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (controller.filteredServices.isEmpty) {
                    return _buildEmptyState(context, controller);
                  }

                  return ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
                    itemCount: controller.filteredServices.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final service = controller.filteredServices[index];
                      return _buildServiceCard(context, controller, service);
                    },
                  );
                }),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip(
    String label,
    String value,
    ServiceController controller, {
    IconData? icon,
  }) {
    final isSelected = controller.selectedFilter.value == value;
    final color = isSelected ? Colors.white : AppColors.textSecondary;

    return Expanded(
      child: GestureDetector(
        onTap: () => controller.applyFilter(value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primary : AppColors.background,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isSelected ? AppColors.primary : AppColors.border,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 14, color: color),
                const SizedBox(width: 4),
              ],
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildServiceCard(
    BuildContext context,
    ServiceController controller,
    ServiceModel service,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: AppColors.cardShadow,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () =>
              ServiceListView.showServiceForm(context, controller, service),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Row: Duration Badge & Edit Action
                Row(
                  children: [
                    // Lama Pengerjaan Badge
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.warningContainer,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.schedule_rounded,
                            size: 11,
                            color: AppColors.warningDark,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            service.durationDisplayName,
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: AppColors.warningDark,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),

                    // Clean Direct Edit Icon
                    const Icon(
                      Icons.edit_outlined,
                      size: 18,
                      color: AppColors.textMuted,
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // Service Name
                Text(
                  service.name,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                    letterSpacing: -0.2,
                  ),
                ),

                // Service Description / Keterangan
                if (service.description != null &&
                    service.description!.trim().isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    service.description!,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                      height: 1.35,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],

                const SizedBox(height: 10),

                // Price per unit
                Text(
                  '${CurrencyHelper.formatRupiah(service.price)} / ${service.unitDisplayName.toLowerCase()}',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.success,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, ServiceController controller) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(32),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: (constraints.maxHeight - 64).clamp(0, double.infinity),
          ),
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AppIcons.icon(
                  AppIcons.washingMachine,
                  size: 48,
                  color: AppColors.textMuted,
                ),
                const SizedBox(height: 20),
                const Text(
                  'Belum Ada Layanan',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Tambahkan paket layanan laundry kiloan, satuan, atau meteran dengan durasi pengerjaannya.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  onPressed: () => ServiceListView.showServiceForm(
                    context,
                    controller,
                    null,
                  ),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Tambah Layanan Baru'),
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(200, 48),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
