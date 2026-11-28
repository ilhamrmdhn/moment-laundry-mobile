import 'dart:io';
import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/constants/app_config.dart';
import '../core/utils/currency_helper.dart';
import '../core/utils/whatsapp_helper.dart';
import '../models/transaction_model.dart';

class PrinterService {
  static const String keyPrinterMac = 'printer_mac';
  static const String keyPrinterName = 'printer_name';
  static const String keyPaperSize = 'printer_paper_size';

  // Default values
  static const String defaultPaperSize = '58'; // 58 mm

  /// Cek apakah izin Bluetooth (Perangkat di sekitar) sudah aktif
  static Future<bool> isBluetoothPermissionGranted() async {
    if (!Platform.isAndroid) return true;
    try {
      final connectStatus = await Permission.bluetoothConnect.status;
      return connectStatus.isGranted;
    } catch (_) {
      return false;
    }
  }

  /// Meminta izin Bluetooth di Android 12+ (BLUETOOTH_CONNECT & BLUETOOTH_SCAN)
  static Future<PermissionStatus> requestBluetoothPermissions() async {
    if (!Platform.isAndroid) return PermissionStatus.granted;
    try {
      final connectStatus = await Permission.bluetoothConnect.status;
      if (connectStatus.isGranted) return PermissionStatus.granted;

      final statuses = await [
        Permission.bluetoothConnect,
        Permission.bluetoothScan,
      ].request();

      return statuses[Permission.bluetoothConnect] ?? PermissionStatus.denied;
    } catch (e) {
      debugPrint('Error requestBluetoothPermissions: $e');
      return PermissionStatus.denied;
    }
  }

  /// Cek apakah Bluetooth di HP menyala
  static Future<bool> isBluetoothEnabled() async {
    try {
      return await PrintBluetoothThermal.bluetoothEnabled;
    } catch (_) {
      return false;
    }
  }

  /// Cek apakah printer saat ini terhubung
  static Future<bool> isConnected() async {
    try {
      return await PrintBluetoothThermal.connectionStatus;
    } catch (_) {
      return false;
    }
  }

  /// Ambil daftar perangkat Bluetooth yang sudah dipasangkan (paired)
  static Future<List<BluetoothInfo>> getPairedDevices() async {
    try {
      if (Platform.isAndroid) {
        final connectStatus = await Permission.bluetoothConnect.status;
        if (!connectStatus.isGranted) {
          debugPrint('getPairedDevices: BLUETOOTH_CONNECT not granted yet');
          return [];
        }
      }

      // Gunakan timeout agar tidak menggantung jika izin belum aktif di Android
      return await PrintBluetoothThermal.pairedBluetooths.timeout(
        const Duration(seconds: 4),
        onTimeout: () => [],
      );
    } catch (e) {
      debugPrint('Error getPairedDevices: $e');
      return [];
    }
  }

  /// Sambungkan ke printer via MAC Address
  static Future<bool> connect(String macAddress, {String? deviceName}) async {
    try {
      final bool status =
          await PrintBluetoothThermal.connect(macPrinterAddress: macAddress);
      if (status) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(keyPrinterMac, macAddress);
        if (deviceName != null && deviceName.isNotEmpty) {
          await prefs.setString(keyPrinterName, deviceName);
        }
      }
      return status;
    } catch (_) {
      return false;
    }
  }

  /// Putuskan koneksi printer
  static Future<bool> disconnect() async {
    try {
      return await PrintBluetoothThermal.disconnect;
    } catch (_) {
      return false;
    }
  }

  /// Load pengaturan tersimpan
  static Future<Map<String, dynamic>> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      keyPrinterMac: prefs.getString(keyPrinterMac) ?? '',
      keyPrinterName: prefs.getString(keyPrinterName) ?? '',
      keyPaperSize: prefs.getString(keyPaperSize) ?? defaultPaperSize,
    };
  }

  /// Simpan pengaturan printer
  static Future<void> saveSettings({
    required String paperSize,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(keyPaperSize, paperSize);
  }

  /// 1. GENERATE STRUK TRANSAKSI & PACKING (Struk Kerja Kasir)
  static Future<List<int>> generateReceiptBytes({
    required TransactionModel transaction,
    String? storeName,
    String? storeAddress,
    String? storePhone,
    String paperSize = '58',
  }) async {
    final profile = await CapabilityProfile.load();
    final pSize = paperSize == '80' ? PaperSize.mm80 : PaperSize.mm58;
    final generator = Generator(pSize, profile);
    List<int> bytes = [];

    final titleStore =
        (storeName?.isNotEmpty == true) ? storeName! : AppConfig.appName.toUpperCase();
    final addressStore = storeAddress ?? AppConfig.appAddress;
    final phoneStore = storePhone ?? '';

    // Header Toko
    bytes += generator.text(
      titleStore.toUpperCase(),
      styles: const PosStyles(
        align: PosAlign.center,
        bold: true,
        height: PosTextSize.size2,
        width: PosTextSize.size2,
      ),
    );
    if (addressStore.isNotEmpty) {
      for (final line in addressStore.split('\n')) {
        bytes += generator.text(
          line.trim(),
          styles: const PosStyles(align: PosAlign.center),
        );
      }
    }
    if (phoneStore.isNotEmpty) {
      bytes += generator.text(
        'Telp/WA: $phoneStore',
        styles: const PosStyles(align: PosAlign.center),
      );
    }

    bytes += generator.hr(ch: '=');

    final custName = transaction.customer?.name ?? 'Pelanggan Umum';
    final rawPhone = transaction.customer?.phone ?? '';
    final custPhone = rawPhone.isNotEmpty
        ? WhatsAppHelper.formatDisplayPhone(rawPhone)
        : '';

    // Nama Pelanggan dibuat Besar, Tebal & Lebar (Mudah dibaca kasir dari kejauhan)
    bytes += generator.feed(1);
    final upperCustName = custName.toUpperCase().trim();
    if (upperCustName.length <= 16) {
      bytes += generator.text(
        upperCustName,
        styles: const PosStyles(
          align: PosAlign.center,
          bold: true,
          height: PosTextSize.size2,
          width: PosTextSize.size2,
        ),
      );
    } else {
      // Jika nama panjang (> 16 karakter), pisahkan per kata agar tiap baris tetap proporsional besar & lebar
      final words = upperCustName.split(' ');
      String currentLine = '';
      for (final word in words) {
        if (currentLine.isEmpty) {
          currentLine = word;
        } else if ((currentLine.length + 1 + word.length) <= 16) {
          currentLine += ' $word';
        } else {
          bytes += generator.text(
            currentLine,
            styles: PosStyles(
              align: PosAlign.center,
              bold: true,
              height: PosTextSize.size2,
              width: currentLine.length <= 16
                  ? PosTextSize.size2
                  : PosTextSize.size1,
            ),
          );
          currentLine = word;
        }
      }
      if (currentLine.isNotEmpty) {
        bytes += generator.text(
          currentLine,
          styles: PosStyles(
            align: PosAlign.center,
            bold: true,
            height: PosTextSize.size2,
            width: currentLine.length <= 16
                ? PosTextSize.size2
                : PosTextSize.size1,
          ),
        );
      }
    }
    bytes += generator.feed(1);

    // Info Transaksi
    bytes += generator.row([
      PosColumn(text: 'Invoice', width: 3, styles: const PosStyles(bold: true)),
      PosColumn(
        text: transaction.invoiceNumber,
        width: 9,
        styles: const PosStyles(align: PosAlign.right, bold: true),
      ),
    ]);

    final dateStr = transaction.createdAt != null
        ? DateFormat('dd/MM/yyyy HH:mm').format(transaction.createdAt!.toLocal())
        : '-';

    bytes += generator.row([
      PosColumn(text: 'Tgl Masuk', width: 4),
      PosColumn(
        text: dateStr,
        width: 8,
        styles: const PosStyles(align: PosAlign.right),
      ),
    ]);

    if (transaction.estCompletedAt != null) {
      final estStr = DateFormat('dd/MM/yyyy HH:mm')
          .format(transaction.estCompletedAt!.toLocal());
      bytes += generator.row([
        PosColumn(text: 'Selesai', width: 4, styles: const PosStyles(bold: true)),
        PosColumn(
          text: estStr,
          width: 8,
          styles: const PosStyles(align: PosAlign.right, bold: true),
        ),
      ]);
    }

    if (custPhone.isNotEmpty) {
      bytes += generator.row([
        PosColumn(text: 'No. WA', width: 4),
        PosColumn(
          text: custPhone,
          width: 8,
          styles: const PosStyles(align: PosAlign.right),
        ),
      ]);
    }

    bytes += generator.hr(ch: '-');

    // Rincian Layanan Cucian
    bytes += generator.row([
      PosColumn(text: 'Layanan', width: 5, styles: const PosStyles(bold: true)),
      PosColumn(
        text: 'Qty',
        width: 3,
        styles: const PosStyles(align: PosAlign.center, bold: true),
      ),
      PosColumn(
        text: 'Total',
        width: 4,
        styles: const PosStyles(align: PosAlign.right, bold: true),
      ),
    ]);
    bytes += generator.hr(ch: '-');

    final items = transaction.items ?? [];
    if (items.isNotEmpty) {
      for (final item in items) {
        final svcName = item.service?.name ?? 'Layanan Laundry';
        final qtyStr = item.formattedQuantity;
        final unit = item.service?.unitDisplayName ?? '';
        final subtotalStr = CurrencyHelper.formatRupiah(item.subtotal);

        bytes += generator.text(svcName, styles: const PosStyles(bold: true));
        bytes += generator.row([
          PosColumn(
            text: '@${CurrencyHelper.formatRupiah(item.historicalUnitPrice)}',
            width: 5,
          ),
          PosColumn(
            text: '$qtyStr $unit',
            width: 3,
            styles: const PosStyles(align: PosAlign.center),
          ),
          PosColumn(
            text: subtotalStr,
            width: 4,
            styles: const PosStyles(align: PosAlign.right),
          ),
        ]);
      }
    } else {
      bytes += generator.text(
        'Layanan Laundry',
        styles: const PosStyles(bold: true),
      );
    }

    bytes += generator.hr(ch: '=');

    // Total Tagihan & Status Pembayaran
    bytes += generator.row([
      PosColumn(
        text: 'TOTAL TAGIHAN:',
        width: 6,
        styles: const PosStyles(
          bold: true,
          height: PosTextSize.size1,
          width: PosTextSize.size1,
        ),
      ),
      PosColumn(
        text: CurrencyHelper.formatRupiah(transaction.totalAmount),
        width: 6,
        styles: const PosStyles(
          align: PosAlign.right,
          bold: true,
          height: PosTextSize.size1,
          width: PosTextSize.size1,
        ),
      ),
    ]);

    final isPaid = transaction.isPaid;
    final payMethod = transaction.paymentMethod ?? 'Tunai';

    bytes += generator.row([
      PosColumn(text: 'Status', width: 4, styles: const PosStyles(bold: true)),
      PosColumn(
        text: isPaid ? 'LUNAS ($payMethod)' : 'BELUM LUNAS',
        width: 8,
        styles: const PosStyles(
          align: PosAlign.right,
          bold: true,
        ),
      ),
    ]);

    if (!isPaid) {
      bytes += generator.feed(1);
      bytes += generator.text(
        '*** PERHATIAN: BELUM LUNAS ***',
        styles: const PosStyles(align: PosAlign.center, bold: true),
      );
    }

    // Catatan Khusus Pelanggan jika ada
    if (transaction.notes != null && transaction.notes!.trim().isNotEmpty) {
      bytes += generator.hr(ch: '-');
      bytes += generator.text(
        'Catatan: ${transaction.notes!.trim()}',
        styles: const PosStyles(),
      );
    }

    bytes += generator.hr(ch: '=');
    bytes += generator.text(
      'Terima Kasih',
      styles: const PosStyles(align: PosAlign.center, bold: true),
    );
    bytes += generator.text(
      'Atas Kepercayaan Anda',
      styles: const PosStyles(align: PosAlign.center, bold: true),
    );

    bytes += generator.feed(2);
    bytes += generator.cut();

    return bytes;
  }

  /// 2. GENERATE STRUK UJI COBA (Test Print)
  static Future<List<int>> generateTestReceiptBytes({
    String paperSize = '58',
    String? printerName,
  }) async {
    final profile = await CapabilityProfile.load();
    final pSize = paperSize == '80' ? PaperSize.mm80 : PaperSize.mm58;
    final generator = Generator(pSize, profile);
    List<int> bytes = [];

    bytes += generator.text(
      '${AppConfig.appName.toUpperCase()} POS',
      styles: const PosStyles(
        align: PosAlign.center,
        bold: true,
        height: PosTextSize.size2,
        width: PosTextSize.size2,
      ),
    );
    bytes += generator.text(
      'UJI COBA CETAK STRUK',
      styles: const PosStyles(align: PosAlign.center, bold: true),
    );
    bytes += generator.hr(ch: '=');

    bytes += generator.row([
      PosColumn(text: 'Printer', width: 4),
      PosColumn(
        text: printerName ?? 'Thermal Bluetooth',
        width: 8,
        styles: const PosStyles(align: PosAlign.right, bold: true),
      ),
    ]);

    bytes += generator.row([
      PosColumn(text: 'Ukuran Kertas', width: 6),
      PosColumn(
        text: '$paperSize mm',
        width: 6,
        styles: const PosStyles(align: PosAlign.right, bold: true),
      ),
    ]);

    final nowStr = DateFormat('dd/MM/yyyy HH:mm:ss').format(DateTime.now());
    bytes += generator.row([
      PosColumn(text: 'Waktu Cetak', width: 4),
      PosColumn(
        text: nowStr,
        width: 8,
        styles: const PosStyles(align: PosAlign.right),
      ),
    ]);

    bytes += generator.hr(ch: '-');
    bytes += generator.text(
      '[OK] Printer Siap Digunakan Kasir!',
      styles: const PosStyles(align: PosAlign.center, bold: true),
    );

    bytes += generator.feed(2);
    bytes += generator.cut();

    return bytes;
  }
}
