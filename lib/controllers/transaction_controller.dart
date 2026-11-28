import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/utils/error_helper.dart';
import '../core/utils/snackbar_helper.dart';
import '../core/utils/whatsapp_helper.dart';
import '../models/transaction_model.dart';
import '../services/offline_sync_service.dart';

class TransactionController extends GetxController {
  final SupabaseClient? _customClient;
  SupabaseClient get _supabase => _customClient ?? Supabase.instance.client;

  TransactionController({SupabaseClient? supabaseClient})
      : _customClient = supabaseClient;

  // Pagination & Smart Limiting
  static const int pageSize = 50;
  int _currentPage = 0;
  final RxBool hasMore = true.obs;
  final RxBool isLoadingMore = false.obs;

  // Search
  final TextEditingController searchController = TextEditingController();
  final RxString searchQuery = ''.obs;
  final RxBool isSearchingServer = false.obs;
  Timer? _debounceTimer;

  final RxList<TransactionModel> transactions = <TransactionModel>[].obs;
  final RxList<TransactionModel> filteredTransactions =
      <TransactionModel>[].obs;

  final RxString selectedFilter =
      'SEMUA'.obs; // Default to 'SEMUA' (Tampilkan seluruh riwayat transaksi)
  final RxBool isLoading = false.obs;

  // Today's Stats (FR-05)
  final RxInt todayOrdersCount = 0.obs;
  final RxInt todayMustFinishCount = 0.obs;
  final RxInt todayOverdueCount = 0.obs;
  final RxDouble todayRevenue = 0.0.obs;
  static const String _keyOmsetHidden = 'key_omset_hidden';
  final RxBool isOmsetHidden = false.obs;
  final RxBool isStatsLoading = false.obs;

  Future<void> loadOmsetHiddenPreference() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      isOmsetHidden.value = prefs.getBool(_keyOmsetHidden) ?? false;
    } catch (_) {}
  }

  void toggleOmsetHidden() async {
    isOmsetHidden.value = !isOmsetHidden.value;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_keyOmsetHidden, isOmsetHidden.value);
    } catch (_) {}
  }

  @override
  void onInit() {
    super.onInit();
    loadOmsetHiddenPreference();
    try {
      fetchTransactions();
      fetchTodayStats();
    } catch (_) {}
  }

  @override
  void onClose() {
    searchController.dispose();
    _debounceTimer?.cancel();
    super.onClose();
  }

  /// Add a newly created offline transaction directly to the in-memory list view
  void addOfflineTransaction(TransactionModel tx) {
    if (!transactions.any((t) => t.id == tx.id || t.invoiceNumber == tx.invoiceNumber)) {
      transactions.insert(0, tx);
      applyFilter(selectedFilter.value);

      // Increment stats immediately
      todayOrdersCount.value++;
      todayRevenue.value += tx.totalAmount.toDouble();
      _calculateDueAndOverdueStats();
    }
  }

  /// Fetch transactions with pagination limit (50 items per page) and offline cache support
  Future<void> fetchTransactions({bool reset = true}) async {
    if (reset) {
      isLoading.value = true;
      _currentPage = 0;
      hasMore.value = true;
    }

    // 1. Preload local offline & cached transactions immediately
    if (reset) {
      try {
        final pending = await OfflineSyncService.getPendingTransactionsAsModels();
        final cached = await OfflineSyncService.getCachedTransactions();
        final statusMap = _buildStatusMap(
            await OfflineSyncService.getPendingStatusUpdates());
        final initialList = mergeWithPendingTransactions(
          pending,
          cached,
          statusMap: statusMap,
        );
        if (initialList.isNotEmpty && transactions.isEmpty) {
          transactions.value = initialList;
          applyFilter(selectedFilter.value);
        }
      } catch (_) {}
    }

    // Fast-path: jika sedang offline, langsung gunakan data lokal tanpa menunggu socket timeout
    final hasNet = await OfflineSyncService.hasInternetConnection();
    if (!hasNet) {
      await _loadOfflineFallback();
      isLoading.value = false;
      isLoadingMore.value = false;
      return;
    }

    try {
      final start = _currentPage * pageSize;
      final end = start + pageSize - 1;

      final List<dynamic> response = await _supabase
          .from('transactions')
          .select('''
            *,
            customers (*),
            transaction_items (
              *,
              services (*)
            )
          ''')
          .order('created_at', ascending: false)
          .range(start, end)
          .timeout(const Duration(seconds: 4));

      final fetched = response
          .map((json) => TransactionModel.fromJson(json))
          .toList();

      if (fetched.length < pageSize) {
        hasMore.value = false;
      }

      // Cache online records for offline viewing
      if (reset && fetched.isNotEmpty) {
        unawaited(OfflineSyncService.cacheTransactions(fetched));
      }

      // Merge with pending offline transactions (which must stay at top)
      final pending = await OfflineSyncService.getPendingTransactionsAsModels();
      final statusMap = _buildStatusMap(
          await OfflineSyncService.getPendingStatusUpdates());
      final merged = mergeWithPendingTransactions(
        pending,
        fetched,
        statusMap: statusMap,
      );

      if (reset) {
        transactions.value = merged;
      } else {
        final existingIds = transactions.map((t) => t.id).toSet();
        final newItems = fetched.where((t) => !existingIds.contains(t.id));
        transactions.addAll(newItems);
      }
      applyFilter(selectedFilter.value);
    } on SocketException {
      await _loadOfflineFallback();
    } on TimeoutException {
      await _loadOfflineFallback();
    } catch (e) {
      if (ErrorHelper.isNetworkError(e)) {
        await _loadOfflineFallback();
      } else {
        SnackbarHelper.error(
          ErrorHelper.getHumanReadableMessage(e),
          title: 'Gagal Memuat Transaksi',
        );
      }
    } finally {
      isLoading.value = false;
      isLoadingMore.value = false;
    }
  }

  static TransactionModel _applyPendingStatusUpdate(
    TransactionModel tx,
    Map<String, dynamic> up,
  ) {
    DateTime? paidAtDate;
    if (up['paid_at'] != null) {
      paidAtDate = DateTime.tryParse(up['paid_at'].toString())?.toLocal();
    }
    return tx.copyWith(
      orderStatus: up['order_status'] ?? tx.orderStatus,
      paymentStatus: up['payment_status'] ?? tx.paymentStatus,
      paymentMethod: up.containsKey('payment_method')
          ? up['payment_method'] as String?
          : tx.paymentMethod,
      paidAt: up.containsKey('paid_at') ? paidAtDate : tx.paidAt,
    );
  }
  static Map<String, dynamic> _buildStatusMap(
      List<Map<String, dynamic>> pendingStatus) {
    return {
      for (final item in pendingStatus)
        if (item['id'] != null) item['id'].toString(): item['updates'],
    };
  }

  /// Gabungkan antrean pending offline (di atas) dengan data server/cache,
  /// lalu deduplikasi berdasarkan `id` dan `invoiceNumber` serta overlay pembaruan status tertunda.
  static List<TransactionModel> mergeWithPendingTransactions(
    List<TransactionModel> pending,
    List<TransactionModel> secondary, {
    Map<String, dynamic> statusMap = const {},
  }) {
    final List<TransactionModel> merged = [];
    final seenIds = <String>{};
    final seenInvoices = <String>{};

    for (var p in pending) {
      if (seenIds.contains(p.id) || seenInvoices.contains(p.invoiceNumber)) {
        continue;
      }
      final up = statusMap[p.id];
      if (up != null) {
        p = _applyPendingStatusUpdate(
            p, Map<String, dynamic>.from(up as Map));
      }
      merged.add(p);
      seenIds.add(p.id);
      seenInvoices.add(p.invoiceNumber);
    }

    for (var item in secondary) {
      if (seenIds.contains(item.id) ||
          seenInvoices.contains(item.invoiceNumber)) {
        continue;
      }
      final up = statusMap[item.id];
      if (up != null) {
        item = _applyPendingStatusUpdate(
            item, Map<String, dynamic>.from(up as Map));
      }
      merged.add(item);
      seenIds.add(item.id);
      seenInvoices.add(item.invoiceNumber);
    }

    return merged;
  }

  Future<void> _loadOfflineFallback() async {
    final pending = await OfflineSyncService.getPendingTransactionsAsModels();
    final cached = await OfflineSyncService.getCachedTransactions();
    final statusMap =
        _buildStatusMap(await OfflineSyncService.getPendingStatusUpdates());

    final offlineList = mergeWithPendingTransactions(
      pending,
      cached,
      statusMap: statusMap,
    );
    if (offlineList.isNotEmpty) {
      transactions.value = offlineList;
      _calculateDueAndOverdueStats();
      applyFilter(selectedFilter.value);
    } else {
      SnackbarHelper.warning(
        'Tidak dapat memuat transaksi karena Anda offline.',
        title: 'Koneksi Terputus',
      );
    }
  }

  /// Infinite scroll pagination loader
  Future<void> loadMoreTransactions() async {
    if (isLoading.value ||
        isLoadingMore.value ||
        !hasMore.value ||
        searchQuery.value.isNotEmpty) {
      return;
    }
    isLoadingMore.value = true;
    _currentPage++;
    await fetchTransactions(reset: false);
  }

  /// Real-time search by invoice number, customer name, or phone number
  void searchTransactions(String query) {
    searchQuery.value = query;
    applyFilter(selectedFilter.value);

    _debounceTimer?.cancel();
    final trimmed = query.trim();
    if (trimmed.length >= 3) {
      _debounceTimer = Timer(const Duration(milliseconds: 500), () {
        _searchFromServer(trimmed);
      });
    }
  }

  /// Server-side search fallback to find older archived transactions
  Future<void> _searchFromServer(String query) async {
    try {
      isSearchingServer.value = true;

      // 1. Cari transaksi berdasarkan nomor invoice
      final List<dynamic> txResponse = await _supabase
          .from('transactions')
          .select('''
            *,
            customers (*),
            transaction_items (
              *,
              services (*)
            )
          ''')
          .ilike('invoice_number', '%$query%')
          .limit(25);

      // 2. Cari pelanggan berdasarkan nama atau no WA (dukung pencarian 08, 62, dan parsial)
      final cleanQuery = query.replaceAll(RegExp(r'[,()]'), ' ').trim();
      final cleanDigits = query.replaceAll(RegExp(r'\D'), '');
      String phoneClause = 'phone.ilike.%$cleanQuery%';
      if (cleanDigits.startsWith('08')) {
        final alt62 = '62${cleanDigits.substring(1)}';
        phoneClause =
            'phone.ilike.%$cleanQuery%,phone.ilike.%$alt62%,phone.ilike.%$cleanDigits%';
      } else if (cleanDigits.startsWith('628')) {
        final alt08 = '0${cleanDigits.substring(2)}';
        phoneClause =
            'phone.ilike.%$cleanQuery%,phone.ilike.%$alt08%,phone.ilike.%$cleanDigits%';
      } else if (cleanDigits.isNotEmpty) {
        phoneClause = 'phone.ilike.%$cleanQuery%,phone.ilike.%$cleanDigits%';
      }

      final List<dynamic> custList = await _supabase
          .from('customers')
          .select('id')
          .or('name.ilike.%$cleanQuery%,$phoneClause')
          .limit(10);

      List<dynamic> custTxResponse = [];
      if (custList.isNotEmpty) {
        final custIds = custList.map((c) => c['id']).toList();
        custTxResponse = await _supabase
            .from('transactions')
            .select('''
              *,
              customers (*),
              transaction_items (
                *,
                services (*)
              )
            ''')
            .inFilter('customer_id', custIds)
            .limit(25);
      }

      final combined = [...txResponse, ...custTxResponse];
      final newFound =
          combined.map((json) => TransactionModel.fromJson(json)).toList();

      final existingIds = transactions.map((t) => t.id).toSet();
      bool added = false;
      for (final item in newFound) {
        if (!existingIds.contains(item.id)) {
          transactions.add(item);
          existingIds.add(item.id);
          added = true;
        }
      }

      if (added) {
        applyFilter(selectedFilter.value);
      }
    } catch (_) {
      // Fallback diam-diam ke pencarian in-memory
    } finally {
      isSearchingServer.value = false;
    }
  }

  /// FR-05: Query to calculate today's incoming orders and omset from Supabase
  Future<void> fetchTodayStats() async {
    isStatsLoading.value = true;

    // Fast-path: jika offline, langsung hitung statistik dari transaksi lokal
    if (!await OfflineSyncService.hasInternetConnection()) {
      _calculateTodayStatsFromLocal();
      isStatsLoading.value = false;
      return;
    }

    try {
      final now = DateTime.now();
      final startOfDay = DateTime(
        now.year,
        now.month,
        now.day,
      ).toUtc().toIso8601String();
      final endOfDay = DateTime(
        now.year,
        now.month,
        now.day,
        23,
        59,
        59,
        999,
      ).toUtc().toIso8601String();

      final List<dynamic> todayList = await _supabase
          .from('transactions')
          .select('id, total_amount, payment_status, order_status, created_at')
          .gte('created_at', startOfDay)
          .lte('created_at', endOfDay)
          .neq('order_status', 'BATAL')
          .timeout(const Duration(seconds: 4));

      todayOrdersCount.value = todayList.length;

      double sumRevenue = 0.0;

      for (final item in todayList) {
        final amount = (item['total_amount'] as num?)?.toDouble() ?? 0.0;
        sumRevenue += amount;
      }

      todayRevenue.value = sumRevenue;

      // 2. Query seluruh cucian aktif (ANTREAN & DIPROSES) langsung dari server
      // agar angka "Harus Selesai" dan "Lewat Waktu" akurat 100% tanpa bergantung pada antrean memori lokal
      try {
        final List<dynamic> activeList = await _supabase
            .from('transactions')
            .select('id, est_completed_at, order_status')
            .inFilter('order_status', ['ANTREAN', 'DIPROSES'])
            .timeout(const Duration(seconds: 4));

        int serverMustFinish = 0;
        int serverOverdue = 0;

        for (final item in activeList) {
          if (item['est_completed_at'] != null) {
            final est =
                DateTime.tryParse(item['est_completed_at'].toString())?.toLocal();
            if (est != null) {
              if (now.isAfter(est)) {
                serverOverdue++;
              }
              if (est.year == now.year &&
                  est.month == now.month &&
                  est.day == now.day) {
                serverMustFinish++;
              }
            }
          }
        }

        // Hitung juga pesanan offline lokal jika ada yang belum tersinkron
        final pending =
            await OfflineSyncService.getPendingTransactionsAsModels();
        for (final p in pending) {
          if (p.isOverdue) {
            serverOverdue++;
          }
          if (p.estCompletedAt != null) {
            final est = p.estCompletedAt!.toLocal();
            if (est.year == now.year &&
                est.month == now.month &&
                est.day == now.day) {
              serverMustFinish++;
            }
          }
        }

        todayMustFinishCount.value = serverMustFinish;
        todayOverdueCount.value = serverOverdue;
      } catch (_) {
        _calculateDueAndOverdueStats();
      }
    } catch (_) {
      _calculateTodayStatsFromLocal();
    } finally {
      isStatsLoading.value = false;
    }
  }

  void _calculateTodayStatsFromLocal() {
    final now = DateTime.now();
    final todayTx = transactions.where((t) {
      if (t.createdAt == null || t.isCancelled) return false;
      final d = t.createdAt!.toLocal();
      return d.year == now.year && d.month == now.month && d.day == now.day;
    }).toList();

    todayOrdersCount.value = todayTx.length;
    // Omset kotor hari ini (lunas maupun belum, mengecualikan pesanan batal)
    todayRevenue.value = todayTx
        .fold<double>(0.0, (sum, t) => sum + t.totalAmount.toDouble());

    _calculateDueAndOverdueStats();
  }

  void _calculateDueAndOverdueStats() {
    int mustFinish = 0;
    int overdue = 0;

    for (final t in transactions) {
      if (t.isOverdue) overdue++;
      if (t.isMustFinishToday) mustFinish++;
    }

    todayMustFinishCount.value = mustFinish;
    todayOverdueCount.value = overdue;
  }

  /// Filter across status: ALL/SEMUA, HARI_INI, HARUS_SELESAI, LEWAT_WAKTU, ANTREAN, DIPROSES, SIAP_AMBIL, SELESAI, BATAL
  /// digabungkan secara sinergis dengan kata kunci pencarian (Invoice, Nama, No WA)
  void applyFilter(String filter) {
    selectedFilter.value = filter;
    final upper = filter.toUpperCase();
    final now = DateTime.now();

    Iterable<TransactionModel> result = transactions;

    if (upper != 'ALL' && upper != 'SEMUA') {
      if (upper == 'HARI_INI' || upper == 'HARI INI' || upper == 'MASUK HARI INI') {
        result = result.where((t) {
          if (t.createdAt == null || t.isCancelled) return false;
          final d = t.createdAt!.toLocal();
          return d.year == now.year && d.month == now.month && d.day == now.day;
        });
      } else if (upper == 'HARUS_SELESAI' || upper == 'HARUS SELESAI') {
        result = result.where((t) => t.isMustFinishToday);
      } else if (upper == 'LEWAT_WAKTU' ||
          upper == 'LEWAT WAKTU' ||
          upper == 'TERLAMBAT' ||
          upper == 'OVERDUE') {
        result = result.where((t) => t.isOverdue);
      } else {
        const statusMap = {
          'ANTREAN': 'ANTREAN',
          'ANTRIAN': 'ANTREAN',
          'DIPROSES': 'DIPROSES',
          'PROSES': 'DIPROSES',
          'SIAP_AMBIL': 'SIAP AMBIL',
          'SIAP AMBIL': 'SIAP AMBIL',
          'SELESAI': 'SELESAI',
          'DIAMBIL': 'SELESAI',
          'BATAL': 'BATAL',
        };
        final target = statusMap[upper];
        if (target != null) {
          result = result.where((t) => t.orderStatusDisplayName == target);
        }
      }
    }

    final q = searchQuery.value.trim().toLowerCase();
    if (q.isNotEmpty) {
      result = result.where((t) {
        final inv = t.invoiceNumber.toLowerCase();
        final custName = (t.customer?.name ?? '').toLowerCase();
        final phoneMatch = WhatsAppHelper.isPhoneMatch(t.customer?.phone, q);
        return inv.contains(q) || custName.contains(q) || phoneMatch;
      });
    }

    final list = result.toList();
    // Smart Sorting di belakang layar (tanpa membebani UI):
    // - Antrean, Diproses, Harus Selesai, Lewat Waktu: Prioritas janji selesai terdekat di paling atas
    // - Semua, Siap Ambil, Selesai, Batal: Transaksi terbaru masuk di paling atas
    if (upper == 'ANTREAN' ||
        upper == 'ANTRIAN' ||
        upper == 'DIPROSES' ||
        upper == 'PROSES' ||
        upper == 'HARUS_SELESAI' ||
        upper == 'HARUS SELESAI' ||
        upper == 'LEWAT_WAKTU' ||
        upper == 'LEWAT WAKTU' ||
        upper == 'TERLAMBAT' ||
        upper == 'OVERDUE') {
      list.sort((a, b) {
        if (a.estCompletedAt == null && b.estCompletedAt == null) return 0;
        if (a.estCompletedAt == null) return 1;
        if (b.estCompletedAt == null) return -1;
        return a.estCompletedAt!.compareTo(b.estCompletedAt!);
      });
    } else {
      list.sort((a, b) {
        if (a.createdAt == null && b.createdAt == null) return 0;
        if (a.createdAt == null) return 1;
        if (b.createdAt == null) return -1;
        return b.createdAt!.compareTo(a.createdAt!);
      });
    }

    filteredTransactions.value = list;
  }

  Future<bool> _executeUpdate({
    required String txId,
    required Map<String, dynamic> updates,
    required VoidCallback onApplyLocal,
    required String successTitle,
    required String successMessage,
    required String failureMessage,
    required bool silent,
  }) async {
    final isLocalOffline = txId.startsWith('off_');
    final hasNet =
        !isLocalOffline && await OfflineSyncService.hasInternetConnection();

    if (isLocalOffline || !hasNet) {
      await OfflineSyncService.savePendingStatusUpdate(
        txId: txId,
        updates: updates,
      );
      onApplyLocal();
      _showOfflineSnackbar(successMessage, silent: silent);
      return true;
    }

    try {
      await _supabase
          .from('transactions')
          .update(updates)
          .eq('id', txId)
          .timeout(const Duration(seconds: 4));

      onApplyLocal();
      unawaited(
        OfflineSyncService.cacheTransactions(
          transactions.where((t) => !t.id.startsWith('off_')).toList(),
        ),
      );
      _showOnlineSnackbar(successTitle, successMessage, silent: silent);
      return true;
    } catch (e) {
      if (ErrorHelper.isNetworkError(e)) {
        await OfflineSyncService.savePendingStatusUpdate(
          txId: txId,
          updates: updates,
        );
        onApplyLocal();
        _showOfflineSnackbar(successMessage, silent: silent);
        return true;
      }

      SnackbarHelper.error(
        failureMessage,
        title: 'Gagal Memperbarui',
      );
      return false;
    }
  }

  /// Update order progress status (FR-12) with semi-offline queuing support
  Future<bool> updateOrderStatus(
    String txId,
    String newStatus, {
    bool silent = false,
  }) async {
    final displayStatus = newStatus.replaceAll('_', ' ');
    return _executeUpdate(
      txId: txId,
      updates: {'order_status': newStatus},
      onApplyLocal: () {
        final index = transactions.indexWhere((t) => t.id == txId);
        if (index != -1) {
          transactions[index] =
              transactions[index].copyWith(orderStatus: newStatus);
          transactions.refresh();
          applyFilter(selectedFilter.value);
          fetchTodayStats();
        }
      },
      successTitle: 'Status Diperbarui',
      successMessage: 'Status: $displayStatus',
      failureMessage: 'Tidak dapat memperbarui status pesanan.',
      silent: silent,
    );
  }

  /// Update payment status (Lunas / Belum) with dynamic payment method & semi-offline queuing
  Future<bool> updatePaymentStatus(
    String txId,
    String newStatus, {
    String? paymentMethod,
    bool silent = false,
  }) async {
    final now = DateTime.now();
    final isPaid = newStatus == 'LUNAS';
    final updates = <String, dynamic>{
      'payment_status': newStatus,
      'payment_method':
          (isPaid && paymentMethod != null && paymentMethod.isNotEmpty)
              ? paymentMethod
              : null,
      'paid_at': isPaid ? now.toUtc().toIso8601String() : null,
    };

    final methodLabel = (paymentMethod != null && paymentMethod.isNotEmpty)
        ? ' via $paymentMethod'
        : '';
    final statusLabel = isPaid ? 'LUNAS$methodLabel' : 'BELUM BAYAR';

    return _executeUpdate(
      txId: txId,
      updates: updates,
      onApplyLocal: () {
        final index = transactions.indexWhere((t) => t.id == txId);
        if (index != -1) {
          final old = transactions[index];
          transactions[index] = old.copyWith(
            paymentStatus: newStatus,
            paymentMethod: updates.containsKey('payment_method')
                ? updates['payment_method'] as String?
                : old.paymentMethod,
            paidAt: isPaid ? now : null,
          );
          transactions.refresh();
          applyFilter(selectedFilter.value);
          fetchTodayStats();
        }
      },
      successTitle: 'Pembayaran Diperbarui',
      successMessage: 'Pembayaran: $statusLabel',
      failureMessage: 'Tidak dapat memperbarui status pembayaran.',
      silent: silent,
    );
  }

  /// Lunaskan dan selesaikan pesanan sekaligus secara atomik
  Future<bool> completeAndPayOrder(
    String txId, {
    required String paymentMethod,
    bool silent = false,
  }) async {
    final now = DateTime.now();
    final updates = <String, dynamic>{
      'order_status': 'SELESAI',
      'payment_status': 'LUNAS',
      'payment_method': paymentMethod,
      'paid_at': now.toUtc().toIso8601String(),
    };

    return _executeUpdate(
      txId: txId,
      updates: updates,
      onApplyLocal: () {
        final index = transactions.indexWhere((t) => t.id == txId);
        if (index != -1) {
          transactions[index] = transactions[index].copyWith(
            orderStatus: 'SELESAI',
            paymentStatus: 'LUNAS',
            paymentMethod: paymentMethod,
            paidAt: now,
          );
          transactions.refresh();
          applyFilter(selectedFilter.value);
          fetchTodayStats();
        }
      },
      successTitle: 'Pesanan Selesai',
      successMessage: 'Pesanan telah dilunasi & selesai',
      failureMessage: 'Tidak dapat menyelesaikan pesanan.',
      silent: silent,
    );
  }

  /// Batalkan pesanan secara atomik (dan set status pembayaran ke BELUM jika sebelumnya lunas)
  Future<bool> cancelOrder(
    String txId, {
    bool isPaid = false,
    bool silent = false,
  }) async {
    final updates = <String, dynamic>{
      'order_status': 'BATAL',
      if (isPaid) ...{
        'payment_status': 'BELUM',
        'payment_method': null,
        'paid_at': null,
      },
    };

    return _executeUpdate(
      txId: txId,
      updates: updates,
      onApplyLocal: () {
        final index = transactions.indexWhere((t) => t.id == txId);
        if (index != -1) {
          final old = transactions[index];
          transactions[index] = old.copyWith(
            orderStatus: 'BATAL',
            paymentStatus: isPaid ? 'BELUM' : old.paymentStatus,
            paymentMethod: isPaid ? null : old.paymentMethod,
            paidAt: isPaid ? null : old.paidAt,
          );
          transactions.refresh();
          applyFilter(selectedFilter.value);
          fetchTodayStats();
        }
      },
      successTitle: 'Pesanan Dibatalkan',
      successMessage: isPaid
          ? 'Pesanan dibatalkan & dana ditandai dikembalikan'
          : 'Pesanan telah dibatalkan',
      failureMessage: 'Gagal membatalkan pesanan.',
      silent: silent,
    );
  }

  void _showOfflineSnackbar(String message, {bool silent = false}) {
    if (silent) return;
    SnackbarHelper.warning(message, title: 'Tersimpan Offline');
  }

  void _showOnlineSnackbar(String title, String message, {bool silent = false}) {
    if (silent) return;
    SnackbarHelper.success(message, title: title);
  }
}
