import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/auth_controller.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_icons.dart';
import '../../core/utils/snackbar_helper.dart';
import '../../services/receipt_settings_service.dart';
import '../widgets/admin_access_denied_scaffold.dart';

class ReceiptSettingsView extends StatefulWidget {
  const ReceiptSettingsView({super.key});

  @override
  State<ReceiptSettingsView> createState() => _ReceiptSettingsViewState();
}

class _ReceiptSettingsViewState extends State<ReceiptSettingsView> {
  late final TextEditingController _termsController;
  final RxString _liveTerms = ''.obs;
  final RxBool _isSaving = false.obs;

  @override
  void initState() {
    super.initState();
    final currentTerms = ReceiptSettingsService.terms.value;
    _termsController = TextEditingController(text: currentTerms);
    _liveTerms.value = currentTerms;

    _termsController.addListener(() {
      _liveTerms.value = _termsController.text;
    });
  }

  @override
  void dispose() {
    _termsController.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    if (_termsController.text.trim().isEmpty) {
      SnackbarHelper.warning(
        'Syarat & ketentuan nota tidak boleh kosong. Gunakan tombol Reset Default jika ingin memakai template resmi.',
        title: 'Catatan Kosong',
      );
      return;
    }

    _isSaving.value = true;
    final success = await ReceiptSettingsService.saveReceiptTerms(_termsController.text);
    _isSaving.value = false;

    if (success) {
      SnackbarHelper.success(
        'Catatan & syarat ketentuan nota WhatsApp telah diperbarui.',
        title: 'Berhasil Disimpan',
      );
    } else {
      SnackbarHelper.error(
        'Terjadi kendala saat menyimpan pengaturan.',
        title: 'Gagal Menyimpan',
      );
    }
  }

  void _handleReset() {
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
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Kembalikan ke Default?',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Catatan akan dikembalikan ke 6 poin syarat & ketentuan standar laundry resmi.',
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
                      onPressed: () => Get.back(),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        side: const BorderSide(color: AppColors.border),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'Batal',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () async {
                        Get.back();
                        await ReceiptSettingsService.resetToDefault();
                        _termsController.text =
                            ReceiptSettingsService.defaultTerms;
                        _liveTerms.value = ReceiptSettingsService.defaultTerms;
                        SnackbarHelper.info(
                          'Catatan nota dikembalikan ke template resmi standar laundry.',
                          title: 'Dipulihkan ke Standar',
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'Ya, Pulihkan',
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
  }

  @override
  Widget build(BuildContext context) {
    final authController = Get.find<AuthController>();

    // Proteksi Hak Akses (Khusus Admin / Pemilik Toko)
    if (!authController.isAdmin) {
      return const AdminAccessDeniedScaffold(
        title: 'Catatan Nota',
        featureName: 'Pengaturan Catatan & Ketentuan Nota',
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Catatan & Ketentuan Nota'),
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.border)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: SafeArea(
          child: Obx(
            () => SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _isSaving.value ? null : _handleSave,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: _isSaving.value
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text(
                        'Simpan Perubahan',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
            ),
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Form Input Edit Catatan
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
                boxShadow: AppColors.cardShadow,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.edit_note_rounded,
                          size: 20, color: AppColors.primary),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Poin Syarat & Ketentuan',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        onPressed: _handleReset,
                        icon: const Icon(Icons.restore_rounded, size: 16),
                        label: const Text(
                          'Reset Default',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          backgroundColor: Colors.white,
                          side: const BorderSide(
                              color: AppColors.primary, width: 1.5),
                          elevation: 1,
                          shadowColor: AppColors.primary.withValues(alpha: 0.2),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 7),
                          minimumSize: const Size(0, 34),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Anda dapat menyesuaikan nomor, besaran ganti rugi maksimal, atau menambahkan aturan khusus outlet Anda.',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _termsController,
                    maxLines: null,
                    minLines: 8,
                    maxLength: 1000,
                    style: const TextStyle(
                      fontSize: 13,
                      height: 1.5,
                      color: AppColors.textPrimary,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Tuliskan poin-poin syarat & ketentuan nota...',
                      filled: true,
                      fillColor: AppColors.background,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: AppColors.border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: AppColors.border),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide:
                            const BorderSide(color: AppColors.primary, width: 1.5),
                      ),
                      contentPadding: const EdgeInsets.all(16),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Header Pratinjau
            Row(
              children: [
                AppIcons.icon(
                  AppIcons.whatsapp,
                  size: 20,
                  color: const Color(0xFF25D366),
                ),
                const SizedBox(width: 8),
                const Text(
                  'Pratinjau Tampilan Pesan WhatsApp',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              'Tampilan nota transaksi yang akan diterima pelanggan saat kasir mengirim nota via WhatsApp:',
              style: TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 14),

            // WhatsApp Chat Bubble Simulator (Pratinjau Nota Transaksi & Catatan S&K)
            Obx(() {
              final sampleTx = ReceiptSettingsService.getSampleTransaction();
              final formattedMessage =
                  ReceiptSettingsService.formatReceiptMessage(
                tx: sampleTx,
                customTerms: _liveTerms.value,
              );

              return Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFEAE2), // WhatsApp Wallpaper Background Tint
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    constraints: const BoxConstraints(maxWidth: 500),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE7FFDB), // WhatsApp Green Chat Bubble
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(14),
                        topRight: Radius.circular(14),
                        bottomLeft: Radius.circular(2),
                        bottomRight: Radius.circular(14),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.08),
                          blurRadius: 4,
                          offset: const Offset(0, 1),
                        ),
                      ],
                    ),
                    child: SelectableText(
                      formattedMessage,
                      style: const TextStyle(
                        fontFamily: 'Roboto',
                        fontSize: 12.5,
                        height: 1.45,
                        color: Color(0xFF111B21),
                      ),
                    ),
                  ),
                ),
              );
            }),

            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}
