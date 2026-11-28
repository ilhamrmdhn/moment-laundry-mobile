import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';
import '../core/constants/app_colors.dart';
import '../core/utils/snackbar_helper.dart';
import '../models/transaction_model.dart';
import '../routes/app_routes.dart';
import '../services/printer_service.dart';

class PrinterController extends GetxController with WidgetsBindingObserver {
  final RxBool isBluetoothEnabled = false.obs;
  final RxBool isScanning = false.obs;
  final RxBool isConnected = false.obs;
  final RxBool isPrinting = false.obs;
  final RxBool isConnecting = false.obs;
  final RxString connectingMac = ''.obs;
  final RxBool hasBluetoothPermission = true.obs;

  final RxString connectedDeviceName = ''.obs;
  final RxString connectedDeviceMac = ''.obs;

  final RxList<BluetoothInfo> pairedDevices = <BluetoothInfo>[].obs;

  // Struk & Hardware Configurations
  final RxString paperSize = '58'.obs; // '58' or '80'

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    _initPrinter();
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    super.onClose();
  }

  Future<void> _initPrinter() async {
    final settings = await PrinterService.loadSettings();
    paperSize.value = settings[PrinterService.keyPaperSize] ?? '58';

    final savedMac = settings[PrinterService.keyPrinterMac] as String? ?? '';
    final savedName = settings[PrinterService.keyPrinterName] as String? ?? '';

    // 1. Periksa izin Bluetooth (Perangkat di sekitar) terlebih dahulu sebelum mengakses hardware
    final permOk = await PrinterService.isBluetoothPermissionGranted();
    hasBluetoothPermission.value = permOk;

    if (!permOk) {
      final reqStatus = await PrinterService.requestBluetoothPermissions();
      hasBluetoothPermission.value = reqStatus.isGranted;
      if (!hasBluetoothPermission.value) {
        // Jangan tampilkan dialog popup, panduan langsung diarahkan di kartu utama layar
        return;
      }
    }

    // 2. Cek status bluetooth & printer setelah izin aktif
    isBluetoothEnabled.value = await PrinterService.isBluetoothEnabled();
    final connected = await PrinterService.isConnected();
    isConnected.value = connected;

    if (connected && savedMac.isNotEmpty) {
      connectedDeviceMac.value = savedMac;
      connectedDeviceName.value =
          savedName.isNotEmpty ? savedName : 'Printer Thermal';
    } else if (!connected && savedMac.isNotEmpty && isBluetoothEnabled.value) {
      // Coba sambungkan otomatis ke printer terakhir
      await connectByMac(savedMac, deviceName: savedName);
    }

    // Pindai otomatis daftar perangkat terpasang setelah tampilan siap
    WidgetsBinding.instance.addPostFrameCallback((_) {
      scanDevices(userInitiated: false);
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Saat kasir kembali dari Pengaturan HP, otomatis periksa izin dan pindai ulang
      _checkPermissionAndRefresh();
    }
  }

  Future<void> _checkPermissionAndRefresh() async {
    final permOk = await PrinterService.isBluetoothPermissionGranted();
    hasBluetoothPermission.value = permOk;
    if (permOk) {
      isBluetoothEnabled.value = await PrinterService.isBluetoothEnabled();
      scanDevices(userInitiated: false);
    }
  }

  /// Langsung buka menu perizinan aplikasi di Pengaturan HP tanpa pop-up dialog
  void openPermissionSettings() {
    openAppSettings();
  }

  static const MethodChannel _settingsChannel =
      MethodChannel('com.moment.laundry/settings');

  /// Langsung buka menu pengaturan Bluetooth sistem HP untuk pairing printer thermal
  Future<void> openBluetoothSettings() async {
    if (Platform.isAndroid) {
      try {
        await _settingsChannel.invokeMethod('openBluetoothSettings');
      } catch (e) {
        debugPrint('Gagal membuka pengaturan Bluetooth via native channel: $e');
        SnackbarHelper.info(
          'Silakan buka menu Pengaturan HP > Bluetooth untuk memasangkan (pair) printer kasir Anda.',
          title: 'Buka Bluetooth HP',
          duration: const Duration(seconds: 4),
        );
      }
    } else {
      openAppSettings();
    }
  }

  DateTime? _lastScanTime;

  /// Pindai perangkat Bluetooth yang terpasang
  Future<void> scanDevices({bool userInitiated = false}) async {
    // 1. Guard anti-spam: jika sedang memindai atau sedang menghubungkan, abaikan
    if (isScanning.value || isConnecting.value) return;

    // 2. Cooldown debounce (minimal 1 detik antar-pemindaian)
    final now = DateTime.now();
    if (_lastScanTime != null &&
        now.difference(_lastScanTime!).inMilliseconds < 1000) {
      return;
    }
    _lastScanTime = now;

    isScanning.value = true;
    try {
      // LANGKAH 1: Pastikan izin Bluetooth (Perangkat di sekitar) sudah aktif
      final permOk = await PrinterService.isBluetoothPermissionGranted();
      if (!permOk) {
        hasBluetoothPermission.value = false;
        final reqStatus = await PrinterService.requestBluetoothPermissions();
        hasBluetoothPermission.value = reqStatus.isGranted;
        if (!hasBluetoothPermission.value) {
          return;
        }
      } else {
        hasBluetoothPermission.value = true;
      }

      // LANGKAH 2: Cek apakah Bluetooth hardware HP menyala
      isBluetoothEnabled.value = await PrinterService.isBluetoothEnabled();
      if (!isBluetoothEnabled.value) {
        isConnected.value = false;
        if (userInitiated) {
          SnackbarHelper.warning(
            'Silakan aktifkan Bluetooth di HP Anda terlebih dahulu.',
            title: 'Bluetooth Mati',
          );
        }
        return;
      }

      // LANGKAH 3: Ambil daftar perangkat Bluetooth paired
      final devices = await PrinterService.getPairedDevices();
      pairedDevices.value = devices;

      if (userInitiated) {
        if (devices.isEmpty) {
          SnackbarHelper.info(
            'Belum ada printer thermal yang dipasangkan (paired) di Bluetooth HP ini. Silakan pasangkan di menu Bluetooth HP Anda terlebih dahulu.',
            title: 'Tidak Ada Printer Terpasang',
            duration: const Duration(seconds: 4),
          );
        } else {
          SnackbarHelper.success(
            'Ditemukan ${devices.length} perangkat Bluetooth terpasang.',
            title: 'Pemindaian Berhasil',
            duration: const Duration(seconds: 2),
          );
        }
      }

      // 4. Jaga stabilitas koneksi:
      if (!isConnected.value) {
        final connected = await PrinterService.isConnected();
        isConnected.value = connected;
        if (!connected && connectedDeviceMac.value.isNotEmpty) {
          await connectByMac(connectedDeviceMac.value,
              deviceName: connectedDeviceName.value);
        }
      }
    } catch (e) {
      debugPrint('Error scanDevices: $e');
    } finally {
      isScanning.value = false;
    }
  }

  /// Sambungkan ke perangkat dari daftar pengaturan printer (dengan notifikasi)
  Future<bool> connectDevice(BluetoothInfo device) async {
    return await connectByMac(device.macAdress,
        deviceName: device.name, showFeedback: true);
  }

  /// Sambungkan langsung via MAC Address
  Future<bool> connectByMac(
    String mac, {
    String? deviceName,
    bool showFeedback = false,
  }) async {
    if (mac.isEmpty) return false;
    if (isConnecting.value) return false;

    isConnecting.value = true;
    connectingMac.value = mac;

    try {
      final success = await PrinterService.connect(mac, deviceName: deviceName);
      isConnected.value = success;
      if (success) {
        connectedDeviceMac.value = mac;
        connectedDeviceName.value = (deviceName != null && deviceName.isNotEmpty)
            ? deviceName
            : 'Printer Thermal';
        if (showFeedback) {
          SnackbarHelper.success(
            'Berhasil tersambung ke ${connectedDeviceName.value}',
            title: 'Printer Terhubung',
          );
        }
      } else {
        if (showFeedback) {
          SnackbarHelper.error(
            'Pastikan printer thermal menyala dan berada dalam jangkauan.',
            title: 'Gagal Tersambung',
          );
        }
      }
      return success;
    } catch (e) {
      debugPrint('[Printer Error]: $e');
      if (showFeedback) {
        SnackbarHelper.error(
          'Gagal menyambung ke printer. Pastikan Bluetooth aktif dan printer dalam jangkauan.',
          title: 'Koneksi Gagal',
        );
      }
      return false;
    } finally {
      isConnecting.value = false;
      connectingMac.value = '';
    }
  }

  /// Putuskan koneksi
  Future<void> disconnect() async {
    try {
      await PrinterService.disconnect();
      isConnected.value = false;
      connectedDeviceName.value = '';
      connectedDeviceMac.value = '';
      SnackbarHelper.info(
        'Koneksi ke printer Bluetooth telah diputus.',
        title: 'Printer Terputus',
      );
    } catch (_) {}
  }

  /// Set dan simpan ukuran kertas secara otomatis
  Future<void> setPaperSize(String size) async {
    paperSize.value = size;
    await PrinterService.saveSettings(paperSize: size);
  }

  /// Simpan pengaturan ukuran kertas (manual fallback)
  Future<void> saveSettings() async {
    await PrinterService.saveSettings(
      paperSize: paperSize.value,
    );

    SnackbarHelper.success(
      'Ukuran kertas ${paperSize.value} mm berhasil disimpan.',
      title: 'Pengaturan Disimpan',
    );
  }

  /// Pastikan printer terhubung sebelum cetak
  Future<bool> _ensureConnection() async {
    // 1. Jika MAC tersimpan di memory masih kosong, muat dari SharedPreferences
    if (connectedDeviceMac.value.isEmpty) {
      final settings = await PrinterService.loadSettings();
      final savedMac = settings[PrinterService.keyPrinterMac] as String? ?? '';
      final savedName = settings[PrinterService.keyPrinterName] as String? ?? '';
      if (savedMac.isNotEmpty) {
        connectedDeviceMac.value = savedMac;
        connectedDeviceName.value =
            savedName.isNotEmpty ? savedName : 'Printer Thermal';
      }
    }

    final targetMac = connectedDeviceMac.value;
    final targetName = connectedDeviceName.value;

    // 2. Cek apakah koneksi Bluetooth socket masih aktif
    final connected = await PrinterService.isConnected();
    if (connected) {
      isConnected.value = true;
      return true;
    }

    // 3. Jika sedang idle / sleep, bangunkan & sambungkan ulang secara otomatis (hingga 2 kali)
    if (targetMac.isNotEmpty) {
      for (int attempt = 1; attempt <= 2; attempt++) {
        final retry = await connectByMac(targetMac, deviceName: targetName);
        if (retry) {
          isConnected.value = true;
          return true;
        }
        if (attempt < 2) {
          await Future.delayed(const Duration(milliseconds: 500));
        }
      }
    }

    final isAlreadyOnSettings = Get.currentRoute == AppRoutes.printerSettings;

    SnackbarHelper.warning(
      isAlreadyOnSettings
          ? 'Silakan sambungkan printer Bluetooth dari daftar perangkat di atas terlebih dahulu.'
          : 'Sambungkan printer thermal Bluetooth Anda di Pengaturan Printer.',
      title: 'Printer Belum Terhubung',
      duration: const Duration(seconds: 4),
      mainButton: isAlreadyOnSettings
          ? null
          : TextButton(
              onPressed: () => Get.toNamed(AppRoutes.printerSettings),
              child: const Text(
                'Atur Printer',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: AppColors.warningDark,
                ),
              ),
            ),
    );
    return false;
  }

  /// Kirim data bytes ke printer dengan auto-recovery jika socket stale / sleep
  Future<bool> _sendBytesWithRetry(List<int> bytes) async {
    bool result = await PrintBluetoothThermal.writeBytes(bytes);
    if (!result && connectedDeviceMac.value.isNotEmpty) {
      // Socket Bluetooth mungkin stale karena idle/sleep mode printer.
      // Sambungkan ulang secara transparan dan kirim sekali lagi.
      debugPrint('writeBytes failed, reconnecting sleeping printer...');
      final reconnected = await connectByMac(connectedDeviceMac.value,
          deviceName: connectedDeviceName.value);
      if (reconnected) {
        await Future.delayed(const Duration(milliseconds: 300));
        result = await PrintBluetoothThermal.writeBytes(bytes);
      }
    }
    return result;
  }

  /// CETAK STRUK TRANSAKSI LENGKAP (Nota Kasir)
  Future<bool> printReceipt(
    TransactionModel tx, {
    String? storeName,
    String? storeAddress,
    String? storePhone,
  }) async {
    isPrinting.value = true;
    try {
      if (!await _ensureConnection()) return false;

      final bytes = await PrinterService.generateReceiptBytes(
        transaction: tx,
        storeName: storeName,
        storeAddress: storeAddress,
        storePhone: storePhone,
        paperSize: paperSize.value,
      );

      final bool result = await _sendBytesWithRetry(bytes);
      if (result) {
        SnackbarHelper.success(
          'Nota ${tx.invoiceNumber} berhasil dikirim ke printer thermal.',
          title: 'Struk Dicetak',
        );
      } else {
        SnackbarHelper.error(
          'Printer tidak merespons perintah cetak.',
          title: 'Gagal Mencetak',
        );
      }
      return result;
    } catch (e) {
      debugPrint('[Printer Print Error]: $e');
      SnackbarHelper.error(
        'Terjadi kendala saat mencetak struk. Pastikan kertas terpasang dan printer menyala.',
        title: 'Gagal Mencetak',
      );
      return false;
    } finally {
      isPrinting.value = false;
    }
  }

  /// CETAK UJI COBA (Test Print)
  Future<bool> printTest() async {
    isPrinting.value = true;
    try {
      if (!await _ensureConnection()) return false;

      final bytes = await PrinterService.generateTestReceiptBytes(
        paperSize: paperSize.value,
        printerName: connectedDeviceName.value,
      );

      final bool result = await _sendBytesWithRetry(bytes);
      if (result) {
        SnackbarHelper.success(
          'Printer thermal merespons dan berhasil mencetak kertas uji coba.',
          title: 'Uji Coba Berhasil',
        );
      } else {
        SnackbarHelper.error(
          'Printer tidak mencetak data.',
          title: 'Uji Coba Gagal',
        );
      }
      return result;
    } catch (e) {
      debugPrint('[Printer Test Print Error]: $e');
      SnackbarHelper.error(
        'Gagal mencetak uji coba. Pastikan printer terhubung dan kertas terisi.',
        title: 'Gagal Uji Coba',
      );
      return false;
    } finally {
      isPrinting.value = false;
    }
  }
}

