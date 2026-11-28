import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/constants/app_config.dart';
import '../core/utils/currency_helper.dart';
import '../models/customer_model.dart';
import '../models/service_model.dart';
import '../models/transaction_model.dart';

class ReceiptSettingsService extends GetxService {
  static const String _prefKeyTerms = 'receipt_terms_text';

  /// 6 Poin Ketentuan Standar Laundry (Diadopsi dari struk fisik resmi laundry)
  static const String defaultTerms = '''
1. Kelunturan, kerut susut, atau kerusakan akibat sifat bahan cucian di luar tanggung jawab kami.
2. Barang berharga yang tertinggal di saku pakaian apabila hilang/rusak bukan tanggung jawab kami.
3. Cucian yang tidak diambil dalam 2 minggu di luar tanggung jawab kami. Penggantian kehilangan/kerusakan maksimal Rp 100.000,-.
4. Pengaduan/komplain konsumen berlaku maksimal 1x24 jam setelah cucian diambil.
5. Kerusakan akibat "Force Majeure" (bencana alam, kebakaran, dll.) di luar tanggung jawab kami.
6. Menyerahkan cucian berarti telah membaca dan menyetujui seluruh ketentuan ini.''';

  /// Reactive observable untuk teks syarat & ketentuan nota
  static final RxString terms = defaultTerms.obs;

  /// Inisialisasi service & muat konfigurasi dari penyimpanan lokal (SharedPreferences)
  static Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedTerms = prefs.getString(_prefKeyTerms);
      if (savedTerms != null && savedTerms.trim().isNotEmpty) {
        terms.value = savedTerms;
      } else {
        terms.value = defaultTerms;
      }
    } catch (_) {
      terms.value = defaultTerms;
    }
  }

  /// Simpan syarat & ketentuan baru (hanya dapat dipanggil oleh Admin)
  static Future<bool> saveReceiptTerms(String newTerms) async {
    try {
      final textToSave = newTerms.trim().isNotEmpty ? newTerms.trim() : defaultTerms;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefKeyTerms, textToSave);
      terms.value = textToSave;
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Pulihkan syarat & ketentuan ke template standar laundry fisik
  static Future<bool> resetToDefault() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_prefKeyTerms);
      terms.value = defaultTerms;
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Generator Pesan Nota WhatsApp yang Elegan, Profesional, dan Standar
  /// Catatan: Sesuai arahan rilis, 'Status Pengerjaan' sengaja TIDAK diikutsertakan.
  static String formatReceiptMessage({
    required TransactionModel tx,
    String? customTerms,
  }) {
    final customer = tx.customer;
    final customerName = customer?.name.isNotEmpty == true ? customer!.name : 'Pelanggan';

    final dateStr = tx.createdAt != null
        ? DateFormat('dd/MM/yyyy HH:mm').format(tx.createdAt!.toLocal())
        : DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now());

    final estDateStr = tx.estCompletedAt != null
        ? DateFormat('dd/MM/yyyy HH:mm').format(tx.estCompletedAt!.toLocal())
        : '-';

    final isPaid = tx.isPaid;
    final methodStr = (isPaid && tx.paymentMethod != null && tx.paymentMethod!.isNotEmpty)
        ? ' (${tx.paymentMethod})'
        : '';
    final paymentText = isPaid ? '✅ LUNAS$methodStr' : '⏳ BELUM LUNAS';

    // Rincian Layanan yang Rapi
    final StringBuffer itemsBuffer = StringBuffer();
    if (tx.items != null && tx.items!.isNotEmpty) {
      for (int i = 0; i < tx.items!.length; i++) {
        final item = tx.items![i];
        final service = item.service;
        final serviceName = service?.name ?? 'Layanan Laundry';
        final qty = item.formattedQuantity;
        final unit = service?.unitDisplayName.toLowerCase() ?? 'kg';
        final subtotal = item.subtotal;
        final durationStr = service?.durationDisplayName ?? '';

        itemsBuffer.writeln(
            '${i + 1}. *$serviceName* ${durationStr.isNotEmpty ? "($durationStr)" : ""}');
        itemsBuffer.writeln(
            '   $qty $unit × ${CurrencyHelper.formatRupiah(item.historicalUnitPrice)} = *${CurrencyHelper.formatRupiah(subtotal)}*');
      }
    } else {
      itemsBuffer.writeln('1. *Layanan Laundry* = *${CurrencyHelper.formatRupiah(tx.totalAmount)}*');
    }

    // Catatan Khusus Pelanggan / Pesanan jika ada
    final notesBlock = (tx.notes != null && tx.notes!.trim().isNotEmpty)
        ? '\n\n*Catatan Khusus:*\n_${tx.notes!.trim()}_'
        : '';

    // Syarat & Ketentuan (dari custom / reactive state)
    final effectiveTerms = (customTerms != null)
        ? customTerms.trim()
        : terms.value.trim();

    final termsBlock = effectiveTerms.isNotEmpty
        ? '\n\n──────────────────────\n*CATATAN & KETENTUAN:*\n$effectiveTerms'
        : '';

    return '''
*NOTA TRANSAKSI — ${AppConfig.appName.toUpperCase()}*
──────────────────────
*No. Invoice:* ${tx.invoiceNumber}
*Tanggal Masuk:* $dateStr
*Estimasi Selesai:* $estDateStr
*Pelanggan:* $customerName
*Status Pembayaran:* $paymentText

*Rincian Layanan:*
${itemsBuffer.toString().trim()}$notesBlock

──────────────────────
*TOTAL TAGIHAN:* *${CurrencyHelper.formatRupiah(tx.totalAmount)}*$termsBlock
──────────────────────
_Terima kasih atas kepercayaan Anda terhadap jasa kami._
'''.trim();
  }

  /// Generator Pesan Pengingat Cucian Siap Diambil via WhatsApp
  /// Digunakan saat status cucian telah 'SIAP AMBIL' agar pelanggan segera mengambil pakaian.
  static String formatPickupReminderMessage({
    required TransactionModel tx,
  }) {
    final customer = tx.customer;
    final customerName =
        customer?.name.isNotEmpty == true ? customer!.name : 'Pelanggan';

    final isPaid = tx.isPaid;
    final paymentInfo = isPaid
        ? '✅ *LUNAS*'
        : '⏳ *BELUM LUNAS* (${CurrencyHelper.formatRupiah(tx.totalAmount)})';

    final paymentNote = isPaid
        ? '_Pesanan sudah lunas, Anda bisa langsung mengambil cucian di outlet._'
        : '_Pembayaran dapat diselesaikan di kasir saat pengambilan cucian._';

    // Rincian Layanan Ringkas
    final StringBuffer itemsBuffer = StringBuffer();
    if (tx.items != null && tx.items!.isNotEmpty) {
      for (int i = 0; i < tx.items!.length; i++) {
        final item = tx.items![i];
        final service = item.service;
        final serviceName = service?.name ?? 'Layanan Laundry';
        final qty = item.formattedQuantity;
        final unit = service?.unitDisplayName.toLowerCase() ?? 'kg';
        itemsBuffer.writeln('• *$serviceName* ($qty $unit)');
      }
    } else {
      itemsBuffer.writeln('• Layanan Laundry');
    }

    return '''
*${AppConfig.appName.toUpperCase()} — PEMBERITAHUAN CUCIAN SIAP DIAMBIL*
──────────────────────
Halo Kak *$customerName*,

Cucian Anda dengan nomor nota *${tx.invoiceNumber}* sudah selesai dan *SIAP DIAMBIL* di outlet.

*Rincian Pesanan:*
${itemsBuffer.toString().trim()}

*Total Tagihan:* *${CurrencyHelper.formatRupiah(tx.totalAmount)}*
*Status Pembayaran:* $paymentInfo

$paymentNote

Pengambilan dapat dilakukan di outlet *${AppConfig.appName}* dengan menunjukkan pesan nota ini atau menyebutkan nama/nomor nota *${tx.invoiceNumber}*.
──────────────────────
_Terima kasih telah mempercayakan pakaian Anda di ${AppConfig.appName}._
'''.trim();
  }

  /// Generator Pesan Bukti Serah Terima Cucian & Kuitansi Lunas via WhatsApp
  /// Digunakan saat status transaksi telah 'SELESAI' / cucian telah diambil pelanggan.
  static String formatCompletedReceiptMessage({
    required TransactionModel tx,
  }) {
    final customer = tx.customer;
    final customerName =
        customer?.name.isNotEmpty == true ? customer!.name : 'Pelanggan';

    final isPaid = tx.isPaid;
    final payMethod = (tx.paymentMethod != null && tx.paymentMethod!.isNotEmpty)
        ? tx.paymentMethod!
        : 'Tunai';
    final paymentInfo = isPaid
        ? '✅ *LUNAS* ($payMethod)'
        : '⏳ *BELUM LUNAS* (${CurrencyHelper.formatRupiah(tx.totalAmount)})';

    // Rincian Layanan Ringkas
    final StringBuffer itemsBuffer = StringBuffer();
    if (tx.items != null && tx.items!.isNotEmpty) {
      for (int i = 0; i < tx.items!.length; i++) {
        final item = tx.items![i];
        final service = item.service;
        final serviceName = service?.name ?? 'Layanan Laundry';
        final qty = item.formattedQuantity;
        final unit = service?.unitDisplayName.toLowerCase() ?? 'kg';
        itemsBuffer.writeln('• *$serviceName* ($qty $unit)');
      }
    } else {
      itemsBuffer.writeln('• Layanan Laundry');
    }

    return '''
*${AppConfig.appName.toUpperCase()} — BUKTI SERAH TERIMA & LUNAS*
──────────────────────
Halo Kak *$customerName*,

Terima kasih. Cucian Anda dengan nomor nota *${tx.invoiceNumber}* telah diserahkan dan berhasil diambil.

*Rincian Pesanan:*
${itemsBuffer.toString().trim()}

*Total Tagihan:* *${CurrencyHelper.formatRupiah(tx.totalAmount)}*
*Status:* $paymentInfo
──────────────────────
Terima kasih telah mempercayakan pakaian Anda di *${AppConfig.appName}*. Sampai jumpa di cucian berikutnya.
'''.trim();
  }

  /// Contoh Transaksi untuk Pratinjau Realtime di Layar Pengaturan Admin
  static TransactionModel getSampleTransaction() {
    final now = DateTime.now();
    return TransactionModel(
      id: 'sample-preview',
      invoiceNumber: 'INV-${DateFormat('yyyyMMdd').format(now)}-001',
      userId: 'admin-user',
      customerId: 'sample-cust',
      customer: CustomerModel(
        id: 'sample-cust',
        name: 'Budi Santoso',
        phone: '081234567890',
      ),
      totalAmount: 36000,
      paymentStatus: 'BELUM',
      orderStatus: 'PROSES',
      notes: 'Baju putih harap dipisah saat dicuci',
      createdAt: now,
      estCompletedAt: now.add(const Duration(days: 3)),
      items: [
        TransactionItemModel(
          id: 'item-1',
          transactionId: 'sample-preview',
          serviceId: 'srv-1',
          quantity: 6.0,
          subtotal: 36000,
          service: ServiceModel(
            id: 'srv-1',
            name: 'Cuci Komplit Reguler',
            unitType: 'KILOAN',
            price: 6000,
            duration: 3,
            durationUnit: 'HARI',
            description: null,
          ),
        ),
      ],
    );
  }
}
