import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:laundry/services/offline_sync_service.dart';
import 'package:laundry/services/receipt_settings_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    await initializeDateFormatting('id_ID', null);
  });

  tearDownAll(() {
    OfflineSyncService.stopAutoSyncTimer();
  });

  group('ReceiptSettingsService & WhatsApp Receipt Formatting Tests', () {
    test('ReceiptSettingsService.formatReceiptMessage excludes Status Pengerjaan completely', () {
      final tx = ReceiptSettingsService.getSampleTransaction();
      final msg = ReceiptSettingsService.formatReceiptMessage(tx: tx);

      expect(msg.contains('Status Pengerjaan'), isFalse);
      expect(msg.contains('No. Invoice:'), isTrue);
      expect(msg.contains('Estimasi Selesai:'), isTrue);
      expect(msg.contains('TOTAL TAGIHAN:'), isTrue);
      expect(msg.contains('CATATAN & KETENTUAN:'), isTrue);
      expect(msg.contains('Kelunturan'), isTrue);
      expect(msg.contains('100.000'), isTrue);
      expect(msg.contains('Terima kasih atas kepercayaan Anda'), isTrue);
    });

    test('ReceiptSettingsService allows admin to customize terms and reset to default', () async {
      SharedPreferences.setMockInitialValues({});
      await ReceiptSettingsService.init();

      // Default contains standard 6 laundry terms
      expect(ReceiptSettingsService.terms.value.contains('Kelunturan'), isTrue);

      // Custom terms saved by admin
      const customTerms = '1. Harap hitung cucian saat diambil.\n2. Komplain 1x24 jam.';
      final saved = await ReceiptSettingsService.saveReceiptTerms(customTerms);
      expect(saved, isTrue);
      expect(ReceiptSettingsService.terms.value, equals(customTerms));

      final tx = ReceiptSettingsService.getSampleTransaction();
      final customMsg = ReceiptSettingsService.formatReceiptMessage(tx: tx);
      expect(customMsg.contains('Harap hitung cucian saat diambil'), isTrue);
      expect(customMsg.contains('Status Pengerjaan'), isFalse);

      // Reset back to standard terms
      final reset = await ReceiptSettingsService.resetToDefault();
      expect(reset, isTrue);
      expect(ReceiptSettingsService.terms.value, equals(ReceiptSettingsService.defaultTerms));
      expect(ReceiptSettingsService.terms.value.contains('Kelunturan'), isTrue);
    });

    test('TransactionModel.isReadyForPickup accurately identifies SIAP AMBIL status', () {
      final sample = ReceiptSettingsService.getSampleTransaction();
      expect(sample.copyWith(orderStatus: 'SIAP AMBIL').isReadyForPickup, isTrue);
      expect(sample.copyWith(orderStatus: 'SIAP_AMBIL').isReadyForPickup, isTrue);
      expect(sample.copyWith(orderStatus: 'siap ambil').isReadyForPickup, isTrue);
      expect(sample.copyWith(orderStatus: 'ANTREAN').isReadyForPickup, isFalse);
      expect(sample.copyWith(orderStatus: 'DIPROSES').isReadyForPickup, isFalse);
      expect(sample.copyWith(orderStatus: 'SELESAI').isReadyForPickup, isFalse);
    });

    test('ReceiptSettingsService.formatPickupReminderMessage formats pickup reminder cleanly', () {
      final sample = ReceiptSettingsService.getSampleTransaction();
      
      // Test when unpaid
      final unpaidTx = sample.copyWith(orderStatus: 'SIAP AMBIL', paymentStatus: 'BELUM');
      final unpaidMsg = ReceiptSettingsService.formatPickupReminderMessage(tx: unpaidTx);
      expect(unpaidMsg.contains('PEMBERITAHUAN CUCIAN SIAP DIAMBIL'), isTrue);
      expect(unpaidMsg.contains('SIAP DIAMBIL'), isTrue);
      expect(unpaidMsg.contains('BELUM LUNAS'), isTrue);
      expect(unpaidMsg.contains('Pembayaran dapat diselesaikan di kasir'), isTrue);
      expect(unpaidMsg.contains(unpaidTx.invoiceNumber), isTrue);

      // Test when paid
      final paidTx = sample.copyWith(orderStatus: 'SIAP AMBIL', paymentStatus: 'LUNAS');
      final paidMsg = ReceiptSettingsService.formatPickupReminderMessage(tx: paidTx);
      expect(paidMsg.contains('LUNAS'), isTrue);
      expect(paidMsg.contains('Pesanan sudah lunas'), isTrue);
    });

    test('TransactionModel.isCompleted accurately identifies SELESAI and DIAMBIL status', () {
      final sample = ReceiptSettingsService.getSampleTransaction();
      expect(sample.copyWith(orderStatus: 'SELESAI').isCompleted, isTrue);
      expect(sample.copyWith(orderStatus: 'DIAMBIL').isCompleted, isTrue);
      expect(sample.copyWith(orderStatus: 'selesai').isCompleted, isTrue);
      expect(sample.copyWith(orderStatus: 'SIAP AMBIL').isCompleted, isFalse);
      expect(sample.copyWith(orderStatus: 'ANTREAN').isCompleted, isFalse);
    });

    test('ReceiptSettingsService.formatCompletedReceiptMessage formats handover & thank you receipt', () {
      final sample = ReceiptSettingsService.getSampleTransaction();
      final completedTx = sample.copyWith(
        orderStatus: 'SELESAI',
        paymentStatus: 'LUNAS',
        paymentMethod: 'QRIS',
      );

      final msg = ReceiptSettingsService.formatCompletedReceiptMessage(tx: completedTx);
      expect(msg.contains('BUKTI SERAH TERIMA & LUNAS'), isTrue);
      expect(msg.contains('berhasil diambil'), isTrue);
      expect(msg.contains('LUNAS'), isTrue);
      expect(msg.contains('QRIS'), isTrue);
      expect(msg.contains('Sampai jumpa di cucian berikutnya'), isTrue);
      expect(msg.contains(completedTx.invoiceNumber), isTrue);
    });


  });
}
