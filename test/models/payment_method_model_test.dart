import 'package:flutter_test/flutter_test.dart';
import 'package:laundry/models/payment_method_model.dart';

void main() {
  group('PaymentMethodModel Unit and Category Tests', () {
    test('PaymentMethodModel accurately determines isCash and isNonCash', () {
      final cashMethod = PaymentMethodModel(
        id: '1',
        name: 'Tunai',
        category: 'CASH',
        description: 'Uang fisik',
      );

      expect(cashMethod.isCash, isTrue);
      expect(cashMethod.isNonCash, isFalse);
      expect(cashMethod.categoryDisplayName, equals('Tunai'));

      final qrisMethod = PaymentMethodModel(
        id: '2',
        name: 'QRIS',
        category: 'NON_CASH',
        description: 'QRIS Statis',
      );

      expect(qrisMethod.isCash, isFalse);
      expect(qrisMethod.isNonCash, isTrue);
      expect(qrisMethod.categoryDisplayName, equals('Non-Tunai'));
    });

    test('PaymentMethodModel serialization and deserialization works correctly', () {
      final json = {
        'id': 'abc-123',
        'name': 'Transfer BCA',
        'category': 'NON_CASH',
        'description': '123456789 a.n Laundry',
        'is_active': true,
      };

      final method = PaymentMethodModel.fromJson(json);
      expect(method.id, equals('abc-123'));
      expect(method.name, equals('Transfer BCA'));
      expect(method.isNonCash, isTrue);
      expect(method.isActive, isTrue);

      final serialized = method.toJson();
      expect(serialized['name'], equals('Transfer BCA'));
      expect(serialized['category'], equals('NON_CASH'));
    });
  });


}
