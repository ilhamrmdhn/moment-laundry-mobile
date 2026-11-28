import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/utils/snackbar_helper.dart';
import '../core/utils/whatsapp_helper.dart';
import '../controllers/auth_controller.dart';
import '../controllers/customer_controller.dart';
import '../controllers/transaction_controller.dart';
import '../models/customer_model.dart';
import '../models/payment_method_model.dart';
import '../models/service_model.dart';
import '../models/transaction_model.dart';

class SyncResult {
  final int syncedCount;
  final int failedCount;
  final String message;

  const SyncResult({
    required this.syncedCount,
    required this.failedCount,
    required this.message,
  });

  bool get isSuccess => failedCount == 0 && syncedCount > 0;
}

class OfflineSyncService {
  static const String keyPendingTx = 'offline_pending_transactions';
  static const String keyPendingStatusUpdates = 'offline_pending_status_updates';
  static const String keyCachedServices = 'cached_services';
  static const String keyCachedPaymentMethods = 'cached_payment_methods';
  static const String keyCachedCustomers = 'cached_customers';
  static const String keyCachedTransactions = 'cached_transactions';

  // Observable metrics for UI
  static final RxInt pendingCount = 0.obs;
  static final RxBool isSyncing = false.obs;

  static Timer? _autoSyncTimer;
  static bool _observerInitialized = false;

  /// Initialize service, check pending count, and start auto-sync daemon
  static Future<void> init() async {
    await updatePendingCount();
    startAutoSyncTimer();
    _initLifecycleObserver();
  }

  static bool _needsAuthProfileSync() =>
      Get.isRegistered<AuthController>() &&
      Get.find<AuthController>().needsProfileSync;

  /// Start periodic auto-sync background worker (checks every 20 seconds)
  static void startAutoSyncTimer() {
    _autoSyncTimer?.cancel();
    _autoSyncTimer = Timer.periodic(const Duration(seconds: 20), (timer) {
      if ((pendingCount.value > 0 && !isSyncing.value) ||
          _needsAuthProfileSync()) {
        attemptAutoSync();
      }
    });
  }

  static void stopAutoSyncTimer() {
    _autoSyncTimer?.cancel();
    _autoSyncTimer = null;
  }

  /// Register app lifecycle observer to sync immediately when app resumes from background
  static void _initLifecycleObserver() {
    if (_observerInitialized) return;
    _observerInitialized = true;
    WidgetsBinding.instance.addObserver(_SyncLifecycleObserver());
  }

  static DateTime? _lastNetCheckTime;
  static bool? _cachedNetStatus;

  /// Lightweight check if real internet access is reachable (cached for 2.5s to avoid duplicate lookups)
  static Future<bool> hasInternetConnection({bool force = false}) async {
    final now = DateTime.now();
    if (!force &&
        _cachedNetStatus != null &&
        _lastNetCheckTime != null &&
        now.difference(_lastNetCheckTime!) < const Duration(milliseconds: 2500)) {
      return _cachedNetStatus!;
    }

    try {
      final lookup = await InternetAddress.lookup('google.com')
          .timeout(const Duration(milliseconds: 1500));
      final isConnected = lookup.isNotEmpty && lookup[0].rawAddress.isNotEmpty;
      _cachedNetStatus = isConnected;
      _lastNetCheckTime = now;
      return isConnected;
    } catch (_) {
      _cachedNetStatus = false;
      _lastNetCheckTime = now;
      return false;
    }
  }

  /// Check connectivity and attempt auto sync in background
  static Future<void> attemptAutoSync() async {
    final needsProfile = _needsAuthProfileSync();
    if ((pendingCount.value == 0 || isSyncing.value) && !needsProfile) return;

    final hasNet = await hasInternetConnection();
    if (!hasNet) return;

    if (needsProfile) {
      await Get.find<AuthController>().refreshSessionProfile();
    }
    if (pendingCount.value > 0 && !isSyncing.value) {
      debugPrint('[OfflineSyncService] Internet pulih! Menjalankan sinkronisasi otomatis...');
      await syncAllPending();
    }
  }

  /// Recount pending offline transactions and pending status updates
  static Future<int> updatePendingCount() async {
    try {
      final list = await getPendingTransactions();
      final statusList = await getPendingStatusUpdates();
      final total = list.length + statusList.length;
      pendingCount.value = total;
      return total;
    } catch (_) {
      return 0;
    }
  }

  // ==========================================
  // 1. GENERIC LOCAL CACHE HELPERS
  // ==========================================

  static Future<void> _cacheList<T>(
    String key,
    List<T> items,
    Map<String, dynamic> Function(T) toJson,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonList = items.map((item) => toJson(item)).toList();
      await prefs.setString(key, jsonEncode(jsonList));
    } catch (e) {
      debugPrint('Error caching $key: $e');
    }
  }

  static Future<List<T>> _getCachedList<T>(
    String key,
    T Function(Map<String, dynamic>) fromJson,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final str = prefs.getString(key);
      if (str != null && str.isNotEmpty) {
        final List<dynamic> decoded = jsonDecode(str);
        return decoded
            .map((json) => fromJson(Map<String, dynamic>.from(json as Map)))
            .toList();
      }
    } catch (e) {
      debugPrint('Error reading cached $key: $e');
    }
    return [];
  }

  static Future<List<Map<String, dynamic>>> _getPendingList(String key) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final str = prefs.getString(key);
      if (str != null && str.isNotEmpty) {
        final List<dynamic> decoded = jsonDecode(str);
        return decoded.map((e) => Map<String, dynamic>.from(e as Map)).toList();
      }
    } catch (e) {
      debugPrint('Error reading $key: $e');
    }
    return [];
  }

  // ==========================================
  // 2. MASTER DATA LOCAL CACHING
  // ==========================================

  /// Cache services locally for offline POS use
  static Future<void> cacheServices(List<ServiceModel> services) =>
      _cacheList(keyCachedServices, services, (s) => s.toJson());

  /// Retrieve cached services
  static Future<List<ServiceModel>> getCachedServices() =>
      _getCachedList(keyCachedServices, ServiceModel.fromJson);

  /// Cache payment methods locally
  static Future<void> cachePaymentMethods(List<PaymentMethodModel> methods) =>
      _cacheList(keyCachedPaymentMethods, methods, (m) => m.toJson());

  /// Retrieve cached payment methods
  static Future<List<PaymentMethodModel>> getCachedPaymentMethods() =>
      _getCachedList(keyCachedPaymentMethods, PaymentMethodModel.fromJson);

  /// Cache customers locally
  static Future<void> cacheCustomers(List<CustomerModel> customers) =>
      _cacheList(keyCachedCustomers, customers, (c) => c.toJson());

  /// Retrieve cached customers
  static Future<List<CustomerModel>> getCachedCustomers() =>
      _getCachedList(keyCachedCustomers, CustomerModel.fromJson);

  // ==========================================
  // 2. OFFLINE TRANSACTION QUEUING
  // ==========================================

  /// Save an offline transaction into local queue
  static Future<TransactionModel> saveOfflineTransaction({
    required String invoiceNumber,
    required String userId,
    required CustomerModel customer,
    required num totalAmount,
    required String paymentStatus,
    String? paymentMethod,
    DateTime? paidAt,
    required String orderStatus,
    DateTime? estCompletedAt,
    String? notes,
    required List<Map<String, dynamic>> itemsPayload,
    required List<TransactionItemModel> itemsModels,
  }) async {
    final now = DateTime.now();
    final localId = 'off_${now.millisecondsSinceEpoch}';

    final payload = {
      'local_id': localId,
      'invoice_number': invoiceNumber,
      'user_id': userId,
      'customer_id': customer.id,
      'customer': customer.toJson(),
      'total_amount': totalAmount,
      'payment_status': paymentStatus,
      'payment_method': paymentMethod,
      'paid_at': paidAt?.toUtc().toIso8601String(),
      'order_status': orderStatus,
      'est_completed_at': estCompletedAt?.toUtc().toIso8601String(),
      'notes': notes,
      'created_at': now.toUtc().toIso8601String(),
      'items_payload': itemsPayload,
      'items_models': itemsModels.map((item) => {
        'id': item.id,
        'transaction_id': item.transactionId,
        'service_id': item.serviceId,
        'quantity': item.quantity,
        'subtotal': item.subtotal,
        'services': item.service?.toJson(),
      }).toList(),
    };

    final prefs = await SharedPreferences.getInstance();
    final existingList = await getPendingTransactions();
    existingList.add(payload);

    await prefs.setString(keyPendingTx, jsonEncode(existingList));
    await updatePendingCount();

    // Jadwalkan auto-sync di latar belakang setelah beberapa detik jika internet pulih
    Future.delayed(const Duration(seconds: 5), () {
      if (pendingCount.value > 0) {
        attemptAutoSync();
      }
    });

    return TransactionModel(
      id: localId,
      invoiceNumber: invoiceNumber,
      userId: userId,
      customerId: customer.id,
      totalAmount: totalAmount,
      paymentStatus: paymentStatus,
      orderStatus: orderStatus,
      createdAt: now,
      estCompletedAt: estCompletedAt,
      notes: notes,
      paymentMethod: paymentMethod,
      paidAt: paidAt,
      customer: customer,
      items: itemsModels,
    );
  }

  /// Retrieve all pending offline transactions
  static Future<List<Map<String, dynamic>>> getPendingTransactions() =>
      _getPendingList(keyPendingTx);

  /// Retrieve all pending offline transactions converted to TransactionModel
  static Future<List<TransactionModel>> getPendingTransactionsAsModels() async {
    final list = await getPendingTransactions();
    return list.map((txData) {
      final customerMap = txData['customer'] != null
          ? Map<String, dynamic>.from(txData['customer'])
          : null;
      final customer =
          customerMap != null ? CustomerModel.fromJson(customerMap) : null;

      final itemsRaw = txData['items_models'] as List<dynamic>? ?? [];
      final items = itemsRaw.map((raw) {
        final m = Map<String, dynamic>.from(raw);
        return TransactionItemModel.fromJson(m);
      }).toList();

      return TransactionModel(
        id: txData['local_id'] ?? txData['id'] ?? '',
        invoiceNumber: txData['invoice_number'] ?? '',
        userId: txData['user_id'] ?? '',
        customerId: txData['customer_id'] ?? '',
        totalAmount: txData['total_amount'] ?? 0,
        paymentStatus: txData['payment_status'] ?? 'BELUM',
        orderStatus: txData['order_status'] ?? 'ANTREAN',
        createdAt: txData['created_at'] != null
            ? DateTime.tryParse(txData['created_at'])?.toLocal()
            : null,
        estCompletedAt: txData['est_completed_at'] != null
            ? DateTime.tryParse(txData['est_completed_at'])?.toLocal()
            : null,
        notes: txData['notes'],
        paymentMethod: txData['payment_method'],
        paidAt: txData['paid_at'] != null
            ? DateTime.tryParse(txData['paid_at'])?.toLocal()
            : null,
        customer: customer,
        items: items,
      );
    }).toList();
  }

  /// Cache latest online transactions locally for offline viewing
  static Future<void> cacheTransactions(List<TransactionModel> txs) =>
      _cacheList(keyCachedTransactions, txs, (t) => t.toJson());

  /// Retrieve cached transactions
  static Future<List<TransactionModel>> getCachedTransactions() =>
      _getCachedList(keyCachedTransactions, TransactionModel.fromJson);

  /// Retrieve all pending status updates
  static Future<List<Map<String, dynamic>>> getPendingStatusUpdates() =>
      _getPendingList(keyPendingStatusUpdates);

  /// Save or merge a pending status update locally (order status or payment status)
  static Future<void> savePendingStatusUpdate({
    required String txId,
    required Map<String, dynamic> updates,
  }) async {
    final prefs = await SharedPreferences.getInstance();

    if (txId.startsWith('off_')) {
      // 1. Transaksi offline lokal: langsung ubah di antrean pending transaksi
      final pendingTx = await getPendingTransactions();
      final index =
          pendingTx.indexWhere((t) => (t['local_id'] ?? t['id']) == txId);
      if (index != -1) {
        final current = Map<String, dynamic>.from(pendingTx[index]);
        current.addAll(updates);
        pendingTx[index] = current;
        await prefs.setString(keyPendingTx, jsonEncode(pendingTx));
      }
    } else {
      // 2. Transaksi cloud: simpan ke daftar pending status updates
      final statusList = await getPendingStatusUpdates();
      final index = statusList.indexWhere((item) => item['id'] == txId);
      final now = DateTime.now().toUtc().toIso8601String();

      if (index != -1) {
        final current = Map<String, dynamic>.from(statusList[index]);
        final existingUpdates =
            Map<String, dynamic>.from(current['updates'] ?? {});
        existingUpdates.addAll(updates);
        current['updates'] = existingUpdates;
        current['updated_at'] = now;
        statusList[index] = current;
      } else {
        statusList.add({
          'id': txId,
          'updates': updates,
          'updated_at': now,
        });
      }
      await prefs.setString(keyPendingStatusUpdates, jsonEncode(statusList));
    }

    // Perbarui data di cache transaksi lokal agar selalu up-to-date
    await _updateCachedTransactionStatus(txId, updates);
    await updatePendingCount();

    // Picu auto-sync di latar belakang bila ada koneksi
    Future.delayed(const Duration(seconds: 3), () {
      if (pendingCount.value > 0) {
        attemptAutoSync();
      }
    });
  }

  static Future<void> _updateCachedTransactionStatus(
    String txId,
    Map<String, dynamic> updates,
  ) async {
    try {
      final cached = await getCachedTransactions();
      final index = cached.indexWhere((t) => t.id == txId);
      if (index != -1) {
        final old = cached[index];
        DateTime? paidAtDate;
        if (updates['paid_at'] != null) {
          paidAtDate =
              DateTime.tryParse(updates['paid_at'].toString())?.toLocal();
        }

        cached[index] = old.copyWith(
          orderStatus: updates['order_status'] ?? old.orderStatus,
          paymentStatus: updates['payment_status'] ?? old.paymentStatus,
          paymentMethod: updates.containsKey('payment_method')
              ? updates['payment_method'] as String?
              : old.paymentMethod,
          paidAt: updates.containsKey('paid_at') ? paidAtDate : old.paidAt,
        );
        await cacheTransactions(cached);
      }
    } catch (e) {
      debugPrint('Error updating cached transaction status: $e');
    }
  }

  // ==========================================
  // 3. BACKGROUND SYNC TO SUPABASE
  // ==========================================

  /// Sync all pending offline transactions and status updates to Supabase
  static Future<SyncResult> syncAllPending({SupabaseClient? client}) async {
    if (isSyncing.value) {
      return const SyncResult(
        syncedCount: 0,
        failedCount: 0,
        message: 'Sinkronisasi sedang berjalan.',
      );
    }

    final pendingList = await getPendingTransactions();
    final statusUpdates = await getPendingStatusUpdates();

    if (pendingList.isEmpty && statusUpdates.isEmpty) {
      pendingCount.value = 0;
      return const SyncResult(
        syncedCount: 0,
        failedCount: 0,
        message: 'Tidak ada data offline yang perlu disinkronkan.',
      );
    }

    isSyncing.value = true;
    final supabase = client ?? Supabase.instance.client;
    final prefs = await SharedPreferences.getInstance();

    int synced = 0;
    int failed = 0;
    final List<Map<String, dynamic>> remainingList = [];

    for (final txData in pendingList) {
      try {
        final customerMap = Map<String, dynamic>.from(txData['customer'] ?? {});
        String customerId = txData['customer_id'] ?? '';

        final rawPhone = customerMap['phone']?.toString().trim() ?? '';
        final cleanPhone = rawPhone.replaceAll(RegExp(r'\D'), '');
        final phone62 = WhatsAppHelper.formatPhone(cleanPhone);
        final phone08 = WhatsAppHelper.to08(cleanPhone);
        final custName = customerMap['name'] ?? 'Pelanggan Laundry';

        // Filter nomor telepon yang bersih dan bebas karakter berbahaya untuk query Supabase
        final phoneFilters = <String>[];
        if (phone62.isNotEmpty) phoneFilters.add('phone.eq.$phone62');
        if (phone08.isNotEmpty && phone08 != phone62) phoneFilters.add('phone.eq.$phone08');
        if (cleanPhone.isNotEmpty && cleanPhone != phone62 && cleanPhone != phone08) {
          phoneFilters.add('phone.eq.$cleanPhone');
        }

        // 1. Verifikasi atau Resolusi ID Pelanggan di Supabase
        bool needsCustomerResolution =
            customerId.startsWith('off_') || customerId.isEmpty;

        if (!needsCustomerResolution) {
          // Cek apakah customerId benar-benar ada di database
          final check = await supabase
              .from('customers')
              .select('id')
              .eq('id', customerId)
              .maybeSingle();
          if (check == null) {
            needsCustomerResolution = true;
          }
        }

        if (needsCustomerResolution) {
          // Cari customer yang sudah ada berdasarkan nomor telepon terverifikasi
          dynamic existingCust;
          if (phoneFilters.isNotEmpty) {
            existingCust = await supabase
                .from('customers')
                .select('id')
                .or(phoneFilters.join(','))
                .limit(1)
                .maybeSingle();
          }

          if (existingCust != null) {
            // Gunakan ID pelanggan yang sudah ada di server (menghindari duplicate key error)
            customerId = existingCust['id'];
          } else {
            // Belum ada, masukkan pelanggan baru dengan phone yang sudah dinormalisasi
            try {
              final newCustRes = await supabase
                  .from('customers')
                  .insert({
                    'name': custName,
                    'phone': phone62.isNotEmpty ? phone62 : rawPhone,
                    'address': customerMap['address'],
                  })
                  .select('id')
                  .single();
              customerId = newCustRes['id'];
            } on PostgrestException catch (e) {
              if (e.code == '23505' ||
                  e.message.toLowerCase().contains('unique') ||
                  e.message.toLowerCase().contains('phone')) {
                // Jika terjadi tabrakan nomor, ambil ID pelanggan yang ada
                dynamic fallbackCust;
                if (phoneFilters.isNotEmpty) {
                  fallbackCust = await supabase
                      .from('customers')
                      .select('id')
                      .or(phoneFilters.join(','))
                      .limit(1)
                      .maybeSingle();
                }
                if (fallbackCust != null) {
                  customerId = fallbackCust['id'];
                } else {
                  rethrow;
                }
              } else {
                rethrow;
              }
            }
          }
        }

        // Insert Transaction to Supabase
        String invoiceNumber = txData['invoice_number'] ?? '';
        final now = DateTime.now();

        // Check if invoice number already exists to prevent duplicate conflict
        final existingInvoice = await supabase
            .from('transactions')
            .select('id')
            .eq('invoice_number', invoiceNumber)
            .maybeSingle();

        if (existingInvoice != null) {
          // If invoice conflict exists, append safe suffix
          invoiceNumber = '$invoiceNumber-${now.millisecondsSinceEpoch % 100}';
        }

        final List<dynamic> itemsPayloadRaw = txData['items_payload'] ?? [];
        final List<Map<String, dynamic>> itemsPayload =
            itemsPayloadRaw.map((raw) {
          final m = Map<String, dynamic>.from(raw);
          return {
            'service_id': m['service_id'],
            'unit_price': m['unit_price'] ?? 0,
            'quantity': m['quantity'],
            'subtotal': m['subtotal'],
          };
        }).toList();

        // Simpan Header & Items secara ATOMIK via RPC
        await supabase.rpc('create_order_atomic', params: {
          'p_invoice_number': invoiceNumber,
          'p_user_id': txData['user_id'],
          'p_customer_id': customerId,
          'p_total_amount': txData['total_amount'],
          'p_payment_status': txData['payment_status'],
          'p_payment_method': txData['payment_method'],
          'p_paid_at': txData['paid_at'],
          'p_order_status': txData['order_status'],
          'p_est_completed_at': txData['est_completed_at'],
          'p_notes': txData['notes'],
          'p_items': itemsPayload,
          'p_created_at': txData['created_at'],
        });

        synced++;
      } catch (e) {
        debugPrint('Failed to sync offline transaction: $e');
        failed++;
        remainingList.add(txData); // Keep in queue to retry later
      }
    }

    // Update local queue with any items that failed
    await prefs.setString(keyPendingTx, jsonEncode(remainingList));

    // Sinkronkan pembaruan status transaksi yang tertunda (order_status & payment_status)
    final List<Map<String, dynamic>> remainingStatusUpdates = [];
    for (final updateItem in statusUpdates) {
      try {
        final targetId = updateItem['id'] as String;
        final payload = Map<String, dynamic>.from(updateItem['updates'] ?? {});
        if (payload.isNotEmpty) {
          await supabase.from('transactions').update(payload).eq('id', targetId);
          synced++;
        }
      } catch (e) {
        debugPrint('Failed to sync status update for ${updateItem['id']}: $e');
        failed++;
        remainingStatusUpdates.add(updateItem);
      }
    }
    await prefs.setString(
        keyPendingStatusUpdates, jsonEncode(remainingStatusUpdates));

    await updatePendingCount();
    isSyncing.value = false;

    if (synced > 0) {
      if (Get.isRegistered<TransactionController>()) {
        Get.find<TransactionController>().fetchTransactions();
        Get.find<TransactionController>().fetchTodayStats();
      }
      if (Get.isRegistered<CustomerController>()) {
        Get.find<CustomerController>().fetchCustomers();
      }

      SnackbarHelper.success(
        '$synced data offline berhasil disinkronkan ke server.',
        title: 'Sinkronisasi Selesai',
      );
    }

    return SyncResult(
      syncedCount: synced,
      failedCount: failed,
      message: synced > 0
          ? '$synced data berhasil disinkronkan'
          : 'Gagal menyinkronkan data offline.',
    );
  }
}

/// Lifecycle observer that triggers sync when app resumes
class _SyncLifecycleObserver extends WidgetsBindingObserver {
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (OfflineSyncService.pendingCount.value > 0 ||
          OfflineSyncService._needsAuthProfileSync()) {
        OfflineSyncService.attemptAutoSync();
      }
    }
  }
}
