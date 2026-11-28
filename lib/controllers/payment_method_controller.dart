import 'dart:async';
import 'dart:io';
import 'package:get/get.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/utils/error_helper.dart';
import '../core/utils/snackbar_helper.dart';
import '../models/payment_method_model.dart';
import '../services/offline_sync_service.dart';

class PaymentMethodController extends GetxController {
  final SupabaseClient? _customClient;
  SupabaseClient get _supabase => _customClient ?? Supabase.instance.client;

  PaymentMethodController({SupabaseClient? supabaseClient})
      : _customClient = supabaseClient;

  final RxList<PaymentMethodModel> paymentMethods =
      <PaymentMethodModel>[].obs;
  final RxBool isLoading = false.obs;

  List<PaymentMethodModel> get activePaymentMethods =>
      paymentMethods.where((m) => m.isActive).toList();

  @override
  void onInit() {
    super.onInit();
    final hasSession = _supabase.auth.currentSession != null;
    if (hasSession) {
      try {
        fetchPaymentMethods();
      } catch (_) {}
    } else {
      _loadCachedPaymentMethodsQuietly();
    }
  }

  Future<void> _loadCachedPaymentMethodsQuietly() async {
    try {
      final cached = await OfflineSyncService.getCachedPaymentMethods();
      if (cached.isNotEmpty && paymentMethods.isEmpty) {
        paymentMethods.value = cached;
      }
    } catch (_) {}
  }

  /// Ambil semua metode pembayaran dari Supabase dengan dukungan offline cache
  Future<void> fetchPaymentMethods() async {
    // 1. Load local cache first if available
    try {
      final cached = await OfflineSyncService.getCachedPaymentMethods();
      if (cached.isNotEmpty && paymentMethods.isEmpty) {
        paymentMethods.value = cached;
      }
    } catch (_) {}

    // Fast-path: jika offline, langsung gunakan cache lokal tanpa menunggu timeout jaringan
    final hasNet = await OfflineSyncService.hasInternetConnection();
    if (!hasNet) {
      final cached = await OfflineSyncService.getCachedPaymentMethods();
      if (cached.isNotEmpty) {
        paymentMethods.value = cached;
      }
      isLoading.value = false;
      return;
    }

    isLoading.value = true;
    try {
      final List<dynamic> response = await _supabase
          .from('payment_methods')
          .select()
          .order('created_at', ascending: true)
          .timeout(const Duration(seconds: 4));

      paymentMethods.value = response
          .map((json) => PaymentMethodModel.fromJson(json))
          .toList();

      // 2. Update local cache
      await OfflineSyncService.cachePaymentMethods(paymentMethods);
    } on SocketException {
      if (paymentMethods.isEmpty) {
        SnackbarHelper.warning(
          'Tidak dapat memuat metode pembayaran karena offline.',
          title: 'Koneksi Terputus',
        );
      }
    } on TimeoutException {
      // Timeout jaringan, gunakan data lokal
    } catch (e) {
      if (!ErrorHelper.isNetworkError(e) || paymentMethods.isEmpty) {
        SnackbarHelper.error(
          ErrorHelper.getHumanReadableMessage(e),
          title: 'Gagal Memuat Metode Pembayaran',
        );
      }
    } finally {
      isLoading.value = false;
    }
  }

  /// Tambah metode pembayaran baru
  Future<bool> addPaymentMethod({
    required String name,
    required String category,
    String? description,
  }) async {
    try {
      final newMethod = {
        'name': name.trim(),
        'category': category.toUpperCase(),
        'description': description?.trim().isEmpty == true
            ? null
            : description?.trim(),
        'is_active': true,
      };

      final response = await _supabase
          .from('payment_methods')
          .insert(newMethod)
          .select()
          .single();

      paymentMethods.add(PaymentMethodModel.fromJson(response));

      SnackbarHelper.success('Metode pembayaran "$name" berhasil ditambahkan.');
      return true;
    } catch (e) {
      SnackbarHelper.error(
        ErrorHelper.getHumanReadableMessage(e),
        title: 'Gagal Menambahkan',
      );
      return false;
    }
  }

  /// Update metode pembayaran
  Future<bool> updatePaymentMethod({
    required String id,
    required String name,
    required String category,
    String? description,
  }) async {
    try {
      final updates = {
        'name': name.trim(),
        'category': category.toUpperCase(),
        'description': description?.trim().isEmpty == true
            ? null
            : description?.trim(),
      };

      await _supabase.from('payment_methods').update(updates).eq('id', id);

      final index = paymentMethods.indexWhere((m) => m.id == id);
      if (index != -1) {
        paymentMethods[index] = paymentMethods[index].copyWith(
          name: name.trim(),
          category: category.toUpperCase(),
          description: description?.trim().isEmpty == true
              ? null
              : description?.trim(),
        );
      }

      SnackbarHelper.success('Metode pembayaran berhasil diperbarui.');
      return true;
    } catch (e) {
      SnackbarHelper.error(
        ErrorHelper.getHumanReadableMessage(e),
        title: 'Gagal Memperbarui',
      );
      return false;
    }
  }

  /// Toggle status aktif/non-aktif
  Future<void> toggleStatus(String id, bool currentStatus) async {
    final newStatus = !currentStatus;
    try {
      await _supabase
          .from('payment_methods')
          .update({'is_active': newStatus}).eq('id', id);

      final index = paymentMethods.indexWhere((m) => m.id == id);
      if (index != -1) {
        paymentMethods[index] =
            paymentMethods[index].copyWith(isActive: newStatus);
      }
    } catch (e) {
      paymentMethods.refresh();
      SnackbarHelper.error(
        ErrorHelper.getHumanReadableMessage(e),
        title: 'Gagal Mengubah Status',
      );
    }
  }

  /// Hapus metode pembayaran
  Future<bool> deletePaymentMethod(String id) async {
    try {
      await _supabase.from('payment_methods').delete().eq('id', id);
      paymentMethods.removeWhere((m) => m.id == id);

      SnackbarHelper.success(
        'Metode pembayaran telah dihapus.',
        title: 'Berhasil Dihapus',
      );
      return true;
    } catch (e) {
      SnackbarHelper.error(
        ErrorHelper.getHumanReadableMessage(e),
        title: 'Gagal Menghapus',
      );
      return false;
    }
  }
}
