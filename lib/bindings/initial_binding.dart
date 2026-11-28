import 'package:get/get.dart';
import '../controllers/auth_controller.dart';
import '../controllers/customer_controller.dart';
import '../controllers/main_navigation_controller.dart';
import '../controllers/payment_method_controller.dart';
import '../controllers/printer_controller.dart';
import '../controllers/service_controller.dart';
import '../controllers/transaction_controller.dart';

/// Central dependency injection binding for MOMent Laundry POS
class InitialBinding extends Bindings {
  @override
  void dependencies() {
    // Permanent core controllers throughout app lifecycle
    Get.put<AuthController>(AuthController(), permanent: true);
    Get.put<PaymentMethodController>(PaymentMethodController(), permanent: true);
    Get.put<ServiceController>(ServiceController(), permanent: true);
    Get.put<CustomerController>(CustomerController(), permanent: true);
    Get.put<TransactionController>(TransactionController(), permanent: true);

    // Navigational & device controllers (instantiated on demand, auto-recreated if needed)
    Get.lazyPut<MainNavigationController>(
      () => MainNavigationController(),
      fenix: true,
    );
    Get.lazyPut<PrinterController>(
      () => PrinterController(),
      fenix: true,
    );
  }
}
