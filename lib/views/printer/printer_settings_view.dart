import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/printer_controller.dart';
import '../../core/constants/app_colors.dart';
import 'widgets/printer_connection_card.dart';
import 'widgets/printer_device_list.dart';
import 'widgets/printer_paper_selector.dart';

class PrinterSettingsView extends StatelessWidget {
  const PrinterSettingsView({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<PrinterController>();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Pengaturan Printer Thermal'),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () async {
            if (controller.isConnecting.value) return;
            await controller.scanDevices(userInitiated: true);
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(18.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1. Connection Status Card
                PrinterConnectionCard(controller: controller),
                const SizedBox(height: 24),

                // 2. Bluetooth Paired Devices List
                PrinterDeviceList(controller: controller),
                const SizedBox(height: 24),

                // 3. Konfigurasi Ukuran Kertas
                PrinterPaperSelector(controller: controller),
                const SizedBox(height: 28),

                // 4. Action: Uji Coba Cetak (Hanya aktif jika printer terhubung)
                Obx(() {
                  final isConnected = controller.isConnected.value;
                  final isPrinting = controller.isPrinting.value;

                  return OutlinedButton.icon(
                    onPressed: (isConnected && !isPrinting)
                        ? () => controller.printTest()
                        : null,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      disabledForegroundColor: AppColors.textMuted,
                      side: BorderSide(
                        color:
                            isConnected ? AppColors.primary : AppColors.border,
                      ),
                      backgroundColor: isConnected
                          ? AppColors.primaryContainer.withValues(alpha: 0.2)
                          : AppColors.surface,
                      minimumSize: const Size(double.infinity, 48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: isPrinting
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.primary,
                            ),
                          )
                        : Icon(
                            isConnected
                                ? Icons.print_rounded
                                : Icons.print_disabled_outlined,
                            size: 18,
                            color: isConnected
                                ? AppColors.primary
                                : AppColors.textMuted,
                          ),
                    label: Text(
                      isPrinting
                          ? 'Sedang Mencetak...'
                          : (isConnected
                              ? 'Uji Coba Cetak (Test Print)'
                              : 'Uji Coba Cetak (Printer Belum Terhubung)'),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: isConnected
                            ? AppColors.primary
                            : AppColors.textMuted,
                      ),
                    ),
                  );
                }),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
