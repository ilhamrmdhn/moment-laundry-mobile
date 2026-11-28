import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../controllers/printer_controller.dart';
import '../../../core/constants/app_colors.dart';

class PrinterDeviceList extends StatelessWidget {
  final PrinterController controller;

  const PrinterDeviceList({
    super.key,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Perangkat Bluetooth Terpasang',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            Obx(() {
              final isScanning = controller.isScanning.value;
              return TextButton.icon(
                onPressed: isScanning
                    ? null
                    : () => controller.scanDevices(userInitiated: true),
                style: TextButton.styleFrom(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  foregroundColor: AppColors.primary,
                ),
                icon: isScanning
                    ? const SizedBox(
                        width: 12,
                        height: 12,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.primary,
                        ),
                      )
                    : const Icon(Icons.refresh_rounded, size: 16),
                label: Text(
                  isScanning ? 'Memindai...' : 'Pindai Ulang',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              );
            }),
          ],
        ),
        const SizedBox(height: 6),
        Obx(() {
          final devices = controller.pairedDevices;
          final connectedMac = controller.connectedDeviceMac.value;

          if (devices.isEmpty) {
            if (controller.isScanning.value) {
              return Container(
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                  boxShadow: AppColors.cardShadow,
                ),
                child: const Center(
                  child: Column(
                    children: [
                      SizedBox(
                        width: 28,
                        height: 28,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: AppColors.primary,
                        ),
                      ),
                      SizedBox(height: 12),
                      Text(
                        'Memindai printer Bluetooth terpasang...',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }

            final hasPermission =
                controller.hasBluetoothPermission.value;

            return Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: hasPermission
                      ? AppColors.border
                      : AppColors.warning.withValues(alpha: 0.5),
                  width: hasPermission ? 1 : 1.5,
                ),
                boxShadow: AppColors.cardShadow,
              ),
              child: Center(
                child: Column(
                  children: [
                    Icon(
                      hasPermission
                          ? Icons.bluetooth_searching_rounded
                          : Icons.security_rounded,
                      size: 42,
                      color: hasPermission
                          ? AppColors.textMuted
                          : AppColors.warningDark,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      hasPermission
                          ? 'Belum Ada Printer Bluetooth Terdeteksi'
                          : 'Izin "Perangkat di Sekitar" Belum Aktif',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: hasPermission
                            ? AppColors.textPrimary
                            : AppColors.warningDark,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      hasPermission
                          ? 'Pastikan printer thermal sudah dipasangkan (paired) di menu Bluetooth HP Anda terlebih dahulu agar terdeteksi.'
                          : 'Agar printer thermal dapat terdeteksi, silakan klik tombol di bawah, buka menu "Izin Aplikasi" pada Pengaturan HP Anda, lalu pilih IZINKAN pada perizinan "Perangkat di sekitar" (Nearby devices).',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.45,
                        color: hasPermission
                            ? AppColors.textMuted
                            : AppColors.textSecondary,
                      ),
                    ),
                    if (!hasPermission) ...[
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        onPressed: () =>
                            controller.openPermissionSettings(),
                        icon: const Icon(
                          Icons.settings_rounded,
                          size: 18,
                        ),
                        label: const Text(
                          'Buka Pengaturan Izin HP',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.warningDark,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 20, vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          }

          return Container(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: devices.length,
              separatorBuilder: (context, index) =>
                  const Divider(height: 1),
              itemBuilder: (context, index) {
                final device = devices[index];
                final isThisConnected =
                    device.macAdress == connectedMac &&
                        controller.isConnected.value;
                final isThisConnecting =
                    device.macAdress == controller.connectingMac.value &&
                        controller.isConnecting.value;
                final anyConnecting = controller.isConnecting.value;

                return ListTile(
                  onTap: (isThisConnected || anyConnecting)
                      ? null
                      : () => controller.connectDevice(device),
                  leading: CircleAvatar(
                    backgroundColor: isThisConnected
                        ? AppColors.successContainer
                        : AppColors.primaryContainer,
                    child: Icon(
                      Icons.print_rounded,
                      size: 20,
                      color: isThisConnected
                          ? AppColors.success
                          : AppColors.primary,
                    ),
                  ),
                  title: Text(
                    device.name.isNotEmpty
                        ? device.name
                        : 'Perangkat Tanpa Nama',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  subtitle: Text(
                    device.macAdress,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  trailing: SizedBox(
                    width: 104,
                    child: isThisConnected
                        ? const Align(
                            alignment: Alignment.centerRight,
                            child: Chip(
                              label: Text(
                                'Terhubung',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.success,
                                ),
                              ),
                              backgroundColor: AppColors.successContainer,
                              padding: EdgeInsets.zero,
                            ),
                          )
                        : isThisConnecting
                            ? OutlinedButton.icon(
                                onPressed: null,
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.primary,
                                  side: const BorderSide(
                                      color: AppColors.primary),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 6),
                                  shape: RoundedRectangleBorder(
                                    borderRadius:
                                        BorderRadius.circular(10),
                                  ),
                                ),
                                icon: const SizedBox(
                                  width: 12,
                                  height: 12,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppColors.primary,
                                  ),
                                ),
                                label: const Text(
                                  'Koneksi...',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.primary,
                                  ),
                                ),
                              )
                            : OutlinedButton(
                                onPressed: anyConnecting
                                    ? null
                                    : () =>
                                        controller.connectDevice(device),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.primary,
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 6),
                                  shape: RoundedRectangleBorder(
                                    borderRadius:
                                        BorderRadius.circular(10),
                                  ),
                                ),
                                child: const Text('Hubungkan',
                                    style: TextStyle(fontSize: 12)),
                              ),
                  ),
                );
              },
            ),
          );
        }),
      ],
    );
  }
}
