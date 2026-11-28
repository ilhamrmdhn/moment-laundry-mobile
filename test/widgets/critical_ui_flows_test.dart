import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:laundry/controllers/auth_controller.dart';
import 'package:laundry/controllers/customer_controller.dart';
import 'package:laundry/controllers/main_navigation_controller.dart';
import 'package:laundry/controllers/payment_method_controller.dart';
import 'package:laundry/controllers/pos_controller.dart';
import 'package:laundry/controllers/service_controller.dart';
import 'package:laundry/controllers/transaction_controller.dart';
import 'package:laundry/models/customer_model.dart';
import 'package:laundry/models/payment_method_model.dart';
import 'package:laundry/models/transaction_model.dart';
import 'package:laundry/models/user_model.dart';
import 'package:laundry/routes/app_routes.dart';
import 'package:laundry/views/customers/widgets/customer_form_sheet.dart';
import 'package:laundry/views/pos/create_order_view.dart';
import 'package:laundry/views/transactions/widgets/order_status_dialogs.dart';
import 'package:laundry/views/transactions/widgets/payment_method_picker_sheet.dart';
import 'package:laundry/views/transactions/widgets/transaction_list_card.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  late SupabaseClient dummyClient;

  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    dummyClient = SupabaseClient('https://example.supabase.co', 'test-anon-key');
  });

  setUp(() {
    Get.reset();
    SharedPreferences.setMockInitialValues({});
  });

  tearDown(() {
    Get.reset();
  });

  TransactionModel buildTx({
    required String paymentStatus,
    String? paymentMethod,
  }) {
    return TransactionModel(
      id: 'tx-1',
      invoiceNumber: 'INV-20261128-001',
      userId: 'user-1',
      customerId: 'cust-1',
      totalAmount: 25000,
      paymentStatus: paymentStatus,
      paymentMethod: paymentMethod,
      orderStatus: 'ANTREAN',
      createdAt: DateTime(2026, 11, 28, 10, 0),
      customer: CustomerModel(
        id: 'cust-1',
        name: 'Budi Santoso',
        phone: '6281234567890',
      ),
    );
  }

  void configureViewport(WidgetTester tester) {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
  }

  group('Critical UI Regression Flows', () {
    testWidgets(
      'Cold-start Tab Transaksi -> Order Baru registers PosController via AppRoutes without grey screen',
      (tester) async {
        configureViewport(tester);

        Get.put(AuthController(supabaseClient: dummyClient));
        Get.put(TransactionController(supabaseClient: dummyClient));
        Get.put(CustomerController(supabaseClient: dummyClient));
        Get.put(ServiceController(supabaseClient: dummyClient));
        Get.put(PaymentMethodController(supabaseClient: dummyClient));
        Get.put(MainNavigationController());

        expect(Get.isRegistered<PosController>(), isFalse);

        await tester.pumpWidget(
          GetMaterialApp(
            initialRoute: AppRoutes.home,
            getPages: AppRoutes.routes,
          ),
        );
        await tester.pump();

        await tester.tap(find.text('Transaksi'));
        await tester.pumpAndSettle();

        expect(find.text('Order Baru'), findsOneWidget);
        await tester.tap(find.text('Order Baru'));
        await tester.pumpAndSettle();

        expect(find.byType(CreateOrderView), findsOneWidget);
        expect(Get.isRegistered<PosController>(), isTrue);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'confirmCancelOrder for KASIR unpaid order requires PIN and triggers 30s lockout after 5 wrong attempts',
      (tester) async {
        configureViewport(tester);
        final hashedPin = sha256.convert(utf8.encode('654321')).toString();
        SharedPreferences.setMockInitialValues({
          AuthController.keyOwnerPin: hashedPin,
        });

        final auth = Get.put(AuthController(supabaseClient: dummyClient));
        auth.currentUser.value = UserModel(
          id: 'k1',
          fullName: 'Kasir',
          role: 'KASIR',
        );

        final tx = buildTx(paymentStatus: 'BELUM');

        await tester.pumpWidget(
          GetMaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (ctx) => Center(
                  child: ElevatedButton(
                    onPressed: () {
                      OrderStatusDialogs.confirmCancelOrder(ctx, tx);
                    },
                    child: const Text('Buka Batal'),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Buka Batal'));
        await tester.pumpAndSettle();

        expect(find.text('Otorisasi PIN Owner Diperlukan'), findsOneWidget);
        expect(
          find.text(
            'Masukkan 6 digit PIN Owner untuk menyetujui pembatalan pesanan:',
          ),
          findsOneWidget,
        );
        expect(find.textContaining('Pesanan sudah LUNAS'), findsNothing);

        for (int i = 0; i < 4; i++) {
          await tester.enterText(find.byType(TextField), '111111');
          await tester.tap(find.text('Ya, Batalkan'));
          await tester.pumpAndSettle();
          expect(
            find.text('PIN Otorisasi Owner salah. Hubungi Owner.'),
            findsOneWidget,
          );
        }

        await tester.enterText(find.byType(TextField), '111111');
        await tester.tap(find.text('Ya, Batalkan'));
        await tester.pump();

        expect(
          find.textContaining('Terlalu banyak percobaan salah'),
          findsOneWidget,
        );
        expect(find.textContaining('Tunggu ('), findsOneWidget);
        final pinField = tester.widget<TextField>(find.byType(TextField));
        expect(pinField.enabled, isFalse);

        // Tutup dialog agar Timer.periodic dibatalkan bersih sebelum test selesai
        await tester.tap(find.text('Batal'));
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'confirmCancelOrder for KASIR paid order shows refund warning and returns true on valid PIN',
      (tester) async {
        configureViewport(tester);
        final hashedPin = sha256.convert(utf8.encode('654321')).toString();
        SharedPreferences.setMockInitialValues({
          AuthController.keyOwnerPin: hashedPin,
        });

        final auth = Get.put(AuthController(supabaseClient: dummyClient));
        auth.currentUser.value = UserModel(
          id: 'k1',
          fullName: 'Kasir',
          role: 'KASIR',
        );

        final tx = buildTx(paymentStatus: 'LUNAS', paymentMethod: 'Tunai');
        bool? dialogResult;

        await tester.pumpWidget(
          GetMaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (ctx) => Center(
                  child: ElevatedButton(
                    onPressed: () async {
                      dialogResult =
                          await OrderStatusDialogs.confirmCancelOrder(ctx, tx);
                    },
                    child: const Text('Buka Batal'),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Buka Batal'));
        await tester.pumpAndSettle();

        expect(find.textContaining('Pesanan sudah LUNAS'), findsOneWidget);
        expect(
          find.text(
            'Masukkan 6 digit PIN Owner untuk menyetujui pembatalan & pengembalian dana:',
          ),
          findsOneWidget,
        );

        await tester.enterText(find.byType(TextField), '654321');
        await tester.tap(find.text('Ya, Batalkan'));
        await tester.pumpAndSettle();

        expect(dialogResult, isTrue);
      },
    );

    testWidgets(
      'confirmCancelOrder for ADMIN paid order skips Owner PIN box and confirms directly',
      (tester) async {
        configureViewport(tester);
        final auth = Get.put(AuthController(supabaseClient: dummyClient));
        auth.currentUser.value = UserModel(
          id: 'a1',
          fullName: 'Owner',
          role: 'ADMIN',
        );

        final tx = buildTx(paymentStatus: 'LUNAS', paymentMethod: 'QRIS');
        bool? dialogResult;

        await tester.pumpWidget(
          GetMaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (ctx) => Center(
                  child: ElevatedButton(
                    onPressed: () async {
                      dialogResult =
                          await OrderStatusDialogs.confirmCancelOrder(ctx, tx);
                    },
                    child: const Text('Buka Batal'),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Buka Batal'));
        await tester.pumpAndSettle();

        expect(find.text('Otorisasi PIN Owner Diperlukan'), findsNothing);
        await tester.tap(find.text('Ya, Batalkan'));
        await tester.pumpAndSettle();

        expect(dialogResult, isTrue);
      },
    );

    testWidgets(
      'CustomerFormSheet edit mode displays local 08 format and validates phone prefix and length',
      (tester) async {
        configureViewport(tester);
        final customerController =
            Get.put(CustomerController(supabaseClient: dummyClient));
        final customer = CustomerModel(
          id: 'c1',
          name: 'Budi',
          phone: '6281598764976',
        );

        await tester.pumpWidget(
          GetMaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (ctx) => Center(
                  child: ElevatedButton(
                    onPressed: () {
                      CustomerFormSheet.show(ctx, customerController, customer);
                    },
                    child: const Text('Edit Pelanggan'),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Edit Pelanggan'));
        await tester.pumpAndSettle();

        expect(customerController.phoneController.text, equals('081598764976'));
        expect(find.text('081598764976'), findsOneWidget);

        // Tolak awalan selain 08 atau 628
        customerController.phoneController.text = '1234567890';
        expect(customerController.formKey.currentState!.validate(), isFalse);
        await tester.pump();
        expect(find.text('Awali nomor dengan 08 atau 628'), findsOneWidget);

        // Tolak panjang lokal < 10 digit
        customerController.phoneController.text = '0812345';
        expect(customerController.formKey.currentState!.validate(), isFalse);
        await tester.pump();
        expect(find.text('Nomor HP minimal 10 digit'), findsOneWidget);

        // Terima format 08... dan 628... yang valid
        customerController.phoneController.text = '081234567890';
        expect(customerController.formKey.currentState!.validate(), isTrue);

        customerController.phoneController.text = '6281234567890';
        expect(customerController.formKey.currentState!.validate(), isTrue);
      },
    );

    testWidgets(
      'PaymentMethodPickerSheet enforces 2-step confirmation and hides inactive methods',
      (tester) async {
        configureViewport(tester);
        final pmController =
            Get.put(PaymentMethodController(supabaseClient: dummyClient));
        pmController.paymentMethods.value = [
          PaymentMethodModel(id: 'pm-1', name: 'Tunai', category: 'CASH', isActive: true),
          PaymentMethodModel(id: 'pm-2', name: 'QRIS', category: 'NON_CASH', isActive: true),
          PaymentMethodModel(id: 'pm-3', name: 'Transfer', category: 'NON_CASH', isActive: false),
        ];

        String? chosenMethod;

        await tester.pumpWidget(
          GetMaterialApp(
            home: Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () async {
                    chosenMethod = await PaymentMethodPickerSheet.show();
                  },
                  child: const Text('Pilih Bayar'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Pilih Bayar'));
        await tester.pumpAndSettle();

        expect(find.text('Tunai'), findsOneWidget);
        expect(find.text('QRIS'), findsOneWidget);
        expect(find.text('Transfer'), findsNothing);

        final disabledBtnFinder = find.ancestor(
          of: find.text('Konfirmasi Pembayaran'),
          matching: find.byType(ElevatedButton),
        );
        expect(
          tester.widget<ElevatedButton>(disabledBtnFinder).onPressed,
          isNull,
        );

        await tester.tap(find.text('QRIS'));
        await tester.pump();

        final activeBtnFinder = find.ancestor(
          of: find.text('Konfirmasi (QRIS)'),
          matching: find.byType(ElevatedButton),
        );
        expect(activeBtnFinder, findsOneWidget);
        expect(
          tester.widget<ElevatedButton>(activeBtnFinder).onPressed,
          isNotNull,
        );

        await tester.tap(find.text('Konfirmasi (QRIS)'));
        await tester.pumpAndSettle();

        expect(chosenMethod, equals('QRIS'));
      },
    );

    testWidgets(
      'TransactionListCard renders long offline invoice and status badges without overflow on 360dp screen',
      (tester) async {
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final offlineTx = TransactionModel(
          id: 'off_32774',
          invoiceNumber: 'INV-20261128-OFF32774',
          userId: 'user-1',
          customerId: 'cust-1',
          totalAmount: 15000,
          paymentStatus: 'BELUM',
          orderStatus: 'SIAP AMBIL',
          createdAt: DateTime(2026, 11, 28, 17, 29),
          estCompletedAt: DateTime(2026, 12, 1, 17, 29),
          customer: CustomerModel(
            id: 'cust-1',
            name: 'Qa Stress',
            phone: '6289988776655',
          ),
        );

        await tester.pumpWidget(
          GetMaterialApp(
            home: Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(16),
                child: TransactionListCard(tx: offlineTx),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('INV-20261128-OFF32774'), findsOneWidget);
        expect(find.text('SIAP AMBIL'), findsOneWidget);
        expect(find.text('BELUM BAYAR'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
