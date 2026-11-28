import 'package:flutter_test/flutter_test.dart';
import 'package:laundry/controllers/pos_controller.dart';
import 'package:laundry/models/service_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
  });

  group('PosController Payment Method and Form Reset Tests', () {
    test('PosController defaults to uncheck payment method and empty orderItems', () {
      final controller = PosController();
      expect(controller.selectedPaymentMethod.value, isNull);
      expect(controller.orderItems, isEmpty);
      expect(controller.paymentStatus.value, equals('BELUM'));
    });

    test('Toggling payment status to LUNAS keeps payment method uncheck by default', () {
      final controller = PosController();
      controller.selectedPaymentMethod.value = 'Tunai';

      // Switch to LUNAS -> must reset to null (uncheck)
      controller.togglePaymentStatus(true);
      expect(controller.paymentStatus.value, equals('LUNAS'));
      expect(controller.selectedPaymentMethod.value, isNull);

      // Select QRIS
      controller.selectedPaymentMethod.value = 'QRIS';
      expect(controller.selectedPaymentMethod.value, equals('QRIS'));

      // Switch back to BELUM -> must reset to null
      controller.togglePaymentStatus(false);
      expect(controller.paymentStatus.value, equals('BELUM'));
      expect(controller.selectedPaymentMethod.value, isNull);
    });

    test('resetForm clears all items, customer, notes, and resets payment method to uncheck', () {
      final controller = PosController();
      final service = ServiceModel(
        id: 'svc-test',
        name: 'Cuci Express',
        unitType: 'KILOAN',
        price: 10000,
        duration: 1,
        durationUnit: 'HARI',
      );

      controller.addService(service, initialQty: 3.0);
      controller.selectedPaymentMethod.value = 'Transfer Bank';
      controller.paymentStatus.value = 'LUNAS';
      controller.notesController.text = 'Pisahkan jaket';

      expect(controller.orderItems.length, equals(1));
      expect(controller.selectedPaymentMethod.value, equals('Transfer Bank'));

      controller.resetForm();

      expect(controller.orderItems, isEmpty);
      expect(controller.selectedPaymentMethod.value, isNull);
      expect(controller.paymentStatus.value, equals('BELUM'));
      expect(controller.notesController.text, isEmpty);
      expect(controller.selectedCustomer.value, isNull);
    });

    test('addService defaults to 0.0 quantity and computes 0 subtotal until filled', () {
      final controller = PosController();
      final service = ServiceModel(
        id: 'svc-zero',
        name: 'Reguler Kiloan',
        unitType: 'KILOAN',
        price: 6000,
        duration: 2,
        durationUnit: 'HARI',
      );

      controller.addService(service);
      expect(controller.orderItems.length, equals(1));
      final item = controller.orderItems.first;

      // Default quantity is 0 (uncheck / kosong)
      expect(item.quantity.value, equals(0.0));
      expect(item.subtotal, equals(0.0));
      expect(item.subtotalRounded, equals(0));
      expect(controller.totalAmount, equals(0));

      // Stepping up from 0 sets it to 1.0
      item.increment();
      expect(item.quantity.value, equals(1.0));
      expect(item.subtotal, equals(6000.0));

      // Decrementing back goes to 0.0 and stops at 0.0
      item.decrement();
      expect(item.quantity.value, equals(0.5));
      item.decrement();
      expect(item.quantity.value, equals(0.0));
      item.decrement();
      expect(item.quantity.value, equals(0.0));
    });

    test('Service picker buffered sync preserves existing item quantities and drops removed items', () {
      final controller = PosController();
      final s1 = ServiceModel(
        id: 's1',
        name: 'Reguler Kiloan',
        unitType: 'KILOAN',
        price: 6000,
      );
      final s2 = ServiceModel(
        id: 's2',
        name: 'Setrika Saja',
        unitType: 'KILOAN',
        price: 4000,
      );
      final s3 = ServiceModel(
        id: 's3',
        name: 'Bed Cover',
        unitType: 'SATUAN',
        price: 20000,
      );

      // Existing order has s1 with 5.0 kg and s2 with 2.0 kg
      controller.addService(s1, initialQty: 5.0);
      controller.addService(s2, initialQty: 2.0);

      // Simulated buffer inside service picker modal
      final tempSelected = <ServiceModel>[
        for (final item in controller.orderItems) item.service,
      ];

      // User removes s2, adds s3
      tempSelected.removeWhere((s) => s.id == 's2');
      tempSelected.add(s3);

      // Case A: User clicks [X] (Cancel / Discard) -> controller.orderItems remains untouched
      expect(controller.orderItems.length, equals(2));
      expect(controller.orderItems[0].service.id, equals('s1'));
      expect(controller.orderItems[0].quantity.value, equals(5.0));
      expect(controller.orderItems[1].service.id, equals('s2'));
      expect(controller.orderItems[1].quantity.value, equals(2.0));

      // Case B: User clicks "Selesai Memilih" -> Commit logic
      for (int i = controller.orderItems.length - 1; i >= 0; i--) {
        final existingService = controller.orderItems[i].service;
        final stillSelected = tempSelected.any((s) =>
            s.id.toString() == existingService.id.toString() ||
            s.name.trim().toLowerCase() == existingService.name.trim().toLowerCase());
        if (!stillSelected) {
          controller.removeService(i);
        }
      }
      for (final s in tempSelected) {
        final alreadyInOrder = controller.orderItems.any((item) =>
            item.service.id.toString() == s.id.toString() ||
            item.service.name.trim().toLowerCase() == s.name.trim().toLowerCase());
        if (!alreadyInOrder) {
          controller.addService(s, initialQty: 0.0);
        }
      }

      // Check results
      expect(controller.orderItems.length, equals(2));
      // s1 is kept and retains 5.0 kg
      expect(controller.orderItems[0].service.id, equals('s1'));
      expect(controller.orderItems[0].quantity.value, equals(5.0));
      // s3 is added with 0.0 qty
      expect(controller.orderItems[1].service.id, equals('s3'));
      expect(controller.orderItems[1].quantity.value, equals(0.0));
      // s2 was removed
      expect(controller.orderItems.any((i) => i.service.id == 's2'), isFalse);
    });

    test('parseInvoiceSequence correctly parses numbers, handles >99, and ignores OFF and invalid prefixes', () {
      const today = '20261121';

      // Standard sequence
      expect(PosController.parseInvoiceSequence('INV-20261121-001', today), equals(1));
      expect(PosController.parseInvoiceSequence('INV-20261121-042', today), equals(42));
      expect(PosController.parseInvoiceSequence('INV-20261121-099', today), equals(99));

      // Over 99 (hundreds)
      expect(PosController.parseInvoiceSequence('INV-20261121-100', today), equals(100));
      expect(PosController.parseInvoiceSequence('INV-20261121-250', today), equals(250));

      // Offline orders with OFF prefix must be ignored (return null)
      expect(PosController.parseInvoiceSequence('INV-20261121-OFF12345', today), isNull);

      // Retry orders with dash suffix must parse base numeric sequence
      expect(PosController.parseInvoiceSequence('INV-20261121-005-42', today), equals(5));

      // Orders from another day must be ignored
      expect(PosController.parseInvoiceSequence('INV-20261120-001', today), isNull);

      // Malformed strings
      expect(PosController.parseInvoiceSequence('INV-INVALID', today), isNull);
      expect(PosController.parseInvoiceSequence('', today), isNull);
    });
  });
}
