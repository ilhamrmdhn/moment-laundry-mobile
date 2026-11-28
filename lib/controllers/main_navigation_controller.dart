import 'dart:io';
import 'package:get/get.dart';
import '../services/printer_service.dart';
import 'auth_controller.dart';
import 'customer_controller.dart';
import 'payment_method_controller.dart';
import 'service_controller.dart';
import 'transaction_controller.dart';

class MainNavigationController extends GetxController {
  final RxInt currentIndex = 0.obs;

  void changePage(int index) {
    currentIndex.value = index;
    // Otomatis refresh data terbaru saat berpindah tab
    if (index == 0) {
      if (Get.isRegistered<AuthController>()) {
        Get.find<AuthController>().refreshSessionProfile();
      }
      if (Get.isRegistered<TransactionController>()) {
        final tx = Get.find<TransactionController>();
        tx.fetchTodayStats();
        tx.fetchTransactions();
      }
    } else if (index == 1) {
      if (Get.isRegistered<TransactionController>()) {
        final tx = Get.find<TransactionController>();
        tx.fetchTransactions();
      }
    } else if (index == 2) {
      if (Get.isRegistered<CustomerController>()) {
        final cust = Get.find<CustomerController>();
        cust.fetchCustomers();
      }
    } else if (index == 3) {
      if (Get.isRegistered<AuthController>()) {
        Get.find<AuthController>().refreshSessionProfile();
      }
    }
  }

  @override
  void onReady() {
    super.onReady();
    _requestInitialPermissions();
    _ensureMasterDataLoaded();
  }

  /// Pastikan seluruh data master (pelanggan, layanan, pembayaran) termuat saat masuk ke menu utama
  void _ensureMasterDataLoaded() {
    if (Get.isRegistered<CustomerController>()) {
      final cust = Get.find<CustomerController>();
      if (cust.customers.isEmpty && !cust.isLoading.value) {
        cust.fetchCustomers();
      }
    }
    if (Get.isRegistered<ServiceController>()) {
      final srv = Get.find<ServiceController>();
      if (srv.services.isEmpty && !srv.isLoading.value) {
        srv.fetchServices();
      }
    }
    if (Get.isRegistered<PaymentMethodController>()) {
      final pm = Get.find<PaymentMethodController>();
      if (pm.paymentMethods.isEmpty && !pm.isLoading.value) {
        pm.fetchPaymentMethods();
      }
    }
    if (Get.isRegistered<TransactionController>()) {
      final tx = Get.find<TransactionController>();
      tx.fetchTodayStats();
      if (tx.transactions.isEmpty && !tx.isLoading.value) {
        tx.fetchTransactions();
      }
    }
  }

  /// Minta izin Bluetooth (Perangkat di sekitar) saat pertama kali kasir masuk ke aplikasi
  Future<void> _requestInitialPermissions() async {
    if (Platform.isAndroid) {
      final isGranted = await PrinterService.isBluetoothPermissionGranted();
      if (!isGranted) {
        await PrinterService.requestBluetoothPermissions();
      }
    }
  }
}
