import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/constants/app_colors.dart';
import '../core/utils/error_helper.dart';
import '../core/utils/snackbar_helper.dart';
import '../models/expense_model.dart';
import '../models/transaction_model.dart';
import '../services/excel_export_service.dart';
import '../services/offline_sync_service.dart';
import 'auth_controller.dart';

class ReportController extends GetxController {
  final SupabaseClient? _customClient;
  SupabaseClient get _supabase => _customClient ?? Supabase.instance.client;

  ReportController({SupabaseClient? supabaseClient})
      : _customClient = supabaseClient;

  // Selected filter period: 'HARI_INI', 'BULAN_INI', 'BULAN_LALU', 'KUSTOM'
  final RxString selectedPeriod = 'HARI_INI'.obs;
  final Rxn<DateTimeRange> customDateRange = Rxn<DateTimeRange>();
  final RxBool isLoading = true.obs;
  final RxBool hasLoadedOnce = false.obs;
  final RxBool isOfflineMode = false.obs;
  final RxBool isSubmittingExpense = false.obs;
  final RxBool isExporting = false.obs;

  // Data Observables
  final RxList<TransactionModel> incomeTransactions = <TransactionModel>[].obs;
  final RxList<ExpenseModel> expenses = <ExpenseModel>[].obs;

  // Financial Metrics
  final RxDouble totalIncome = 0.0.obs;
  final RxDouble totalExpense = 0.0.obs;
  final RxDouble cashIncome = 0.0.obs;
  final RxDouble nonCashIncome = 0.0.obs;

  double get netProfit => totalIncome.value - totalExpense.value;
  bool get isProfitable => netProfit >= 0;

  String get periodLabel {
    switch (selectedPeriod.value) {
      case 'HARI_INI':
        return 'Hari Ini';
      case 'BULAN_INI':
        return 'Bulan Ini';
      case 'BULAN_LALU':
        return 'Bulan Lalu';
      case 'KUSTOM':
        if (customDateRange.value != null) {
          final s = customDateRange.value!.start;
          final e = customDateRange.value!.end;
          try {
            return '${DateFormat('dd MMM', 'id_ID').format(s)} - ${DateFormat('dd MMM', 'id_ID').format(e)}';
          } catch (_) {
            return '${DateFormat('dd MMM').format(s)} - ${DateFormat('dd MMM').format(e)}';
          }
        }
        return 'Kustom';
      default:
        return 'Periode';
    }
  }

  @override
  void onInit() {
    super.onInit();
    try {
      fetchReportData();
    } catch (_) {}
  }

  void setPeriod(String period) {
    if (period == 'KUSTOM') return;
    if (selectedPeriod.value != period) {
      if (isOfflineMode.value) {
        SnackbarHelper.warning(
          'Penggantian periode laporan memerlukan koneksi internet.',
          title: 'Mode Offline',
        );
        return;
      }
      selectedPeriod.value = period;
      fetchReportData();
    }
  }

  void setCustomDateRange(DateTimeRange range) {
    if (isOfflineMode.value) {
      SnackbarHelper.warning(
        'Filter rentang tanggal kustom memerlukan koneksi internet.',
        title: 'Mode Offline',
      );
      return;
    }
    // Hitung total hari kalender inklusif (contoh: 1 Nov s/d 2 Nov adalah 2 hari)
    final totalDays = range.duration.inDays + 1;
    if (totalDays > 31) {
      SnackbarHelper.warning(
        'Rentang tanggal maksimal 31 hari (Anda memilih $totalDays hari).',
        title: 'Rentang Terlalu Panjang',
      );
      return;
    }
    customDateRange.value = range;
    selectedPeriod.value = 'KUSTOM';
    fetchReportData();
  }

  /// FR-15: Query financial report (Income & Expense) based on date filter
  Future<void> fetchReportData() async {
    final authController = Get.isRegistered<AuthController>()
        ? Get.find<AuthController>()
        : AuthController();

    // FR-04: Role Access Guard
    final isAdmin =
        authController.currentUser.value?.isAdmin ??
        (authController.currentUserEmail.toLowerCase().contains('admin'));
    if (!isAdmin) {
      // Do not fetch financial data if role is not admin
      return;
    }

    // Fast-path: jika offline, jangan menggantung pada query Supabase
    final hasNet = await OfflineSyncService.hasInternetConnection();
    isOfflineMode.value = !hasNet;
    if (!hasNet) {
      isLoading.value = false;
      return;
    }

    isLoading.value = true;
    try {
      isOfflineMode.value = false;
      final now = DateTime.now();
      DateTime? startDate;
      DateTime? endDate;

      if (selectedPeriod.value == 'HARI_INI') {
        startDate = DateTime(now.year, now.month, now.day);
        endDate = DateTime(now.year, now.month, now.day, 23, 59, 59, 999);
      } else if (selectedPeriod.value == 'BULAN_INI') {
        startDate = DateTime(now.year, now.month, 1);
        final lastDay = DateTime(now.year, now.month + 1, 0).day;
        endDate = DateTime(now.year, now.month, lastDay, 23, 59, 59, 999);
      } else if (selectedPeriod.value == 'BULAN_LALU') {
        final prevMonthDate = DateTime(now.year, now.month - 1, 1);
        startDate = DateTime(prevMonthDate.year, prevMonthDate.month, 1);
        final lastDay =
            DateTime(prevMonthDate.year, prevMonthDate.month + 1, 0).day;
        endDate = DateTime(
            prevMonthDate.year, prevMonthDate.month, lastDay, 23, 59, 59, 999);
      } else if (selectedPeriod.value == 'KUSTOM' &&
          customDateRange.value != null) {
        final start = customDateRange.value!.start;
        final end = customDateRange.value!.end;
        startDate = DateTime(start.year, start.month, start.day);
        endDate = DateTime(end.year, end.month, end.day, 23, 59, 59, 999);
      }

      // 1. Query Pemasukan (Paid Transactions)
      PostgrestFilterBuilder txFilter = _supabase
          .from('transactions')
          .select('''
            *,
            customers (*),
            transaction_items (
              *,
              services (*)
            )
          ''')
          .eq('payment_status', 'LUNAS');

      if (startDate != null && endDate != null) {
        final startUtc = startDate.toUtc().toIso8601String();
        final endUtc = endDate.toUtc().toIso8601String();
        // Arus Kas Akuntansi (Cash Basis):
        // Filter transaksi berdasarkan paid_at (waktu uang fisik diterima kasir),
        // dengan fallback ke created_at jika paid_at null (transaksi lawas).
        txFilter = txFilter.or(
          'and(paid_at.gte.$startUtc,paid_at.lte.$endUtc),and(paid_at.is.null,created_at.gte.$startUtc,created_at.lte.$endUtc)',
        );
      }

      // 2. Query Pengeluaran (Operational Expenses)
      PostgrestFilterBuilder expFilter = _supabase.from('expenses').select('*');

      if (startDate != null && endDate != null) {
        final startStr =
            '${startDate.year}-${startDate.month.toString().padLeft(2, '0')}-${startDate.day.toString().padLeft(2, '0')}';
        final endStr =
            '${endDate.year}-${endDate.month.toString().padLeft(2, '0')}-${endDate.day.toString().padLeft(2, '0')}';
        expFilter = expFilter
            .gte('expense_date', startStr)
            .lte('expense_date', endStr);
      }

      // 3. Eksekusi kedua query secara paralel (Future.wait) agar tidak terjadi race condition
      // dan mencegah kedipan / flicer intermediate status (misal surplus sebelum defisit)
      final results = await Future.wait([
        txFilter.order('created_at', ascending: false),
        expFilter.order('expense_date', ascending: false),
      ]).timeout(const Duration(seconds: 4));

      final txRes = results[0];
      final expRes = results[1];

      final parsedIncome = (txRes as List)
          .map((json) => TransactionModel.fromJson(json))
          .toList();

      final parsedExpenses = (expRes as List)
          .map((json) => ExpenseModel.fromJson(json))
          .toList();

      final newTotalIncome = parsedIncome.fold<double>(
        0.0,
        (sum, item) => sum + item.totalAmount.toDouble(),
      );

      double cashSum = 0.0;
      double nonCashSum = 0.0;
      for (final tx in parsedIncome) {
        final method = (tx.paymentMethod ?? 'Tunai').trim().toLowerCase();
        if (method == 'tunai' || method == 'cash') {
          cashSum += tx.totalAmount.toDouble();
        } else {
          nonCashSum += tx.totalAmount.toDouble();
        }
      }

      final newTotalExpense = parsedExpenses.fold<double>(
        0.0,
        (sum, item) => sum + item.amount.toDouble(),
      );

      // 4. Update seluruh observable reaktif secara atomik/serentak dalam 1 batch
      incomeTransactions.value = parsedIncome;
      expenses.value = parsedExpenses;
      cashIncome.value = cashSum;
      nonCashIncome.value = nonCashSum;
      totalIncome.value = newTotalIncome;
      totalExpense.value = newTotalExpense;
      hasLoadedOnce.value = true;
    } on SocketException {
      isOfflineMode.value = true;
      SnackbarHelper.warning(
        'Tidak dapat memuat laporan karena offline.',
        title: 'Koneksi Terputus',
      );
    } on TimeoutException {
      isOfflineMode.value = true;
    } catch (e) {
      if (ErrorHelper.isNetworkError(e)) {
        isOfflineMode.value = true;
      }
      SnackbarHelper.error(
        ErrorHelper.getHumanReadableMessage(e),
        title: 'Gagal Memuat Laporan',
      );
    } finally {
      isLoading.value = false;
    }
  }

  /// FR-14: Record operational expense
  Future<void> addExpense({
    required String description,
    required num amount,
    required DateTime expenseDate,
  }) async {
    final hasNet = await OfflineSyncService.hasInternetConnection();
    if (!hasNet) {
      isOfflineMode.value = true;
      SnackbarHelper.warning(
        'Tidak dapat mencatat pengeluaran saat offline. Silakan hubungkan internet.',
        title: 'Mode Offline',
      );
      return;
    }
    if (description.trim().isEmpty) {
      SnackbarHelper.warning(
        'Silakan masukkan keterangan pengeluaran.',
        title: 'Keterangan Kosong',
      );
      return;
    }

    if (amount <= 0) {
      SnackbarHelper.warning(
        'Masukkan nominal pengeluaran yang valid.',
        title: 'Nominal Tidak Valid',
      );
      return;
    }

    isSubmittingExpense.value = true;
    try {
      final currentUserId = _supabase.auth.currentUser?.id;
      if (currentUserId == null) {
        SnackbarHelper.error(
          'Silakan login kembali.',
          title: 'Sesi Berakhir',
        );
        return;
      }

      final dateStr =
          '${expenseDate.year}-${expenseDate.month.toString().padLeft(2, '0')}-${expenseDate.day.toString().padLeft(2, '0')}';

      await _supabase.from('expenses').insert({
        'description': description.trim(),
        'amount': amount,
        'expense_date': dateStr,
        'user_id': currentUserId,
      });

      Get.back(); // Close modal/dialog
      SnackbarHelper.success(
        'Pengeluaran operasional berhasil disimpan.',
        title: 'Pengeluaran Dicatat',
      );

      await fetchReportData();
    } catch (e) {
      SnackbarHelper.error(
        ErrorHelper.getHumanReadableMessage(e),
        title: 'Gagal Menyimpan',
      );
    } finally {
      isSubmittingExpense.value = false;
    }
  }

  /// Delete expense record
  Future<void> deleteExpense(String expenseId) async {
    try {
      await _supabase.from('expenses').delete().eq('id', expenseId);
      expenses.removeWhere((item) => item.id == expenseId);
      totalExpense.value = expenses.fold<double>(
        0.0,
        (sum, item) => sum + item.amount.toDouble(),
      );

      SnackbarHelper.success(
        'Data pengeluaran berhasil dihapus.',
        title: 'Pengeluaran Dihapus',
      );
    } catch (e) {
      SnackbarHelper.error(
        ErrorHelper.getHumanReadableMessage(e),
        title: 'Gagal Menghapus',
      );
    }
  }

  /// Export data laporan keuangan ke file Excel (.xlsx) sesuai periode aktif
  Future<void> exportToExcel() async {
    if (isExporting.value) return;

    if (incomeTransactions.isEmpty && expenses.isEmpty) {
      SnackbarHelper.warning(
        'Tidak ada data transaksi atau pengeluaran pada periode ini untuk diekspor.',
        title: 'Data Kosong',
      );
      return;
    }

    try {
      isExporting.value = true;
      Get.dialog(
        Dialog(
          backgroundColor: AppColors.surface,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: const Padding(
            padding: EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(width: 18),
                Text(
                  'Menyiapkan berkas Excel...',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
        ),
        barrierDismissible: false,
      );

      await ExcelExportService.exportFinancialReport(
        periodLabel: periodLabel,
        selectedPeriod: selectedPeriod.value,
        incomeTransactions: incomeTransactions,
        expenses: expenses,
        totalIncome: totalIncome.value,
        cashIncome: cashIncome.value,
        nonCashIncome: nonCashIncome.value,
        totalExpense: totalExpense.value,
        netProfit: netProfit,
        isProfitable: isProfitable,
      );

      if (Get.isDialogOpen == true) {
        Get.back();
      }
    } catch (e) {
      if (Get.isDialogOpen == true) {
        Get.back();
      }
      SnackbarHelper.error(
        ErrorHelper.getHumanReadableMessage(
          e,
          defaultMessage: 'Terjadi kendala saat mengekspor data ke Excel.',
        ),
        title: 'Gagal Ekspor Excel',
      );
    } finally {
      isExporting.value = false;
    }
  }
}
