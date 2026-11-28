import 'package:flutter_test/flutter_test.dart';
import 'package:laundry/services/printer_service.dart';

void main() {
  group('PrinterService Configuration Tests', () {
    test('PrinterService constants and defaults are properly defined', () {
      expect(PrinterService.keyPrinterMac, equals('printer_mac'));
      expect(PrinterService.keyPrinterName, equals('printer_name'));
      expect(PrinterService.keyPaperSize, equals('printer_paper_size'));
      expect(PrinterService.defaultPaperSize, equals('58'));
    });
  });


}
