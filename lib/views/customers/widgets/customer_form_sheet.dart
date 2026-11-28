import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../../../controllers/customer_controller.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/whatsapp_helper.dart';
import '../../../models/customer_model.dart';

class CustomerFormSheet {
  static Future<void> show(
    BuildContext context,
    CustomerController controller, [
    CustomerModel? customer,
  ]) async {
    final isEditing = customer != null;
    if (isEditing) {
      controller.prepareEdit(customer);
    } else {
      controller.resetForm();
    }

    await Get.bottomSheet(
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
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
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
                        isEditing
                            ? 'Edit Data Pelanggan'
                            : 'Tambah Pelanggan Baru',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () {
                          FocusScope.of(context).unfocus();
                          FocusManager.instance.primaryFocus?.unfocus();
                          SystemChannels.textInput.invokeMethod('TextInput.hide');
                          Get.back();
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Name Input
                  const Text(
                    'Nama Pelanggan *',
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
                    maxLength: 30,
                    decoration: const InputDecoration(
                      hintText: 'Contoh: Bu Siti',
                      counterText: '',
                    ),
                    validator: (val) {
                      if (val == null || val.trim().isEmpty) {
                        return 'Nama pelanggan wajib diisi';
                      }
                      if (val.trim().length > 30) {
                        return 'Nama pelanggan maksimal 30 karakter';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  // Phone Input
                  const Text(
                    'Nomor WhatsApp / HP *',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: controller.phoneController,
                    keyboardType: TextInputType.phone,
                    textInputAction: TextInputAction.next,
                    maxLength: 15,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                    ],
                    decoration: const InputDecoration(
                      hintText: '081234567890',
                      counterText: '',
                    ),
                    validator: (val) {
                      if (val == null || val.trim().isEmpty) {
                        return 'Nomor telepon wajib diisi';
                      }
                      final digits = val.replaceAll(RegExp(r'\D'), '');
                      if (!digits.startsWith('08') &&
                          !digits.startsWith('628')) {
                        return 'Awali nomor dengan 08 atau 628';
                      }
                      final local08 = WhatsAppHelper.to08(digits);
                      if (local08.length < 10) {
                        return 'Nomor HP minimal 10 digit';
                      }
                      if (local08.length > 14) {
                        return 'Nomor HP maksimal 14 digit';
                      }
                      final duplicate = controller.findDuplicateCustomer(
                        digits,
                        excludeId: customer?.id,
                      );
                      if (duplicate != null) {
                        return 'Nomor sudah terdaftar atas nama "${duplicate.name}"';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  // Address Input
                  const Text(
                    'Alamat (Opsional)',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: controller.addressController,
                    textInputAction: TextInputAction.done,
                    textCapitalization: TextCapitalization.sentences,
                    maxLength: 150,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      hintText: 'Alamat lengkap atau patokan lokasi',
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Submit Button
                  Obx(
                    () => ElevatedButton(
                      onPressed: controller.isSaving.value
                          ? null
                          : () {
                              FocusScope.of(context).unfocus();
                              FocusManager.instance.primaryFocus?.unfocus();
                              SystemChannels.textInput
                                  .invokeMethod('TextInput.hide');
                              if (isEditing) {
                                controller.updateCustomer(customer.id);
                              } else {
                                controller.addCustomer();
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
                              isEditing
                                  ? 'Simpan Perubahan'
                                  : 'Tambah Pelanggan',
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
                              FocusScope.of(context).unfocus();
                              FocusManager.instance.primaryFocus?.unfocus();
                              SystemChannels.textInput
                                  .invokeMethod('TextInput.hide');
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
                                          'Hapus Pelanggan?',
                                          style: TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.w800,
                                            color: AppColors.textPrimary,
                                            letterSpacing: -0.3,
                                          ),
                                        ),
                                        const SizedBox(height: 12),
                                        Text(
                                          'Apakah Anda yakin ingin menghapus pelanggan "${customer.name}"? Data transaksi terkait mungkin terpengaruh.',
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
                                                  await controller
                                                      .deleteCustomer(
                                                    customer.id,
                                                    customer.name,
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
                        'Hapus Pelanggan Ini',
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

    // Pastikan keyboard selalu tertutup saat bottom sheet ditutup
    FocusManager.instance.primaryFocus?.unfocus();
    SystemChannels.textInput.invokeMethod('TextInput.hide');
  }
}
