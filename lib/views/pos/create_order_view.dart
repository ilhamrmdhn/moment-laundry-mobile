import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../../controllers/customer_controller.dart';
import '../../controllers/pos_controller.dart';
import '../../controllers/service_controller.dart';
import '../../core/constants/app_colors.dart';
import '../../services/offline_sync_service.dart';
import 'widgets/pos_customer_card.dart';
import 'widgets/pos_payment_summary_card.dart';
import 'widgets/pos_service_card.dart';
import 'widgets/pos_sticky_bottom_bar.dart';

class CreateOrderView extends StatefulWidget {
  const CreateOrderView({super.key});

  @override
  State<CreateOrderView> createState() => _CreateOrderViewState();
}

class _CreateOrderViewState extends State<CreateOrderView> {
  late final PosController _posController;

  @override
  void initState() {
    super.initState();
    _posController = Get.find<PosController>();
    _posController.resetForm();
  }

  Future<bool> _confirmDiscard(BuildContext context) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        child: Padding(
          padding: const EdgeInsets.all(22.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Batalkan Pesanan?',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Data pesanan yang sudah diisi akan dihapus dan tidak tersimpan.',
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 22),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(ctx).pop(false),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        side: const BorderSide(color: AppColors.border),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'Lanjut Input',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => Navigator.of(ctx).pop(true),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        backgroundColor: AppColors.danger,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'Batalkan',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final posController = _posController;
    final customerController = Get.find<CustomerController>();
    final serviceController = Get.find<ServiceController>();

    return Obx(() {
      final hasUnsavedData = posController.selectedCustomer.value != null ||
          posController.orderItems.isNotEmpty;

      return PopScope(
        canPop: !hasUnsavedData,
        onPopInvokedWithResult: (bool didPop, dynamic result) async {
          if (didPop) return;
          final discard = await _confirmDiscard(context);
          if (discard && context.mounted) {
            posController.resetForm();
            Get.back();
          }
        },
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: () {
            FocusScope.of(context).unfocus();
            FocusManager.instance.primaryFocus?.unfocus();
            SystemChannels.textInput.invokeMethod('TextInput.hide');
          },
          child: Scaffold(
            backgroundColor: AppColors.background,
            appBar: AppBar(
              titleSpacing: 0,
              backgroundColor: AppColors.surface,
              leading: IconButton(
                icon: const Icon(Icons.arrow_back_rounded),
                onPressed: () async {
                  if (!hasUnsavedData) {
                    posController.resetForm();
                    Get.back();
                    return;
                  }
                  final discard = await _confirmDiscard(context);
                  if (discard && context.mounted) {
                    posController.resetForm();
                    Get.back();
                  }
                },
              ),
              title: const Text(
                'Buat Order Laundry',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                ),
              ),
            ),
            body: SafeArea(
              child: Column(
                children: [
                  // Scrollable Vertical Form Cards
                  Expanded(
                    child: SingleChildScrollView(
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding:
                          const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Pending Offline Orders Notice Banner
                          Obx(() {
                            final count = OfflineSyncService.pendingCount.value;
                            if (count == 0) return const SizedBox.shrink();
                            return Container(
                              margin: const EdgeInsets.only(bottom: 12),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 10),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFFBEB),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: const Color(0xFFFDE68A)),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.cloud_off_rounded,
                                    size: 18,
                                    color: Color(0xFFD97706),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      '$count nota pending tersimpan lokal di HP. Otomatis diunggah saat internet online.',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF92400E),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }),

                          // CARD 1: Pelanggan
                          PosCustomerCard(
                            posController: posController,
                            customerController: customerController,
                          ),
                          const SizedBox(height: 16),

                          // CARD 2: Layanan & Kuantitas (Multi-service Stack)
                          PosServiceCard(
                            posController: posController,
                            serviceController: serviceController,
                          ),
                          const SizedBox(height: 16),

                          // CARD 3: Ringkasan & Pembayaran (Digital Receipt Style)
                          PosPaymentSummaryCard(posController: posController),
                          const SizedBox(height: 24),
                        ],
                      ),
                    ),
                  ),

                  // Floating Sticky Bottom Bar
                  PosStickyBottomBar(posController: posController),
                ],
              ),
            ),
          ),
        ),
      );
    });
  }
}
