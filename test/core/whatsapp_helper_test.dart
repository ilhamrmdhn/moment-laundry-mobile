import 'package:flutter_test/flutter_test.dart';
import 'package:laundry/core/utils/whatsapp_helper.dart';

void main() {
  group('Indonesian Phone Number Matching Tests', () {
    test('WhatsAppHelper.isPhoneMatch matches 08 prefix when stored as 628', () {
      const stored = '628159827491';
      // User types with 08 prefix
      expect(WhatsAppHelper.isPhoneMatch(stored, '0815'), isTrue);
      expect(WhatsAppHelper.isPhoneMatch(stored, '08159827491'), isTrue);
      expect(WhatsAppHelper.isPhoneMatch(stored, '08'), isTrue);

      // User types with 628 prefix
      expect(WhatsAppHelper.isPhoneMatch(stored, '62815'), isTrue);

      // User types partial suffix
      expect(WhatsAppHelper.isPhoneMatch(stored, '27491'), isTrue);

      // Non-matching numbers
      expect(WhatsAppHelper.isPhoneMatch(stored, '0812'), isFalse);
      expect(WhatsAppHelper.isPhoneMatch(stored, '9999'), isFalse);
    });

    test('WhatsAppHelper.isPhoneMatch matches 628 prefix when stored as 08', () {
      const stored = '085777150180';
      expect(WhatsAppHelper.isPhoneMatch(stored, '62857'), isTrue);
      expect(WhatsAppHelper.isPhoneMatch(stored, '0857'), isTrue);
      expect(WhatsAppHelper.isPhoneMatch(stored, '150180'), isTrue);
      expect(WhatsAppHelper.isPhoneMatch(stored, '0812'), isFalse);
    });
  });


}
