import 'package:get/get.dart';
import '../controllers/pos_controller.dart';
import '../controllers/report_controller.dart';
import '../views/auth/login_view.dart';
import '../views/auth/register_view.dart';
import '../views/auth/reset_password_view.dart';
import '../views/splash/splash_view.dart';
import '../views/customers/customer_list_view.dart';
import '../views/main/main_navigation_view.dart';
import '../views/payment_methods/payment_method_list_view.dart';
import '../views/printer/printer_settings_view.dart';
import '../views/pos/create_order_view.dart';
import '../views/reports/report_view.dart';
import '../views/services/service_list_view.dart';
import '../views/settings/receipt_settings_view.dart';
import '../views/profile/about_app_view.dart';

class AppRoutes {
  static const String login = '/login';
  static const String register = '/register';
  static const String home = '/home';
  static const String services = '/services';
  static const String customers = '/customers';
  static const String createOrder = '/create-order';
  static const String reports = '/reports';
  static const String paymentMethods = '/payment-methods';
  static const String printerSettings = '/printer-settings';
  static const String receiptSettings = '/receipt-settings';
  static const String aboutApp = '/about-app';
  static const String resetPassword = '/reset-password';
  static const String splash = '/splash';

  static final List<GetPage> routes = [
    GetPage(
      name: '/',
      page: () => const SplashView(),
      transition: Transition.fadeIn,
    ),
    GetPage(
      name: splash,
      page: () => const SplashView(),
      transition: Transition.fadeIn,
    ),
    GetPage(
      name: resetPassword,
      page: () => const ResetPasswordView(),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: login,
      page: () => const LoginView(),
      transition: Transition.fadeIn,
    ),
    GetPage(
      name: register,
      page: () => const RegisterView(),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: home,
      page: () => const MainNavigationView(),
      transition: Transition.fadeIn,
    ),
    GetPage(
      name: services,
      page: () => const ServiceListView(),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: customers,
      page: () => const CustomerListView(),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: createOrder,
      page: () => const CreateOrderView(),
      binding: BindingsBuilder(() {
        Get.lazyPut<PosController>(() => PosController(), fenix: true);
      }),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: reports,
      page: () => const ReportView(),
      binding: BindingsBuilder(() {
        Get.lazyPut<ReportController>(() => ReportController(), fenix: true);
      }),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: paymentMethods,
      page: () => const PaymentMethodListView(),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: printerSettings,
      page: () => const PrinterSettingsView(),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: receiptSettings,
      page: () => const ReceiptSettingsView(),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: aboutApp,
      page: () => const AboutAppView(),
      transition: Transition.rightToLeft,
    ),
  ];
}
