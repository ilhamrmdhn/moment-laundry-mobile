import 'package:flutter_test/flutter_test.dart';
import 'package:laundry/controllers/pos_controller.dart';
import 'package:laundry/models/service_model.dart';
import 'package:laundry/models/transaction_model.dart';

void main() {
  group('Multi-service PosOrderItem and Calculation Tests', () {
    test('PosOrderItem computes subtotal and handles decimal increment accurately', () {
      final kiloanService = ServiceModel(
        id: 'svc-1',
        name: 'Cuci Komplit Reguler',
        unitType: 'KILOAN',
        price: 7000,
        duration: 2,
        durationUnit: 'HARI',
      );

      final satuanService = ServiceModel(
        id: 'svc-2',
        name: 'Bed Cover Besar',
        unitType: 'SATUAN',
        price: 25000,
        duration: 3,
        durationUnit: 'HARI',
      );

      // PosOrderItem kiloan allows 0.5 decimal steps
      final item1 = PosOrderItem(service: kiloanService, initialQty: 2.5);
      expect(item1.subtotal, equals(17500.0));
      expect(item1.subtotalRounded, equals(17500));
      expect(item1.allowsDecimal, isTrue);

      item1.increment();
      expect(item1.quantity.value, equals(3.0));
      expect(item1.subtotalRounded, equals(21000));

      // PosOrderItem satuan allows 1.0 whole number steps
      final item2 = PosOrderItem(service: satuanService, initialQty: 1.0);
      expect(item2.subtotal, equals(25000.0));
      expect(item2.allowsDecimal, isFalse);

      item2.increment();
      expect(item2.quantity.value, equals(2.0));
      expect(item2.subtotalRounded, equals(50000));

      item1.dispose();
      item2.dispose();
    });

    test('TransactionItemModel and PosOrderItem format quantity cleanly without decimals for Pcs', () {
      final satuanService = ServiceModel(
        id: 'svc-selimut',
        name: 'Selimut Tebal',
        unitType: 'SATUAN',
        price: 15000,
        duration: 2,
        durationUnit: 'HARI',
      );

      final kiloanService = ServiceModel(
        id: 'svc-reguler',
        name: 'Reguler',
        unitType: 'KILOAN',
        price: 6000,
        duration: 3,
        durationUnit: 'HARI',
      );

      // 1. TransactionItemModel with Pcs (satuan) must never have decimal
      final pcsTxItem = TransactionItemModel(
        id: 'item-1',
        transactionId: 'tx-1',
        serviceId: 'svc-selimut',
        quantity: 1.0,
        subtotal: 15000,
        service: satuanService,
      );
      expect(pcsTxItem.formattedQuantity, equals('1'));

      final pcsTxItemMulti = TransactionItemModel(
        id: 'item-2',
        transactionId: 'tx-1',
        serviceId: 'svc-selimut',
        quantity: 5.0,
        subtotal: 75000,
        service: satuanService,
      );
      expect(pcsTxItemMulti.formattedQuantity, equals('5'));

      // 2. TransactionItemModel with Kg shows clean integer if whole, or decimal if fractional
      final kgTxItemWhole = TransactionItemModel(
        id: 'item-3',
        transactionId: 'tx-1',
        serviceId: 'svc-reguler',
        quantity: 1.0,
        subtotal: 6000,
        service: kiloanService,
      );
      expect(kgTxItemWhole.formattedQuantity, equals('1'));

      final kgTxItemFractional = TransactionItemModel(
        id: 'item-4',
        transactionId: 'tx-1',
        serviceId: 'svc-reguler',
        quantity: 2.5,
        subtotal: 15000,
        service: kiloanService,
      );
      expect(kgTxItemFractional.formattedQuantity, equals('2.5'));

      // 3. PosOrderItem formattedQuantity
      final posPcs = PosOrderItem(service: satuanService, initialQty: 1.0);
      expect(posPcs.formattedQuantity, equals('1'));

      final posKg = PosOrderItem(service: kiloanService, initialQty: 1.5);
      expect(posKg.formattedQuantity, equals('1.5'));

      posPcs.dispose();
      posKg.dispose();
    });

    test('PosOrderItem handles manual text input with dot and comma decimals', () {
      final kiloanService = ServiceModel(
        id: 'svc-kiloan',
        name: 'Cuci Kiloan',
        unitType: 'KILOAN',
        price: 6000,
        duration: 2,
        durationUnit: 'HARI',
      );

      final item = PosOrderItem(service: kiloanService, initialQty: 1.0);
      expect(item.quantity.value, equals(1.0));
      expect(item.qtyController.text, equals('1'));

      // User types "3.7" (3.7 * 6000 = 22200 -> rounded to nearest 500 = 22000)
      item.qtyController.text = '3.7';
      expect(item.quantity.value, equals(3.7));
      expect(item.subtotalRounded, equals(22000));

      // User types with comma "4,5"
      item.qtyController.text = '4,5';
      expect(item.quantity.value, equals(4.5));
      expect(item.subtotalRounded, equals(27000));

      // Stepping works from typed value
      item.increment();
      expect(item.quantity.value, equals(5.0));
      expect(item.qtyController.text, equals('5'));

      item.decrement();
      expect(item.quantity.value, equals(4.5));
      expect(item.qtyController.text, equals('4.5'));

      item.dispose();
    });

    test('MOMent Laundry round-to-nearest-500 test cases', () {
      final service = ServiceModel(
        id: 'svc-custom',
        name: 'Cuci Custom',
        unitType: 'KILOAN',
        price: 10000,
        duration: 1,
        durationUnit: 'HARI',
      );

      // 10.100 -> 10.000
      final item1 = PosOrderItem(service: service, initialQty: 1.01);
      expect(item1.subtotal, equals(10100.0));
      expect(item1.subtotalRounded, equals(10000));

      // 10.400 -> 10.500
      final item2 = PosOrderItem(service: service, initialQty: 1.04);
      expect(item2.subtotal, equals(10400.0));
      expect(item2.subtotalRounded, equals(10500));

      // 10.600 -> 10.500
      final item3 = PosOrderItem(service: service, initialQty: 1.06);
      expect(item3.subtotal, equals(10600.0));
      expect(item3.subtotalRounded, equals(10500));

      // 10.800 -> 11.000
      final item4 = PosOrderItem(service: service, initialQty: 1.08);
      expect(item4.subtotal, equals(10800.0));
      expect(item4.subtotalRounded, equals(11000));

      final controller = PosController();
      controller.orderItems.addAll([item1]);
      expect(controller.totalAmount, equals(10000));

      controller.orderItems.clear();
      controller.orderItems.addAll([item2]);
      expect(controller.totalAmount, equals(10500));

      controller.orderItems.clear();
      controller.orderItems.addAll([item3]);
      expect(controller.totalAmount, equals(10500));

      controller.orderItems.clear();
      controller.orderItems.addAll([item4]);
      expect(controller.totalAmount, equals(11000));

      // Multi-item combined sum
      controller.orderItems.clear();
      controller.orderItems.addAll([item1, item2]); // 10.000 + 10.500 = 20.500
      expect(controller.totalAmount, equals(20500));

      item1.dispose();
      item2.dispose();
      item3.dispose();
      item4.dispose();
      controller.dispose();
    });

    test('TransactionItemModel returns historicalUnitPrice from service or fallback to subtotal / quantity', () {
      final currentCatalogService = ServiceModel(
        id: 'svc-kiloan',
        name: 'Cuci Kiloan Super',
        unitType: 'KILOAN',
        price: 10000,
        duration: 2,
        durationUnit: 'HARI',
      );

      // When service is attached, historicalUnitPrice returns service.price
      final itemWithService = TransactionItemModel(
        id: 'item-hist-1',
        transactionId: 'tx-old-1',
        serviceId: 'svc-kiloan',
        quantity: 6.9,
        subtotal: 48500,
        service: currentCatalogService,
      );
      expect(itemWithService.historicalUnitPrice, equals(10000));

      // When unitPrice snapshot is stored, historicalUnitPrice returns unitPrice snapshot even if catalog changed
      final itemWithSnapshot = TransactionItemModel(
        id: 'item-hist-snapshot',
        transactionId: 'tx-snapshot',
        serviceId: 'svc-kiloan',
        unitPrice: 7000,
        quantity: 6.9,
        subtotal: 48500,
        service: currentCatalogService, // catalog price is 10000, but snapshot was 7000
      );
      expect(itemWithSnapshot.historicalUnitPrice, equals(7000));

      // When service is null, fallbacks to (subtotal / quantity).round()
      final fallbackItem = TransactionItemModel(
        id: 'item-hist-2',
        transactionId: 'tx-old-2',
        serviceId: 'svc-kiloan',
        quantity: 5.0,
        subtotal: 40000,
        service: null,
      );
      expect(fallbackItem.historicalUnitPrice, equals(8000));

      final zeroQtyItem = TransactionItemModel(
        id: 'item-hist-3',
        transactionId: 'tx-old-3',
        serviceId: 'svc-kiloan',
        quantity: 0.0,
        subtotal: 0,
        service: currentCatalogService,
      );
      expect(zeroQtyItem.historicalUnitPrice, equals(10000));
    });
  });


}
