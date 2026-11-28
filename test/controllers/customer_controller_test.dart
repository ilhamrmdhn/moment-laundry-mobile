import 'package:flutter_test/flutter_test.dart';
import 'package:laundry/controllers/customer_controller.dart';
import 'package:laundry/models/customer_model.dart';
import 'package:laundry/services/offline_sync_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
  });

  group('CustomerController Duplicate Phone Detection Tests', () {
    test('findDuplicateCustomer detects duplicate phone in 08, 62, and formatted variants', () {
      final customerController = CustomerController();
      customerController.customers.value = [
        CustomerModel(
          id: 'cust-1',
          name: 'Aul',
          phone: '6281516464697',
        ),
      ];

      // Exact match
      expect(customerController.findDuplicateCustomer('6281516464697'), isNotNull);
      expect(customerController.findDuplicateCustomer('6281516464697')?.name, equals('Aul'));

      // 08 variant match
      expect(customerController.findDuplicateCustomer('081516464697'), isNotNull);
      expect(customerController.findDuplicateCustomer('081516464697')?.name, equals('Aul'));

      // Formatted with spaces / dashes
      expect(customerController.findDuplicateCustomer('0815-1646-4697'), isNotNull);

      // Exclude own ID on edit
      expect(customerController.findDuplicateCustomer('081516464697', excludeId: 'cust-1'), isNull);

      // Different phone
      expect(customerController.findDuplicateCustomer('081299998888'), isNull);
    });

    test('formatName properly capitalizes first letter of each word', () {
      expect(CustomerController.formatName('rangga'), equals('Rangga'));
      expect(CustomerController.formatName('rangga widodo'), equals('Rangga Widodo'));
      expect(CustomerController.formatName('BU SITI AMINAH'), equals('Bu Siti Aminah'));
      expect(CustomerController.formatName('  pak   joko  '), equals('Pak Joko'));
      expect(CustomerController.formatName(''), equals(''));
    });

    test('OfflineSyncService.hasInternetConnection caches status without crashing', () async {
      final isConn1 = await OfflineSyncService.hasInternetConnection();
      final isConn2 = await OfflineSyncService.hasInternetConnection();
      expect(isConn1, equals(isConn2));
    });
    test('prepareEdit populates phoneController with local 08 format', () {
      final customerController = CustomerController();
      customerController.prepareEdit(
        CustomerModel(
          id: 'cust-1',
          name: 'Hsjshs',
          phone: '6281598764976',
          address: 'wus',
        ),
      );

      expect(customerController.nameController.text, equals('Hsjshs'));
      expect(customerController.phoneController.text, equals('081598764976'));
      expect(customerController.addressController.text, equals('wus'));
    });
  });
}
