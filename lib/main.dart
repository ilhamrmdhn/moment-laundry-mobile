import 'package:app_links/app_links.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:get/get.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'bindings/initial_binding.dart';
import 'core/constants/app_config.dart';
import 'core/constants/supabase_constants.dart';
import 'core/theme/app_theme.dart';
import 'routes/app_routes.dart';
import 'core/utils/deep_link_helper.dart';
import 'services/offline_sync_service.dart';
import 'services/receipt_settings_service.dart';
import 'views/splash/splash_view.dart';

void main() async {
  final widgetsBinding = WidgetsFlutterBinding.ensureInitialized();

  // Tahan splash screen native agar tidak ada loncatan/double splash
  FlutterNativeSplash.preserve(widgetsBinding: widgetsBinding);

  // Initialize Indonesian locale formatting for dates
  await initializeDateFormatting('id_ID', null);

  // Initialize Supabase backend
  await Supabase.initialize(
    url: SupabaseConstants.supabaseUrl,
    // ignore: deprecated_member_use
    anonKey: SupabaseConstants.supabaseAnonKey,
  );

  // Initialize Offline Sync Service & Receipt Settings
  await OfflineSyncService.init();
  await ReceiptSettingsService.init();

  // Initialize global permanent controllers via InitialBinding
  InitialBinding().dependencies();

  // Listener saat aplikasi sedang aktif/background dan menerima Deep Link
  try {
    AppLinks().uriLinkStream.listen((uri) async {
      await DeepLinkHelper.handleRecoveryUri(uri);
    });
  } catch (_) {}

  // Jalankan aplikasi segera ke SplashView tanpa blocking network calls
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      locale: const Locale('id', 'ID'),
      fallbackLocale: const Locale('id', 'ID'),
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('id', 'ID'),
        Locale('en', 'US'),
      ],
      initialBinding: InitialBinding(),
      initialRoute: AppRoutes.splash,
      getPages: AppRoutes.routes,
      unknownRoute: GetPage(
        name: '/not-found',
        page: () => const SplashView(),
      ),
    );
  }
}
