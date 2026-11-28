import 'package:flutter_test/flutter_test.dart';
import 'package:laundry/controllers/transaction_controller.dart';
import 'package:laundry/models/customer_model.dart';
import 'package:laundry/models/transaction_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
  });

  group('TransactionController Search and Filter Tests', () {
    test('TransactionController searches by invoice, customer name, and phone', () {
      final controller = TransactionController();
      final cust1 = CustomerModel(id: 'c1', name: 'Huda Pratama', phone: '08123456789');
      final cust2 = CustomerModel(id: 'c2', name: 'Siti Aminah', phone: '08571234567');

      final tx1 = TransactionModel(
        id: 't1',
        invoiceNumber: 'INV-20261030-001',
        userId: 'u1',
        customerId: 'c1',
        totalAmount: 25000,
        paymentStatus: 'LUNAS',
        orderStatus: 'ANTREAN',
        customer: cust1,
      );

      final tx2 = TransactionModel(
        id: 't2',
        invoiceNumber: 'INV-20261030-002',
        userId: 'u1',
        customerId: 'c2',
        totalAmount: 50000,
        paymentStatus: 'BELUM',
        orderStatus: 'DIPROSES',
        customer: cust2,
      );

      controller.transactions.value = [tx1, tx2];

      // 1. Filter by status SEMUA with empty search query
      controller.applyFilter('SEMUA');
      expect(controller.filteredTransactions.length, equals(2));

      // 2. Filter by status ANTREAN
      controller.applyFilter('ANTREAN');
      expect(controller.filteredTransactions.length, equals(1));
      expect(controller.filteredTransactions.first.id, equals('t1'));

      // 3. Search by partial invoice number
      controller.applyFilter('SEMUA');
      controller.searchTransactions('002');
      expect(controller.filteredTransactions.length, equals(1));
      expect(controller.filteredTransactions.first.invoiceNumber, equals('INV-20261030-002'));

      // 4. Search by customer name (case-insensitive)
      controller.searchTransactions('huda');
      expect(controller.filteredTransactions.length, equals(1));
      expect(controller.filteredTransactions.first.customer?.name, equals('Huda Pratama'));

      // 5. Search by phone number (supports 08 when stored as 628 and vice versa)
      controller.searchTransactions('0857');
      expect(controller.filteredTransactions.length, equals(1));
      expect(controller.filteredTransactions.first.customer?.phone, equals('08571234567'));

      // 5b. Search by 62 format when stored with 08
      controller.searchTransactions('62812');
      expect(controller.filteredTransactions.length, equals(1));
      expect(controller.filteredTransactions.first.customer?.name, equals('Huda Pratama'));

      // 6. Reset search
      controller.searchTransactions('');
      expect(controller.filteredTransactions.length, equals(2));

      controller.dispose();
    });

    test('TransactionController filters HARI_INI, HARUS_SELESAI, and LEWAT_WAKTU', () {
      final controller = TransactionController();
      final now = DateTime.now();

      final todayTx = TransactionModel(
        id: 't-today',
        invoiceNumber: 'INV-TODAY',
        userId: 'u1',
        customerId: 'c1',
        totalAmount: 20000,
        paymentStatus: 'LUNAS',
        orderStatus: 'ANTREAN',
        createdAt: now,
        estCompletedAt: now.add(const Duration(days: 2)),
      );

      final mustFinishTx = TransactionModel(
        id: 't-finish',
        invoiceNumber: 'INV-FINISH',
        userId: 'u1',
        customerId: 'c1',
        totalAmount: 30000,
        paymentStatus: 'BELUM',
        orderStatus: 'DIPROSES',
        createdAt: now.subtract(const Duration(days: 2)),
        estCompletedAt: DateTime(now.year, now.month, now.day, 18, 0),
      );

      final overdueTx = TransactionModel(
        id: 't-overdue',
        invoiceNumber: 'INV-OVERDUE',
        userId: 'u1',
        customerId: 'c2',
        totalAmount: 40000,
        paymentStatus: 'BELUM',
        orderStatus: 'ANTREAN',
        createdAt: now.subtract(const Duration(days: 3)),
        estCompletedAt: now.subtract(const Duration(hours: 5)),
      );

      final completedTx = TransactionModel(
        id: 't-done',
        invoiceNumber: 'INV-DONE',
        userId: 'u1',
        customerId: 'c2',
        totalAmount: 25000,
        paymentStatus: 'LUNAS',
        orderStatus: 'SELESAI',
        createdAt: now.subtract(const Duration(days: 5)),
        estCompletedAt: now.subtract(const Duration(days: 3)),
      );

      final cancelledTodayTx = TransactionModel(
        id: 't-cancelled-today',
        invoiceNumber: 'INV-CANCELLED',
        userId: 'u1',
        customerId: 'c2',
        totalAmount: 15000,
        paymentStatus: 'BELUM',
        orderStatus: 'BATAL',
        createdAt: now,
        estCompletedAt: now.add(const Duration(days: 1)),
      );

      controller.transactions.value = [
        todayTx,
        mustFinishTx,
        overdueTx,
        completedTx,
        cancelledTodayTx,
      ];

      // Test HARI_INI (excludes cancelled orders)
      controller.applyFilter('HARI_INI');
      expect(controller.filteredTransactions.length, equals(1));
      expect(controller.filteredTransactions.first.id, equals('t-today'));
      expect(controller.filteredTransactions.any((t) => t.id == 't-cancelled-today'), isFalse);

      // Test BATAL (shows cancelled orders)
      controller.applyFilter('BATAL');
      expect(controller.filteredTransactions.any((t) => t.id == 't-cancelled-today'), isTrue);

      // Test HARUS_SELESAI (Unfinished and due today)
      controller.applyFilter('HARUS_SELESAI');
      expect(controller.filteredTransactions.any((t) => t.id == 't-finish'), isTrue);
      expect(controller.filteredTransactions.any((t) => t.id == 't-done'), isFalse);

      // Test LEWAT_WAKTU (Overdue and unfinished)
      controller.applyFilter('LEWAT_WAKTU');
      expect(controller.filteredTransactions.any((t) => t.id == 't-overdue'), isTrue);
      expect(controller.filteredTransactions.any((t) => t.id == 't-done'), isFalse);

      controller.dispose();
    });

    test('TransactionController persists isOmsetHidden state across sessions', () async {
      SharedPreferences.setMockInitialValues({'key_omset_hidden': true});
      final controller = TransactionController();
      await controller.loadOmsetHiddenPreference();
      expect(controller.isOmsetHidden.value, isTrue);

      controller.toggleOmsetHidden();
      expect(controller.isOmsetHidden.value, isFalse);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('key_omset_hidden'), isFalse);

      controller.dispose();
    });

    test('mergeWithPendingTransactions deduplicates by id and invoiceNumber and overlays status updates', () {
      final pending = [
        TransactionModel(
          id: 'off_100',
          invoiceNumber: 'INV-20261128-OFF100',
          userId: 'u1',
          customerId: 'c1',
          totalAmount: 15000,
          paymentStatus: 'BELUM',
          orderStatus: 'DIPROSES',
        ),
      ];
      final cached = [
        TransactionModel(
          id: 'uuid-100',
          invoiceNumber: 'INV-20261128-OFF100',
          userId: 'u1',
          customerId: 'c1',
          totalAmount: 15000,
          paymentStatus: 'BELUM',
          orderStatus: 'ANTREAN',
        ),
        TransactionModel(
          id: 'uuid-200',
          invoiceNumber: 'INV-20261128-012',
          userId: 'u1',
          customerId: 'c1',
          totalAmount: 20000,
          paymentStatus: 'LUNAS',
          orderStatus: 'ANTREAN',
        ),
      ];

      final merged = TransactionController.mergeWithPendingTransactions(
        pending,
        cached,
        statusMap: {
          'uuid-200': {
            'order_status': 'BATAL',
            'payment_status': 'BELUM',
            'payment_method': null,
            'paid_at': null,
          },
        },
      );

      expect(merged.length, equals(2));
      expect(merged[0].id, equals('off_100'));
      expect(merged[0].orderStatus, equals('DIPROSES'));
      expect(merged[1].id, equals('uuid-200'));
      expect(merged[1].orderStatus, equals('BATAL'));
      expect(merged[1].paymentStatus, equals('BELUM'));
    });
  });
}
