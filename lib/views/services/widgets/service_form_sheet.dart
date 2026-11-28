import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../../../controllers/service_controller.dart';
import '../../../core/constants/app_colors.dart';
import '../../../models/service_model.dart';

class ServiceFormSheet {
  static void show(
    BuildContext context,
    ServiceController controller,
    ServiceModel? service,
  ) {
    final isEditing = service != null;
    if (isEditing) {
      controller.prepareEdit(service);
    } else {
      controller.resetForm();
    }

    Get.bottomSheet(
      Container(
        padding: EdgeInsets.fromLTRB(
          20,
          16,
          20,
          MediaQuery.of(context).viewInsets.bottom + 24,
        ),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            child: Form(
              key: controller.formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Top Drag Handle
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: AppColors.border,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        isEditing ? 'Edit Layanan' : 'Tambah Layanan Baru',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () => Get.back(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // 1. Nama Layanan
                  const Text(
                    'Nama Layanan *',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: controller.nameController,
                    textInputAction: TextInputAction.next,
                    textCapitalization: TextCapitalization.words,
                    maxLength: 40,
                    decoration: const InputDecoration(
                      hintText: 'Cuci Komplit Reguler, Bed Cover',
                      counterText: '',
                    ),
                    validator: (val) {
                      if (val == null || val.trim().isEmpty) {
                        return 'Nama layanan wajib diisi';
                      }
                      if (val.trim().length > 40) {
                        return 'Nama layanan maksimal 40 karakter';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  // 2. Satuan Layanan (Kg, Pcs, Meter)
                  const Text(
                    'Satuan Layanan *',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Obx(
                    () => Row(
                      children: [
                        _buildUnitOption(
                          label: 'Kg',
                          sublabel: 'Kiloan',
                          value: 'KILOAN',
                          controller: controller,
                        ),
                        const SizedBox(width: 8),
                        _buildUnitOption(
                          label: 'Pcs',
                          sublabel: 'Satuan',
                          value: 'SATUAN',
                          controller: controller,
                        ),
                        const SizedBox(width: 8),
                        _buildUnitOption(
                          label: 'Meter',
                          sublabel: 'Panjang',
                          value: 'METER',
                          controller: controller,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 3. Harga per Satuan
                  Obx(() {
                    String unitLabel = 'kg';
                    if (controller.selectedUnitType.value == 'SATUAN') {
                      unitLabel = 'pcs';
                    } else if (controller.selectedUnitType.value == 'METER') {
                      unitLabel = 'meter';
                    }

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Harga (per $unitLabel) *',
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 6),
                        TextFormField(
                          controller: controller.priceController,
                          keyboardType: TextInputType.number,
                          textInputAction: TextInputAction.next,
                          maxLength: 9,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          decoration: InputDecoration(
                            hintText: '7.000',
                            counterText: '',
                            prefixIcon: const Padding(
                              padding: EdgeInsets.fromLTRB(16, 0, 8, 0),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'Rp',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            prefixIconConstraints:
                                const BoxConstraints(minWidth: 0, minHeight: 0),
                            suffixText: '/ $unitLabel',
                          ),
                          validator: (val) {
                            if (val == null || val.trim().isEmpty) {
                              return 'Harga wajib diisi';
                            }
                            final n = num.tryParse(
                                val.replaceAll(RegExp(r'\D'), ''));
                            if (n == null || n <= 0) {
                              return 'Masukkan nominal harga yang valid';
                            }
                            if (n > 100000000) {
                              return 'Harga maksimal Rp 100.000.000';
                            }
                            return null;
                          },
                        ),
                      ],
                    );
                  }),
                  const SizedBox(height: 16),

                  // 4. Lama Pengerjaan (Angka + Satuan Jam / Hari)
                  const Text(
                    'Lama Pengerjaan *',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Durasi Angka
                      Expanded(
                        flex: 2,
                        child: TextFormField(
                          controller: controller.durationController,
                          keyboardType: TextInputType.number,
                          textInputAction: TextInputAction.next,
                          maxLength: 3,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          decoration: const InputDecoration(
                            hintText: '2',
                            counterText: '',
                          ),
                          validator: (val) {
                            if (val == null || val.trim().isEmpty) {
                              return 'Wajib diisi';
                            }
                            final n = int.tryParse(val.trim());
                            if (n == null || n <= 0) {
                              return 'Harus > 0';
                            }
                            if (n > 999) {
                              return 'Maks 999';
                            }
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: 10),

                      // Pilihan Satuan Waktu (Jam / Hari)
                      Expanded(
                        flex: 2,
                        child: Obx(
                          () => Container(
                            height: 52,
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AppColors.inputBorder),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                value: controller.selectedDurationUnit.value,
                                isExpanded: true,
                                icon: const Icon(Icons.arrow_drop_down_rounded),
                                items: const [
                                  DropdownMenuItem(
                                    value: 'HARI',
                                    child: Text('Hari',
                                        style: TextStyle(
                                            fontWeight: FontWeight.w600)),
                                  ),
                                  DropdownMenuItem(
                                    value: 'JAM',
                                    child: Text('Jam',
                                        style: TextStyle(
                                            fontWeight: FontWeight.w600)),
                                  ),
                                ],
                                onChanged: (val) {
                                  if (val != null) {
                                    controller.selectedDurationUnit.value = val;
                                  }
                                },
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // 5. Keterangan Layanan
                  const Text(
                    'Keterangan Layanan (Opsional)',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: controller.descController,
                    maxLines: 2,
                    maxLength: 150,
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.done,
                    decoration: const InputDecoration(
                      hintText:
                          'Cuci bersih, pewangi premium, setrika uap, packing rapi',
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Submit Button
                  Obx(
                    () => ElevatedButton(
                      onPressed: controller.isSaving.value
                          ? null
                          : () {
                              if (isEditing) {
                                controller.updateService(service.id);
                              } else {
                                controller.addService();
                              }
                            },
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: controller.isSaving.value
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              isEditing ? 'Simpan Perubahan' : 'Tambah Layanan',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                    ),
                  ),

                  // Delete Option (Only when editing)
                  if (isEditing) ...[
                    const SizedBox(height: 12),
                    TextButton.icon(
                      onPressed: controller.isSaving.value
                          ? null
                          : () {
                              Get.dialog(
                                Dialog(
                                  backgroundColor: AppColors.surface,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.all(22.0),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        const Text(
                                          'Hapus Layanan?',
                                          style: TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.w800,
                                            color: AppColors.textPrimary,
                                            letterSpacing: -0.3,
                                          ),
                                        ),
                                        const SizedBox(height: 12),
                                        Text(
                                          'Apakah Anda yakin ingin menghapus layanan "${service.name}"?',
                                          style: const TextStyle(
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
                                                onPressed: () => Get.back(),
                                                style: OutlinedButton.styleFrom(
                                                  padding: const EdgeInsets
                                                      .symmetric(vertical: 12),
                                                  side: const BorderSide(
                                                      color: AppColors.border),
                                                  shape: RoundedRectangleBorder(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            12),
                                                  ),
                                                ),
                                                child: const Text(
                                                  'Batal',
                                                  style: TextStyle(
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.w600,
                                                    color:
                                                        AppColors.textSecondary,
                                                  ),
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 10),
                                            Expanded(
                                              child: ElevatedButton(
                                                onPressed: () async {
                                                  Get.back(); // Tutup dialog
                                                  Get.back(); // Tutup sheet form
                                                  await controller.deleteService(
                                                    service.id,
                                                    service.name,
                                                  );
                                                },
                                                style: ElevatedButton.styleFrom(
                                                  backgroundColor:
                                                      AppColors.danger,
                                                  foregroundColor: Colors.white,
                                                  padding: const EdgeInsets
                                                      .symmetric(vertical: 12),
                                                  elevation: 0,
                                                  shape: RoundedRectangleBorder(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            12),
                                                  ),
                                                ),
                                                child: const Text(
                                                  'Ya, Hapus',
                                                  style: TextStyle(
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.bold,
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
                            },
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        size: 18,
                        color: AppColors.danger,
                      ),
                      label: const Text(
                        'Hapus Layanan Ini',
                        style: TextStyle(
                          color: AppColors.danger,
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
      isScrollControlled: true,
    );
  }

  static Widget _buildUnitOption({
    required String label,
    required String sublabel,
    required String value,
    required ServiceController controller,
  }) {
    final isSelected = controller.selectedUnitType.value == value;

    return Expanded(
      child: InkWell(
        onTap: () => controller.selectedUnitType.value = value,
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primaryContainer : AppColors.background,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? AppColors.primary : AppColors.border,
              width: isSelected ? 1.8 : 1.0,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: isSelected ? AppColors.primary : AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                sublabel,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                  color:
                      isSelected ? AppColors.primaryDark : AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
