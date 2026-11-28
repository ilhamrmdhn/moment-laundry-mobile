import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../../controllers/pos_controller.dart';
import '../../../controllers/service_controller.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_icons.dart';
import '../../../core/utils/currency_helper.dart';
import 'pos_quantity_numpad_sheet.dart';
import 'pos_service_picker_sheet.dart';

class PosServiceCard extends StatelessWidget {
  final PosController posController;
  final ServiceController serviceController;

  const PosServiceCard({
    super.key,
    required this.posController,
    required this.serviceController,
  });

  void _openServicePicker(BuildContext context) {
    PosServicePickerSheet.show(
      context: context,
      posController: posController,
      serviceController: serviceController,
      onSingleItemSelected: (item) {
        PosQuantityNumpadSheet.show(item);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AppIcons.icon(
                AppIcons.iron,
                size: 20,
                color: AppColors.primaryDark,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  '2. Layanan & Kuantitas',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              Obx(() {
                final count = posController.orderItems.length;
                if (count == 0) return const SizedBox.shrink();
                return Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.primaryContainer,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '$count Layanan',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primaryDark,
                    ),
                  ),
                );
              }),
            ],
          ),
          const SizedBox(height: 16),

          // Items List or Empty State
          Obx(() {
            if (posController.orderItems.isEmpty) {
              return InkWell(
                onTap: () => _openServicePicker(context),
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 24,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppColors.border,
                      style: BorderStyle.solid,
                    ),
                  ),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.add_shopping_cart_rounded,
                        color: AppColors.textMuted,
                        size: 36,
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Belum ada layanan dipilih',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Pilih satu atau beberapa layanan sekaligus',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      ElevatedButton.icon(
                        onPressed: () => _openServicePicker(context),
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: const Text('Pilih Layanan'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 10),
                          minimumSize: Size.zero,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }

            // Stacked List of Selected Services
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ...posController.orderItems.asMap().entries.map((entry) {
                  final index = entry.key;
                  final item = entry.value;
                  final service = item.service;

                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.border),
                      boxShadow: AppColors.softShadow,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(14.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Top Row: Badges & Delete Button
                          Row(
                            children: [
                              // Unit Pill
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: AppColors.borderSubtle,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  service.unitDisplayName.toUpperCase(),
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.5,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),

                              // Duration Pill
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: AppColors.warningContainer,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.schedule_rounded,
                                        size: 11, color: AppColors.warningDark),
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

                              // Remove Button
                              InkWell(
                                onTap: () => posController.removeService(index),
                                borderRadius: BorderRadius.circular(8),
                                child: Container(
                                  padding: const EdgeInsets.all(5),
                                  decoration: BoxDecoration(
                                    color: AppColors.dangerContainer,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: const Icon(
                                    Icons.delete_outline_rounded,
                                    size: 16,
                                    color: AppColors.danger,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),

                          // Service Name & Price
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              Expanded(
                                child: Text(
                                  service.name,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '${CurrencyHelper.formatRupiah(service.price)} / ${item.unitLabel.toLowerCase()}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.successDark,
                                ),
                              ),
                            ],
                          ),

                          // Estimated Selesai Pill
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppColors.primarySoft,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.event_available_rounded,
                                    size: 11, color: AppColors.primaryDark),
                                const SizedBox(width: 4),
                                Text(
                                  'Est. Selesai: ${DateFormat('dd MMM, HH:mm').format(service.calculateEstimatedCompletion())}',
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primaryDark,
                                  ),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 12),
                          const Divider(height: 1),
                          const SizedBox(height: 12),

                          // Tactile Stepper & Subtotal Row
                          Row(
                            children: [
                              // Stepper Capsule with Instant Numpad Trigger
                              Obx(() {
                                final isZero = item.quantity.value == 0;

                                return Container(
                                  decoration: BoxDecoration(
                                    color: AppColors.background,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: isZero
                                          ? AppColors.warning
                                          : AppColors.border,
                                      width: isZero ? 1.5 : 1.0,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      // Minus button
                                      InkWell(
                                        onTap: item.decrement,
                                        borderRadius:
                                            const BorderRadius.horizontal(
                                                left: Radius.circular(9)),
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 10, vertical: 8),
                                          child: Icon(
                                            Icons.remove_rounded,
                                            size: 18,
                                            color: isZero
                                                ? AppColors.textMuted
                                                : AppColors.textPrimary,
                                          ),
                                        ),
                                      ),

                                      // Tap to open In-App POS Numpad (Instant & 0ms lag)
                                      InkWell(
                                        onTap: () => PosQuantityNumpadSheet.show(item),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 10, vertical: 7),
                                          decoration: BoxDecoration(
                                            color: isZero
                                                ? AppColors.warningContainer
                                                    .withValues(alpha: 0.35)
                                                : AppColors.surface,
                                            border: Border.symmetric(
                                              vertical: BorderSide(
                                                color: isZero
                                                    ? AppColors.warning
                                                    : AppColors.border,
                                              ),
                                            ),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              ConstrainedBox(
                                                constraints: const BoxConstraints(maxWidth: 68),
                                                child: FittedBox(
                                                  fit: BoxFit.scaleDown,
                                                  child: Text(
                                                    isZero
                                                        ? '0'
                                                        : item.formattedQuantity,
                                                    style: TextStyle(
                                                      fontSize: 15,
                                                      fontWeight: FontWeight.w800,
                                                      color: isZero
                                                          ? AppColors.warningDark
                                                          : AppColors.textPrimary,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 4),
                                              Text(
                                                item.unitLabel.toLowerCase(),
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w700,
                                                  color: isZero
                                                      ? AppColors.warningDark
                                                      : AppColors.textMuted,
                                                ),
                                              ),
                                              const SizedBox(width: 4),
                                              Icon(
                                                Icons.edit_note_rounded,
                                                size: 16,
                                                color: isZero
                                                    ? AppColors.warningDark
                                                    : AppColors.primary,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),

                                      // Plus button
                                      InkWell(
                                        onTap: item.increment,
                                        borderRadius:
                                            const BorderRadius.horizontal(
                                                right: Radius.circular(9)),
                                        child: Container(
                                          decoration: const BoxDecoration(
                                            color: AppColors.primary,
                                            borderRadius:
                                                BorderRadius.horizontal(
                                                    right: Radius.circular(9)),
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 10, vertical: 8),
                                          child: const Icon(Icons.add_rounded,
                                              size: 18, color: Colors.white),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }),

                              const SizedBox(width: 8),

                              // Item Subtotal (Expanded + FittedBox: zero-overflow guarantee)
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Text(
                                      'Subtotal',
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: AppColors.textMuted,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    Obx(() => FittedBox(
                                          fit: BoxFit.scaleDown,
                                          alignment: Alignment.centerRight,
                                          child: Text(
                                            CurrencyHelper.formatRupiah(
                                                item.subtotalRounded),
                                            style: const TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w800,
                                              color: AppColors.primaryDark,
                                            ),
                                          ),
                                        )),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                }),

                // Button: + Tambah Layanan Lain
                InkWell(
                  onTap: () => _openServicePicker(context),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: AppColors.primarySoft,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppColors.primary.withValues(alpha: 0.3),
                      ),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.add_circle_outline_rounded,
                            size: 18, color: AppColors.primaryDark),
                        SizedBox(width: 8),
                        Text(
                          'Tambah Layanan Lain',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primaryDark,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          }),
        ],
      ),
    );
  }
}
