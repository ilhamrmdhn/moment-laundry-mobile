import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../../../controllers/pos_controller.dart';
import '../../../controllers/service_controller.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_icons.dart';
import '../../../core/utils/currency_helper.dart';
import '../../../models/service_model.dart';
import '../../services/service_list_view.dart';

class PosServicePickerSheet {
  static Future<void> show({
    required BuildContext context,
    required PosController posController,
    required ServiceController serviceController,
    required void Function(PosOrderItem singleItem) onSingleItemSelected,
  }) async {
    final searchController = TextEditingController();
    final searchQuery = ''.obs;
    final selectedFilter = 'ALL'.obs; // ALL, KILOAN, SATUAN, METER
    final tempSelected = <ServiceModel>[
      for (final item in posController.orderItems) item.service,
    ].obs;
    bool isConfirmed = false;

    await Get.bottomSheet(
      Container(
        height: MediaQuery.of(context).size.height * 0.85,
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 14),
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Pilih Layanan Laundry',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      letterSpacing: -0.3,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Get.back(),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Obx(
              () => TextField(
                controller: searchController,
                onChanged: (val) =>
                    searchQuery.value = val.toLowerCase().trim(),
                decoration: InputDecoration(
                  hintText: 'Cari nama layanan, kiloan, satuan...',
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    size: 20,
                    color: AppColors.primary,
                  ),
                  suffixIcon: searchQuery.value.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear_rounded, size: 18),
                          onPressed: () {
                            searchController.clear();
                            searchQuery.value = '';
                            FocusScope.of(context).unfocus();
                            FocusManager.instance.primaryFocus?.unfocus();
                            SystemChannels.textInput.invokeMethod('TextInput.hide');
                          },
                        )
                      : null,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  filled: true,
                  fillColor: AppColors.background,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Obx(() {
              final currentFilter = selectedFilter.value;
              final selectedCount = tempSelected.length;

              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _buildFilterChip(
                      label: 'Semua',
                      value: 'ALL',
                      isSelected: currentFilter == 'ALL',
                      onTap: () => selectedFilter.value = 'ALL',
                    ),
                    if (selectedCount > 0) ...[
                      const SizedBox(width: 8),
                      _buildFilterChip(
                        label: 'Terpilih ($selectedCount)',
                        value: 'SELECTED',
                        isSelected: currentFilter == 'SELECTED',
                        onTap: () => selectedFilter.value = 'SELECTED',
                      ),
                    ],
                    const SizedBox(width: 8),
                    _buildFilterChip(
                      label: 'Kiloan',
                      value: 'KILOAN',
                      isSelected: currentFilter == 'KILOAN',
                      onTap: () => selectedFilter.value = 'KILOAN',
                    ),
                    const SizedBox(width: 8),
                    _buildFilterChip(
                      label: 'Satuan',
                      value: 'SATUAN',
                      isSelected: currentFilter == 'SATUAN',
                      onTap: () => selectedFilter.value = 'SATUAN',
                    ),
                    const SizedBox(width: 8),
                    _buildFilterChip(
                      label: 'Meter',
                      value: 'METER',
                      isSelected: currentFilter == 'METER',
                      onTap: () => selectedFilter.value = 'METER',
                    ),
                  ],
                ),
              );
            }),
            const SizedBox(height: 10),
            Expanded(
              child: Obx(() {
                if (serviceController.isLoading.value) {
                  return const Center(child: CircularProgressIndicator());
                }

                final query = searchQuery.value;
                final filter = selectedFilter.value;
                final selectedIds = tempSelected
                    .map((item) => item.id.toString())
                    .toSet();
                final selectedNames = tempSelected
                    .map((item) => item.name.trim().toLowerCase())
                    .toSet();

                final filtered = serviceController.services.where((s) {
                  final isItemInOrder = selectedIds.contains(s.id.toString()) ||
                      selectedNames.contains(s.name.trim().toLowerCase());

                  if (filter == 'SELECTED') {
                    if (!isItemInOrder) return false;
                  } else if (filter != 'ALL' &&
                      s.unitType.toUpperCase() != filter) {
                    return false;
                  }
                  if (query.isEmpty) return true;
                  final nameMatch = s.name.toLowerCase().contains(query);
                  final descMatch =
                      s.description?.toLowerCase().contains(query) ?? false;
                  final unitMatch = (s.unitType).toLowerCase().contains(query);
                  final kiloanMatch = s.isKiloan
                      ? ('kiloan'.contains(query) || 'kg'.contains(query))
                      : ('satuan'.contains(query) || 'pcs'.contains(query));
                  return nameMatch || descMatch || unitMatch || kiloanMatch;
                }).toList();

                if (filtered.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        AppIcons.icon(
                          AppIcons.iron,
                          size: 44,
                          color: AppColors.textMuted,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          filter == 'SELECTED'
                              ? 'Belum ada layanan yang dipilih.'
                              : 'Layanan tidak ditemukan.',
                          style:
                              const TextStyle(color: AppColors.textSecondary),
                        ),
                        if (filter != 'SELECTED') ...[
                          const SizedBox(height: 14),
                          OutlinedButton.icon(
                            onPressed: () {
                              Get.back();
                              ServiceListView.showServiceForm(
                                  context, serviceController, null);
                            },
                            icon: const Icon(Icons.add_rounded, size: 18),
                            label: const Text('Buat Layanan Baru'),
                          ),
                        ],
                      ],
                    ),
                  );
                }

                return ListView.separated(
                  itemCount: filtered.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final s = filtered[index];

                    return Obx(() {
                      final isSelected = tempSelected.any((item) =>
                          item.id.toString() == s.id.toString() ||
                          item.name.trim().toLowerCase() ==
                              s.name.trim().toLowerCase());

                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppColors.primarySoft.withValues(alpha: 0.55)
                              : AppColors.surface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isSelected
                                ? AppColors.primary
                                : AppColors.border.withValues(alpha: 0.7),
                            width: isSelected ? 2 : 1,
                          ),
                          boxShadow: isSelected
                              ? [
                                  BoxShadow(
                                    color: AppColors.primary
                                        .withValues(alpha: 0.15),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ]
                              : null,
                        ),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 4,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          title: Text(
                            s.name,
                            style: TextStyle(
                              fontWeight: isSelected
                                  ? FontWeight.w800
                                  : FontWeight.bold,
                              color: isSelected
                                  ? AppColors.primaryDark
                                  : AppColors.textPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 2),
                              Wrap(
                                spacing: 6,
                                runSpacing: 3,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  // Lama Pengerjaan Badge
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: AppColors.warningContainer,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        AppIcons.icon(
                                          AppIcons.timer,
                                          size: 11,
                                          color: AppColors.warningDark,
                                        ),
                                        const SizedBox(width: 3),
                                        Text(
                                          s.durationDisplayName,
                                          style: const TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                            color: AppColors.warningDark,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),

                                  // Price
                                  Text(
                                    '${CurrencyHelper.formatRupiah(s.price)} / ${s.unitDisplayName.toLowerCase()}',
                                    style: const TextStyle(
                                      color: AppColors.successDark,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                              if (s.description != null &&
                                  s.description!.trim().isNotEmpty) ...[
                                const SizedBox(height: 2),
                                Text(
                                  s.description!,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.textMuted,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ],
                          ),
                          trailing: isSelected
                              ? Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 7),
                                  decoration: BoxDecoration(
                                    color: AppColors.primary,
                                    borderRadius: BorderRadius.circular(20),
                                    boxShadow: [
                                      BoxShadow(
                                        color: AppColors.primary
                                            .withValues(alpha: 0.3),
                                        blurRadius: 4,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.check_circle_rounded,
                                          size: 14, color: Colors.white),
                                      SizedBox(width: 4),
                                      Text(
                                        'Terpilih',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w800,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                              : Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: AppColors.surface,
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: AppColors.primary
                                          .withValues(alpha: 0.6),
                                      width: 1.2,
                                    ),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.add_rounded,
                                          size: 15, color: AppColors.primary),
                                      SizedBox(width: 4),
                                      Text(
                                        'Pilih',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.primary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                          onTap: () {
                            final idx = tempSelected.indexWhere((item) =>
                                item.id.toString() == s.id.toString() ||
                                item.name.trim().toLowerCase() ==
                                    s.name.trim().toLowerCase());
                            if (idx >= 0) {
                              tempSelected.removeAt(idx);
                            } else {
                              tempSelected.add(s);
                            }
                          },
                        ),
                      );
                    });
                  },
                );
              }),
            ),
            Obx(() {
              final count = tempSelected.length;
              if (count == 0) return const SizedBox.shrink();

              return Container(
                padding: const EdgeInsets.only(top: 12),
                child: ElevatedButton(
                  onPressed: () {
                    isConfirmed = true;
                    // Hapus item order yang tidak lagi dipilih
                    for (int i = posController.orderItems.length - 1; i >= 0; i--) {
                      final existingService = posController.orderItems[i].service;
                      final stillSelected = tempSelected.any((s) =>
                          s.id.toString() == existingService.id.toString() ||
                          s.name.trim().toLowerCase() ==
                              existingService.name.trim().toLowerCase());
                      if (!stillSelected) {
                        posController.removeService(i);
                      }
                    }
                    // Tambah item layanan baru yang dipilih
                    for (final s in tempSelected) {
                      final alreadyInOrder = posController.orderItems.any((item) =>
                          item.service.id.toString() == s.id.toString() ||
                          item.service.name.trim().toLowerCase() ==
                              s.name.trim().toLowerCase());
                      if (!alreadyInOrder) {
                        posController.addService(s, initialQty: 0.0);
                      }
                    }
                    Get.back();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(double.infinity, 48),
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    'Selesai Memilih ($count Layanan)',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              );
            }),
          ],
        ),
      ),
      isScrollControlled: true,
    );

    searchController.dispose();

    if (isConfirmed && posController.orderItems.length == 1) {
      final singleItem = posController.orderItems.first;
      if (singleItem.quantity.value == 0) {
        await Future.delayed(const Duration(milliseconds: 180));
        onSingleItemSelected(singleItem);
      }
    }
  }

  static Widget _buildFilterChip({
    required String label,
    required String value,
    required bool isSelected,
    required VoidCallback onTap,
    IconData? icon,
  }) {
    final color = isSelected ? Colors.white : AppColors.textSecondary;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : AppColors.background,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 13,
                color: color,
              ),
              const SizedBox(width: 5),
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
    );
  }
}
