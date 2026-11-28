import 'package:flutter_test/flutter_test.dart';
import 'package:laundry/controllers/transaction_controller.dart';
import 'package:laundry/models/customer_model.dart';
import 'package:laundry/models/payment_method_model.dart';
import 'package:laundry/models/service_model.dart';
import 'package:laundry/models/transaction_model.dart';
import 'package:laundry/services/offline_sync_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
  });

  tearDownAll(() {
    OfflineSyncService.stopAutoSyncTimer();
  });

  group('OfflineSyncService Local Storage & Queueing Tests', () {
    test('Services, Payment Methods, and Customers local caching works', () async {
      SharedPreferences.setMockInitialValues({});

      // 1. Service Caching
      final mockServices = [
        ServiceModel(
          id: 'svc-1',
          name: 'Cuci Kilat',
          unitType: 'KILOAN',
          price: 10000,
          duration: 3,
          durationUnit: 'JAM',
        ),
      ];
      await OfflineSyncService.cacheServices(mockServices);
      final loadedServices = await OfflineSyncService.getCachedServices();
      expect(loadedServices.length, equals(1));
      expect(loadedServices.first.name, equals('Cuci Kilat'));
      expect(loadedServices.first.price, equals(10000));

      // 2. Payment Method Caching
      final mockMethods = [
        PaymentMethodModel(
          id: 'pm-1',
          name: 'QRIS Statis',
          category: 'QRIS',
          isActive: true,
        ),
      ];
      await OfflineSyncService.cachePaymentMethods(mockMethods);
      final loadedMethods = await OfflineSyncService.getCachedPaymentMethods();
      expect(loadedMethods.length, equals(1));
      expect(loadedMethods.first.name, equals('QRIS Statis'));

      // 3. Customer Caching
      final mockCustomers = [
        CustomerModel(
          id: 'cust-1',
          name: 'Budi Santoso',
          phone: '628123456789',
        ),
      ];
      await OfflineSyncService.cacheCustomers(mockCustomers);
      final loadedCustomers = await OfflineSyncService.getCachedCustomers();
      expect(loadedCustomers.length, equals(1));
      expect(loadedCustomers.first.name, equals('Budi Santoso'));
    });

    test('saveOfflineTransaction queues order locally and increments pendingCount', () async {
      SharedPreferences.setMockInitialValues({});
      await OfflineSyncService.init();
      expect(OfflineSyncService.pendingCount.value, equals(0));

      final customer = CustomerModel(
        id: 'cust-99',
        name: 'Siti Aminah',
        phone: '628987654321',
      );

      final service = ServiceModel(
        id: 'svc-99',
        name: 'Cuci Bed Cover',
        unitType: 'SATUAN',
        price: 25000,
        duration: 1,
        durationUnit: 'HARI',
      );

      final item = TransactionItemModel(
        id: 'item-1',
        transactionId: 'off_tx_1',
        serviceId: 'svc-99',
        quantity: 2,
        subtotal: 50000,
        service: service,
      );

      final tx = await OfflineSyncService.saveOfflineTransaction(
        invoiceNumber: 'INV-20261031-OFF001',
        userId: 'user-cashier-1',
        customer: customer,
        totalAmount: 50000,
        paymentStatus: 'LUNAS',
        paymentMethod: 'TUNAI',
        orderStatus: 'ANTREAN',
        itemsPayload: [
          {'service_id': 'svc-99', 'quantity': 2, 'subtotal': 50000}
        ],
        itemsModels: [item],
      );

      expect(tx.invoiceNumber, equals('INV-20261031-OFF001'));
      expect(tx.isOffline, isTrue);
      expect(OfflineSyncService.pendingCount.value, equals(1));

      final pendingList = await OfflineSyncService.getPendingTransactions();
      expect(pendingList.length, equals(1));
      expect(pendingList.first['invoice_number'], equals('INV-20261031-OFF001'));
      expect(pendingList.first['total_amount'], equals(50000));

      // Test conversion to TransactionModel
      final models = await OfflineSyncService.getPendingTransactionsAsModels();
      expect(models.length, equals(1));
      expect(models.first.invoiceNumber, equals('INV-20261031-OFF001'));
      expect(models.first.isOffline, isTrue);
      expect(models.first.customer?.name, equals('Siti Aminah'));
      expect(models.first.items?.first.service?.name, equals('Cuci Bed Cover'));

      // Test TransactionController immediate in-memory insertion (Optimistic UI)
      final txController = TransactionController();
      expect(txController.transactions.length, equals(0));
      txController.addOfflineTransaction(tx);
      expect(txController.transactions.length, equals(1));
      expect(txController.transactions.first.invoiceNumber, equals('INV-20261031-OFF001'));
      expect(txController.todayOrdersCount.value, equals(1));
      expect(txController.todayRevenue.value, equals(50000.0));
    });

    test('savePendingStatusUpdate properly updates local offline tx and queues cloud tx', () async {
      SharedPreferences.setMockInitialValues({});
      await OfflineSyncService.init();
      expect(OfflineSyncService.pendingCount.value, equals(0));

      // 1. Uji pembaruan status pada transaksi offline lokal (off_...)
      final customer = CustomerModel(id: 'cust-1', name: 'Budi', phone: '08123456789');
      final tx = await OfflineSyncService.saveOfflineTransaction(
        invoiceNumber: 'INV-20261101-OFF01',
        userId: 'user-1',
        customer: customer,
        totalAmount: 30000,
        paymentStatus: 'BELUM',
        orderStatus: 'ANTREAN',
        itemsPayload: [],
        itemsModels: [],
      );
      expect(OfflineSyncService.pendingCount.value, equals(1));

      // Update status lokal ke DIPROSES
      await OfflineSyncService.savePendingStatusUpdate(
        txId: tx.id,
        updates: {'order_status': 'DIPROSES'},
      );
      final pendingAfterUpdate = await OfflineSyncService.getPendingTransactions();
      expect(pendingAfterUpdate.first['order_status'], equals('DIPROSES'));

      // 2. Uji antrean pembaruan status pada transaksi cloud (UUID)
      const cloudTxId = 'c7d08699-b494-4012-9a3a-c7f992388c8c';
      await OfflineSyncService.savePendingStatusUpdate(
        txId: cloudTxId,
        updates: {'order_status': 'SIAP AMBIL'},
      );
      // pendingCount harus bertambah menjadi 2 (1 transaksi offline + 1 status update)
      expect(OfflineSyncService.pendingCount.value, equals(2));

      var statusUpdates = await OfflineSyncService.getPendingStatusUpdates();
      expect(statusUpdates.length, equals(1));
      expect(statusUpdates.first['id'], equals(cloudTxId));
      expect(statusUpdates.first['updates']['order_status'], equals('SIAP AMBIL'));

      // Uji merge pembaruan kedua (misal: pelunasan pembayaran pada transaksi yang sama)
      await OfflineSyncService.savePendingStatusUpdate(
        txId: cloudTxId,
        updates: {'payment_status': 'LUNAS', 'payment_method': 'QRIS'},
      );
      // Jumlah item pending tetap 2 karena digabungkan (merged)
      expect(OfflineSyncService.pendingCount.value, equals(2));

      statusUpdates = await OfflineSyncService.getPendingStatusUpdates();
      expect(statusUpdates.length, equals(1));
      expect(statusUpdates.first['updates']['order_status'], equals('SIAP AMBIL'));
      expect(statusUpdates.first['updates']['payment_status'], equals('LUNAS'));
      expect(statusUpdates.first['updates']['payment_method'], equals('QRIS'));
    });
  });


}
