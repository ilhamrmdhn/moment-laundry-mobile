import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/auth_controller.dart';
import '../../controllers/report_controller.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_icons.dart';
import '../../core/utils/snackbar_helper.dart';
import 'widgets/expense_form_sheet.dart';
import 'widgets/report_expense_list.dart';
import 'widgets/report_financial_cards.dart';
import 'widgets/report_income_list.dart';
import 'widgets/report_options_sheet.dart';
import '../widgets/admin_access_denied_scaffold.dart';

class ReportView extends StatefulWidget {
  const ReportView({super.key});

  @override
  State<ReportView> createState() => _ReportViewState();
}

class _ReportViewState extends State<ReportView>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _iconsPrecached = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_iconsPrecached) {
      _iconsPrecached = true;
      precacheImage(const AssetImage(AppIcons.moneyBag), context);
      precacheImage(const AssetImage(AppIcons.expense), context);
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authController = Get.find<AuthController>();
    final reportController = Get.find<ReportController>();
    if (!authController.isAdmin) {
      return const AdminAccessDeniedScaffold(
        title: 'Laporan Keuangan',
        featureName: 'Menu Laporan Keuangan',
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Laporan Keuangan'),
        actions: [
          IconButton(
            icon: const Icon(Icons.more_vert_rounded),
            tooltip: 'Opsi Laporan',
            onPressed: () => ReportOptionsSheet.show(context, reportController),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        child: Obx(() {

          // Initial loading gate: Cegah kedipan/flicer status surplus Rp 0 sebelum data selesai ditarik
          if (reportController.isLoading.value &&
              !reportController.hasLoadedOnce.value) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          // Full-page offline state jika belum pernah memuat data dari internet
          if (reportController.isOfflineMode.value &&
              !reportController.hasLoadedOnce.value) {
            return _buildOfflineEmptyState(context, reportController);
          }

          return RefreshIndicator(
            onRefresh: () => reportController.fetchReportData(),
            color: AppColors.primary,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(18.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Period Filter Chips
                  _buildPeriodFilter(context, reportController),
                  const SizedBox(height: 18),

                  // Offline Notice Banner jika sedang offline tapi menampilkan data sebelumnya
                  if (reportController.isOfflineMode.value)
                    _buildOfflineBanner(reportController),

                  // Financial Summary Cards
                  ReportFinancialCards(controller: reportController),
                  const SizedBox(height: 20),

                  // Action Button: Catat Pengeluaran
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Rincian Arus Kas',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      ElevatedButton.icon(
                        onPressed: () {
                          if (reportController.isOfflineMode.value) {
                            SnackbarHelper.warning(
                              'Pencatatan biaya operasional memerlukan koneksi internet agar tersimpan ke pembukuan toko.',
                              title: 'Mode Offline',
                            );
                            return;
                          }
                          ExpenseFormSheet.show(context, reportController);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          minimumSize: const Size(0, 36),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 8),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: const Text(
                          'Catat Biaya',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Tab Pemasukan & Pengeluaran
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: TabBar(
                      controller: _tabController,
                      indicatorColor: AppColors.primary,
                      indicatorWeight: 3,
                      labelColor: AppColors.primary,
                      unselectedLabelColor: AppColors.textSecondary,
                      labelStyle: const TextStyle(fontWeight: FontWeight.bold),
                      tabs: [
                        Tab(
                          text:
                              'Pemasukan (${reportController.incomeTransactions.length})',
                        ),
                        Tab(
                          text:
                              'Pengeluaran (${reportController.expenses.length})',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Tab Content (Responsive height for comfortable list scrolling)
                  Builder(
                    builder: (ctx) {
                      final screenHeight = MediaQuery.of(ctx).size.height;
                      final tabHeight =
                          (screenHeight * 0.52).clamp(420.0, 680.0);

                      return SizedBox(
                        height: tabHeight,
                        child: TabBarView(
                          controller: _tabController,
                          children: [
                            // Tab 1: Pemasukan
                            ReportIncomeList(controller: reportController),

                            // Tab 2: Pengeluaran
                            ReportExpenseList(controller: reportController),
                          ],
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }



  /// Full-page offline state jika belum pernah memuat data
  Widget _buildOfflineEmptyState(
      BuildContext context, ReportController reportController) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: const Color(0xFFFFFBEB),
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFFFDE68A), width: 2),
              ),
              child: const Icon(
                Icons.wifi_off_rounded,
                size: 52,
                color: Color(0xFFD97706),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Laporan Memerlukan Internet',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 10),
            const Text(
              'Rekapitulasi arus kas, laba bersih, dan pos pengeluaran dihitung langsung dari server pusat database toko.\n\nHubungkan HP ke koneksi internet atau WiFi untuk memuat laporan keuangan terbaru.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: AppColors.textSecondary,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () => reportController.fetchReportData(),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(Icons.refresh_rounded, size: 20),
              label: const Text(
                'Coba Muat Ulang',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Banner status offline saat menampilkan data terakhir yang ada di perangkat
  Widget _buildOfflineBanner(ReportController reportController) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFFDE68A)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 2),
            child: Icon(
              Icons.cloud_off_rounded,
              size: 18,
              color: Color(0xFFD97706),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Mode Offline',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF92400E),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Perangkat sedang offline. Data di bawah adalah riwayat terakhir yang tersimpan. Hubungkan internet untuk memperbarui perhitungan laba-rugi & mencatat pengeluaran.',
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.amber.shade900,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Period Selector Chips: Hari Ini, Bulan Ini, Semua, Kustom
  Widget _buildPeriodFilter(
      BuildContext context, ReportController controller) {
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          _buildFilterChip(
            title: 'Hari Ini',
            period: 'HARI_INI',
            controller: controller,
          ),
          const SizedBox(width: 4),
          _buildFilterChip(
            title: 'Bulan Ini',
            period: 'BULAN_INI',
            controller: controller,
          ),
          const SizedBox(width: 4),
          _buildFilterChip(
            title: 'Bulan Lalu',
            period: 'BULAN_LALU',
            controller: controller,
          ),
          const SizedBox(width: 4),
          _buildCustomDateFilterChip(
            context: context,
            controller: controller,
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip({
    required String title,
    required String period,
    required ReportController controller,
  }) {
    final isSelected = controller.selectedPeriod.value == period;

    return Expanded(
      child: InkWell(
        onTap: () => controller.setPeriod(period),
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                  color: isSelected ? Colors.white : AppColors.textSecondary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCustomDateFilterChip({
    required BuildContext context,
    required ReportController controller,
  }) {
    final isSelected = controller.selectedPeriod.value == 'KUSTOM';
    final label = isSelected ? controller.periodLabel : 'Kustom';

    return Expanded(
      child: InkWell(
        onTap: () async {
          final now = DateTime.now();
          final initialRange = controller.customDateRange.value ??
              DateTimeRange(
                start: now.subtract(const Duration(days: 7)),
                end: now,
              );
          final picked = await showDateRangePicker(
            context: context,
            firstDate: DateTime(2020),
            lastDate: DateTime(now.year + 2),
            initialDateRange: initialRange,
            locale: const Locale('id', 'ID'),
            helpText: 'RENTANG TANGGAL (MAKS. 31 HARI)',
            cancelText: 'BATAL',
            confirmText: 'PILIH',
            saveText: 'PILIH',
            builder: (context, child) {
              return Theme(
                data: Theme.of(context).copyWith(
                  colorScheme: const ColorScheme.light(
                    primary: AppColors.primary,
                    onPrimary: Colors.white,
                    surface: AppColors.surface,
                    onSurface: AppColors.textPrimary,
                  ),
                ),
                child: child!,
              );
            },
          );
          if (picked != null) {
            controller.setCustomDateRange(picked);
          }
        },
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                  color: isSelected ? Colors.white : AppColors.textSecondary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
