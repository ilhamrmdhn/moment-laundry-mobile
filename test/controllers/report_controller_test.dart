import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:laundry/controllers/report_controller.dart';
import 'package:laundry/models/expense_model.dart';
import 'package:laundry/models/transaction_model.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await initializeDateFormatting('id_ID', null);
  });

  group('ReportController Period and Custom Date Range Logic Tests', () {
    test('ReportController periodLabel generates accurate formatted strings', () {
      final controller = ReportController();

      controller.selectedPeriod.value = 'HARI_INI';
      expect(controller.periodLabel, equals('Hari Ini'));

      controller.selectedPeriod.value = 'BULAN_INI';
      expect(controller.periodLabel, equals('Bulan Ini'));

      controller.selectedPeriod.value = 'BULAN_LALU';
      expect(controller.periodLabel, equals('Bulan Lalu'));

      controller.selectedPeriod.value = 'KUSTOM';
      controller.customDateRange.value = DateTimeRange(
        start: DateTime(2026, 10, 15),
        end: DateTime(2026, 10, 22),
      );
      expect(controller.periodLabel, equals('15 Okt - 22 Okt'));
    });

    test('ReportController correctly sets up transactions and expenses for export', () {
      final controller = ReportController();
      controller.incomeTransactions.value = [
        TransactionModel(
          id: 'tx-1',
          invoiceNumber: 'INV-20261030-001',
          userId: 'usr-1',
          customerId: 'cust-1',
          totalAmount: 21000,
          paymentStatus: 'LUNAS',
          paymentMethod: 'QRIS',
          orderStatus: 'ANTREAN',
        ),
      ];
      controller.totalIncome.value = 21000;

      controller.expenses.value = [
        ExpenseModel(
          id: 'exp-1',
          description: 'Beli Deterjen',
          amount: 50000,
          expenseDate: DateTime(2026, 10, 30),
          userId: 'usr-1',
        ),
      ];
      controller.totalExpense.value = 50000;

      expect(controller.incomeTransactions.length, equals(1));
      expect(controller.expenses.length, equals(1));
      expect(controller.totalIncome.value, equals(21000));
      expect(controller.totalExpense.value, equals(50000));
      expect(controller.netProfit, equals(-29000));
      expect(controller.isProfitable, isFalse);
    });
  });


}
