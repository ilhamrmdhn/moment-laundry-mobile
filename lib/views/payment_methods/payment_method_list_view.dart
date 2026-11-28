import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/auth_controller.dart';
import '../../controllers/payment_method_controller.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_icons.dart';
import '../../models/payment_method_model.dart';
import 'widgets/payment_method_form_sheet.dart';
import '../widgets/admin_access_denied_scaffold.dart';

class PaymentMethodListView extends StatelessWidget {
  const PaymentMethodListView({super.key});

  @override
  Widget build(BuildContext context) {
    final authController = Get.find<AuthController>();

    if (!authController.isAdmin) {
      return const AdminAccessDeniedScaffold(
        title: 'Metode Pembayaran',
        featureName: 'Pengaturan Metode Pembayaran',
      );
    }

    final controller = Get.find<PaymentMethodController>();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Metode Pembayaran'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddEditModal(context, controller),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'Tambah Metode',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }

        if (controller.paymentMethods.isEmpty) {
          return RefreshIndicator(
            onRefresh: () => controller.fetchPaymentMethods(),
            color: AppColors.primary,
            child: LayoutBuilder(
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
                        Container(
                          width: 100,
                          height: 100,
                          decoration: BoxDecoration(
                            color: AppColors.primaryContainer,
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: AppIcons.icon(AppIcons.moneyBag,
                                size: 44, color: AppColors.primary),
                          ),
                        ),
                        const SizedBox(height: 20),
                        const Text(
                          'Belum Ada Metode Pembayaran',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Tambahkan metode pembayaran seperti Tunai, QRIS, atau Transfer Bank.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 13,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 24),
                        ElevatedButton.icon(
                          onPressed: () => _showAddEditModal(context, controller),
                          icon: const Icon(Icons.add, size: 18),
                          label: const Text('Tambah Metode'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 20, vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            elevation: 0,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: () => controller.fetchPaymentMethods(),
          color: AppColors.primary,
          child: ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
            itemCount: controller.paymentMethods.length,
            separatorBuilder: (context, index) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final method = controller.paymentMethods[index];
              return _buildPaymentCard(context, controller, method);
            },
          ),
        );
      }),
    );
  }

  Widget _buildPaymentCard(BuildContext context,
      PaymentMethodController controller, PaymentMethodModel method) {
    final isCash = method.isCash;
    final iconColor = isCash ? AppColors.success : AppColors.primary;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: method.isActive
              ? AppColors.border
              : AppColors.border.withValues(alpha: 0.5),
        ),
        boxShadow: AppColors.cardShadow,
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Clean Direct Vector Icon
            Icon(
              isCash ? Icons.payments_outlined : Icons.qr_code_2_rounded,
              size: 24,
              color: method.isActive ? iconColor : AppColors.textMuted,
            ),
            const SizedBox(width: 14),

            // Details
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          method.name,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: method.isActive
                                ? AppColors.textPrimary
                                : AppColors.textSecondary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: isCash
                              ? AppColors.successContainer
                              : AppColors.primaryContainer,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          method.categoryDisplayName,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: isCash
                                ? AppColors.successDark
                                : AppColors.primaryDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (method.description != null &&
                      method.description!.trim().isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      method.description!,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                        height: 1.3,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),

            // Active Switch & Edit Button
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Switch(
                  value: method.isActive,
                  onChanged: (val) =>
                      controller.toggleStatus(method.id, method.isActive),
                  activeTrackColor: AppColors.primarySoft,
                  activeThumbColor: AppColors.primary,
                ),
                const SizedBox(width: 4),
                IconButton(
                  icon: const Icon(Icons.edit_outlined, size: 20),
                  color: AppColors.textSecondary,
                  tooltip: 'Edit Metode',
                  onPressed: () =>
                      _showAddEditModal(context, controller, method: method),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showAddEditModal(
      BuildContext context, PaymentMethodController controller,
      {PaymentMethodModel? method}) {
    PaymentMethodFormSheet.show(context, controller, method: method);
  }
}
