import 'package:flutter_test/flutter_test.dart';
import 'package:laundry/core/constants/app_colors.dart';
import 'package:laundry/models/transaction_model.dart';

void main() {
  group('TransactionModel Turnaround and Overdue Detection Tests', () {
    test('TransactionModel calculates isOverdue correctly', () {
      final overdueTx = TransactionModel(
        id: 'tx-1',
        invoiceNumber: 'INV-001',
        userId: 'u1',
        customerId: 'c1',
        totalAmount: 21000,
        paymentStatus: 'LUNAS',
        orderStatus: 'DIPROSES',
        createdAt: DateTime.now().subtract(const Duration(days: 3)),
        estCompletedAt: DateTime.now().subtract(const Duration(hours: 5)),
      );

      expect(overdueTx.isOverdue, isTrue);

      final completedTx = TransactionModel(
        id: 'tx-2',
        invoiceNumber: 'INV-002',
        userId: 'u1',
        customerId: 'c1',
        totalAmount: 21000,
        paymentStatus: 'LUNAS',
        orderStatus: 'SELESAI',
        createdAt: DateTime.now().subtract(const Duration(days: 3)),
        estCompletedAt: DateTime.now().subtract(const Duration(hours: 5)),
      );

      // Even though past estCompletedAt, completed orders are not considered overdue
      expect(completedTx.isOverdue, isFalse);

      final readyForPickupTx = TransactionModel(
        id: 'tx-3',
        invoiceNumber: 'INV-003',
        userId: 'u1',
        customerId: 'c1',
        totalAmount: 25900,
        paymentStatus: 'BELUM',
        orderStatus: 'SIAP AMBIL',
        createdAt: DateTime.now().subtract(const Duration(days: 2)),
        estCompletedAt: DateTime.now().subtract(const Duration(hours: 2)),
      );

      // Orders ready for pickup have completed laundry processing and should not be considered overdue
      expect(readyForPickupTx.isOverdue, isFalse);
    });

    test('TransactionModel accurately identifies isActive, isTerminalStatus, and isMustFinishToday', () {
      final now = DateTime.now();

      final antreanTx = TransactionModel(
        id: 'tx-a',
        invoiceNumber: 'INV-A',
        userId: 'u1',
        customerId: 'c1',
        totalAmount: 10000,
        paymentStatus: 'BELUM',
        orderStatus: 'ANTREAN',
        estCompletedAt: DateTime(now.year, now.month, now.day, 17, 0),
      );

      expect(antreanTx.isActive, isTrue);
      expect(antreanTx.isTerminalStatus, isFalse);
      expect(antreanTx.isMustFinishToday, isTrue);

      final prosesTx = antreanTx.copyWith(orderStatus: 'DIPROSES');
      expect(prosesTx.isActive, isTrue);
      expect(prosesTx.isMustFinishToday, isTrue);

      final siapAmbilTx = antreanTx.copyWith(orderStatus: 'SIAP AMBIL');
      expect(siapAmbilTx.isActive, isFalse);
      expect(siapAmbilTx.isTerminalStatus, isFalse);
      expect(siapAmbilTx.isReadyForPickup, isTrue);
      expect(siapAmbilTx.isMustFinishToday, isFalse);

      final selesaiTx = antreanTx.copyWith(orderStatus: 'SELESAI');
      expect(selesaiTx.isActive, isFalse);
      expect(selesaiTx.isTerminalStatus, isTrue);
      expect(selesaiTx.isMustFinishToday, isFalse);

      final batalTx = antreanTx.copyWith(orderStatus: 'BATAL');
      expect(batalTx.isActive, isFalse);
      expect(batalTx.isTerminalStatus, isTrue);
      expect(batalTx.isMustFinishToday, isFalse);
      expect(batalTx.isCancelled, isTrue);
      expect(batalTx.paymentStatusDisplayName, equals('DIBATALKAN'));
      expect(batalTx.paymentStatusColor, equals(AppColors.textSecondary));
      expect(batalTx.paymentStatusBgColor, equals(AppColors.background));
      expect(antreanTx.isCancelled, isFalse);

      final tomorrowTx = antreanTx.copyWith(
        estCompletedAt: now.add(const Duration(days: 1)),
      );
      expect(tomorrowTx.isMustFinishToday, isFalse);

      expect(antreanTx.paymentStatusDisplayName, equals('BELUM BAYAR'));
      expect(antreanTx.paymentStatusColor, equals(AppColors.danger));
      expect(antreanTx.paymentStatusBgColor, equals(AppColors.dangerContainer));

      final lunasTx = antreanTx.copyWith(paymentStatus: 'LUNAS');
      expect(lunasTx.paymentStatusDisplayName, equals('LUNAS'));
      expect(lunasTx.paymentStatusColor, equals(AppColors.success));
      expect(lunasTx.paymentStatusBgColor, equals(AppColors.successContainer));
    });

    test('TransactionModel copyWith updates fields without mutating originals', () {
      final original = TransactionModel(
        id: 'tx-1',
        invoiceNumber: 'INV-001',
        userId: 'u1',
        customerId: 'c1',
        totalAmount: 25000,
        paymentStatus: 'BELUM',
        orderStatus: 'ANTREAN',
      );

      final updated = original.copyWith(
        orderStatus: 'SELESAI',
        paymentStatus: 'LUNAS',
      );

      expect(updated.id, equals('tx-1'));
      expect(updated.invoiceNumber, equals('INV-001'));
      expect(updated.orderStatus, equals('SELESAI'));
      expect(updated.paymentStatus, equals('LUNAS'));
      expect(updated.isPaid, isTrue);

      // Verify original is immutable
      expect(original.orderStatus, equals('ANTREAN'));
      expect(original.paymentStatus, equals('BELUM'));
      expect(original.isPaid, isFalse);

      final withNotes = original.copyWith(notes: 'Pisah baju putih');
      expect(withNotes.notes, equals('Pisah baju putih'));
      expect(original.notes, isNull);
    });
  });


}
