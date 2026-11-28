import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/utils/error_helper.dart';
import '../core/utils/snackbar_helper.dart';
import '../core/utils/whatsapp_helper.dart';
import '../models/customer_model.dart';
import '../services/offline_sync_service.dart';
import 'pos_controller.dart';

class CustomerController extends GetxController {
  final SupabaseClient? _customClient;
  SupabaseClient get _supabase => _customClient ?? Supabase.instance.client;

  CustomerController({SupabaseClient? supabaseClient})
      : _customClient = supabaseClient;

  final RxList<CustomerModel> customers = <CustomerModel>[].obs;
  final RxList<CustomerModel> filteredCustomers = <CustomerModel>[].obs;

  final RxBool isLoading = false.obs;
  final RxBool isSaving = false.obs;

  // Search
  final searchController = TextEditingController();
  final RxString searchQuery = ''.obs;

  // Form Controllers
  final nameController = TextEditingController();
  final phoneController = TextEditingController();
  final addressController = TextEditingController();
  final formKey = GlobalKey<FormState>();

  @override
  void onInit() {
    super.onInit();
    final hasSession = _supabase.auth.currentSession != null;
    if (hasSession) {
      try {
        fetchCustomers();
      } catch (_) {}
    } else {
      _loadCachedCustomersQuietly();
    }
  }

  Future<void> _loadCachedCustomersQuietly() async {
    try {
      final cached = await OfflineSyncService.getCachedCustomers();
      if (cached.isNotEmpty && customers.isEmpty) {
        customers.value = cached;
        filteredCustomers.value = cached;
      }
    } catch (_) {}
  }

  /// FR-08 & FR-09: Fetch all customers with offline cache support
  Future<void> fetchCustomers() async {
    // 1. Load local cache first if available
    try {
      final cached = await OfflineSyncService.getCachedCustomers();
      if (cached.isNotEmpty && customers.isEmpty) {
        customers.value = cached;
        filteredCustomers.value = cached;
      }
    } catch (_) {}

    // Fast-path: jika offline, langsung gunakan cache lokal tanpa menunggu timeout jaringan
    final hasNet = await OfflineSyncService.hasInternetConnection();
    if (!hasNet) {
      final cached = await OfflineSyncService.getCachedCustomers();
      if (cached.isNotEmpty) {
        customers.value = cached;
        filteredCustomers.value = cached;
      }
      isLoading.value = false;
      return;
    }

    isLoading.value = true;
    try {
      final List<dynamic> response = await _supabase
          .from('customers')
          .select()
          .order('created_at', ascending: false)
          .timeout(const Duration(seconds: 4));

      customers.value =
          response.map((json) => CustomerModel.fromJson(json)).toList();
      filteredCustomers.value = customers;

      // 2. Update local cache
      await OfflineSyncService.cacheCustomers(customers);
    } on SocketException {
      if (customers.isEmpty) {
        SnackbarHelper.warning(
          'Tidak dapat memuat data pelanggan karena Anda offline.',
          title: 'Koneksi Terputus',
        );
      }
    } on TimeoutException {
      // Timeout jaringan, gunakan data lokal
    } catch (e) {
      if (!ErrorHelper.isNetworkError(e) || customers.isEmpty) {
        SnackbarHelper.error(
          ErrorHelper.getHumanReadableMessage(e),
          title: 'Gagal Memuat',
        );
      }
    } finally {
      isLoading.value = false;
    }
  }

  /// FR-09: Search customer by name or phone (supports 08, 62, and shorthand)
  void searchCustomer(String query) {
    searchQuery.value = query;
    final q = query.trim().toLowerCase();
    if (q.isEmpty) {
      filteredCustomers.value = customers;
    } else {
      filteredCustomers.value = customers.where((c) {
        final nameMatch = c.name.toLowerCase().contains(q);
        final phoneMatch = WhatsAppHelper.isPhoneMatch(c.phone, q);
        final addressMatch = c.address?.toLowerCase().contains(q) ?? false;
        return nameMatch || phoneMatch || addressMatch;
      }).toList();
    }
  }

  void resetForm() {
    FocusManager.instance.primaryFocus?.unfocus();
    SystemChannels.textInput.invokeMethod('TextInput.hide');
    nameController.clear();
    phoneController.clear();
    addressController.clear();
  }

  void prepareEdit(CustomerModel customer) {
    nameController.text = customer.name;
    phoneController.text = WhatsAppHelper.to08(customer.phone);
    addressController.text = customer.address ?? '';
  }

  /// Format nama agar setiap kata diawali huruf kapital (Title Case), e.g. "rangga" -> "Rangga"
  static String formatName(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return trimmed;
    return trimmed.split(RegExp(r'\s+')).map((word) {
      if (word.isEmpty) return '';
      return word[0].toUpperCase() +
          (word.length > 1 ? word.substring(1).toLowerCase() : '');
    }).join(' ');
  }

  /// Cek apakah nomor telepon sudah terdaftar pada pelanggan lain
  CustomerModel? findDuplicateCustomer(String phone, {String? excludeId}) {
    final cleanDigits = phone.replaceAll(RegExp(r'\D'), '');
    if (cleanDigits.length < 8) return null;

    final norm62 = WhatsAppHelper.formatPhone(cleanDigits);
    final norm08 = WhatsAppHelper.to08(cleanDigits);

    for (final c in customers) {
      if (excludeId != null && c.id == excludeId) continue;
      final cClean = c.phone.replaceAll(RegExp(r'\D'), '');
      final c62 = WhatsAppHelper.formatPhone(cClean);
      final c08 = WhatsAppHelper.to08(cClean);

      if (cClean == cleanDigits ||
          c62 == norm62 ||
          c08 == norm08 ||
          WhatsAppHelper.isPhoneMatch(c.phone, cleanDigits)) {
        return c;
      }
    }
    return null;
  }

  /// FR-08: Add new Customer with duplicate phone protection
  Future<void> addCustomer() async {
    if (!formKey.currentState!.validate()) return;

    // Tutup keyboard segera agar tidak menggantung saat proses simpan
    FocusManager.instance.primaryFocus?.unfocus();
    SystemChannels.textInput.invokeMethod('TextInput.hide');

    final formattedName = formatName(nameController.text);
    final formattedPhone = WhatsAppHelper.formatPhone(phoneController.text.trim());

    // 1. Client-side duplicate check (mencegah duplikat baik online maupun offline)
    final duplicate = findDuplicateCustomer(formattedPhone);
    if (duplicate != null) {
      SnackbarHelper.warning(
        'Nomor WhatsApp ini sudah digunakan oleh "${duplicate.name}".',
        title: 'Nomor Sudah Terdaftar',
        duration: const Duration(seconds: 4),
      );

      // Jika sedang berada di POS, tawarkan otomatis pilih pelanggan yang sudah ada
      if (Get.isRegistered<PosController>()) {
        Get.find<PosController>().selectedCustomer.value = duplicate;
        Get.back(); // Tutup form tambah pelanggan
      }
      return;
    }

    isSaving.value = true;
    try {
      final hasNet = await OfflineSyncService.hasInternetConnection();
      if (!hasNet) {
        throw const SocketException('Offline mode detected');
      }

      final res = await _supabase
          .from('customers')
          .insert({
            'name': formattedName,
            'phone': formattedPhone,
            'address': addressController.text.trim().isEmpty
                ? null
                : addressController.text.trim(),
          })
          .select()
          .single()
          .timeout(const Duration(seconds: 4));

      final newCustomer = CustomerModel.fromJson(res);
      customers.insert(0, newCustomer);
      searchCustomer(searchController.text);
      await OfflineSyncService.cacheCustomers(customers);

      // Jika sedang buka POS, langsung pilih pelanggan baru ini
      if (Get.isRegistered<PosController>()) {
        Get.find<PosController>().selectedCustomer.value = newCustomer;
      }

      FocusManager.instance.primaryFocus?.unfocus();
      SystemChannels.textInput.invokeMethod('TextInput.hide');
      Get.back(); // Close bottom sheet / dialog
      resetForm();

      SnackbarHelper.success('Pelanggan "${newCustomer.name}" berhasil ditambahkan.');
    } on PostgrestException catch (e) {
      SnackbarHelper.error(
        e.code == '23505'
            ? 'Nomor WhatsApp sudah terdaftar untuk pelanggan lain.'
            : ErrorHelper.getHumanReadableMessage(e),
        title: 'Gagal Menyimpan',
      );
    } catch (e) {
      if (ErrorHelper.isNetworkError(e)) {
        final now = DateTime.now();
        final offlineCustomer = CustomerModel(
          id: 'off_${now.millisecondsSinceEpoch}',
          name: formattedName,
          phone: formattedPhone,
          address: addressController.text.trim().isEmpty
              ? null
              : addressController.text.trim(),
          createdAt: now,
        );

        customers.insert(0, offlineCustomer);
        searchCustomer(searchController.text);
        await OfflineSyncService.cacheCustomers(customers);

        // Jika sedang buka POS, langsung pilih pelanggan offline ini
        if (Get.isRegistered<PosController>()) {
          Get.find<PosController>().selectedCustomer.value = offlineCustomer;
        }

        FocusManager.instance.primaryFocus?.unfocus();
        SystemChannels.textInput.invokeMethod('TextInput.hide');
        Get.back(); // Close bottom sheet / dialog
        resetForm();

        SnackbarHelper.warning(
          'Pelanggan "${offlineCustomer.name}" tersimpan di HP & akan disinkronkan otomatis saat online.',
          title: 'Tersimpan Offline',
        );
      } else {
        SnackbarHelper.error(
          ErrorHelper.getHumanReadableMessage(e),
          title: 'Gagal Menyimpan',
        );
      }
    } finally {
      isSaving.value = false;
    }
  }

  /// Update existing Customer
  Future<void> updateCustomer(String id) async {
    if (!formKey.currentState!.validate()) return;

    // Tutup keyboard segera
    FocusManager.instance.primaryFocus?.unfocus();
    SystemChannels.textInput.invokeMethod('TextInput.hide');

    final formattedName = formatName(nameController.text);
    final formattedPhone = WhatsAppHelper.formatPhone(phoneController.text.trim());
    final duplicate = findDuplicateCustomer(formattedPhone, excludeId: id);
    if (duplicate != null) {
      SnackbarHelper.warning(
        'Nomor WhatsApp ini sudah digunakan oleh pelanggan "${duplicate.name}".',
        title: 'Nomor Sudah Terdaftar',
      );
      return;
    }

    isSaving.value = true;
    try {
      final res = await _supabase
          .from('customers')
          .update({
            'name': formattedName,
            'phone': formattedPhone,
            'address': addressController.text.trim().isEmpty
                ? null
                : addressController.text.trim(),
          })
          .eq('id', id)
          .select()
          .single();

      final updatedCustomer = CustomerModel.fromJson(res);
      final index = customers.indexWhere((c) => c.id == id);
      if (index != -1) {
        customers[index] = updatedCustomer;
        searchCustomer(searchController.text);
      }

      FocusManager.instance.primaryFocus?.unfocus();
      SystemChannels.textInput.invokeMethod('TextInput.hide');
      Get.back(); // Close bottom sheet
      resetForm();

      SnackbarHelper.success(
        'Data pelanggan "${updatedCustomer.name}" berhasil diperbarui.',
        title: 'Berhasil Diperbarui',
      );
    } on PostgrestException catch (e) {
      SnackbarHelper.error(
        e.code == '23505'
            ? 'Nomor WhatsApp sudah digunakan oleh pelanggan lain.'
            : ErrorHelper.getHumanReadableMessage(e),
        title: 'Gagal Memperbarui',
      );
    } catch (e) {
      SnackbarHelper.error(
        ErrorHelper.getHumanReadableMessage(e),
        title: 'Gagal Memperbarui',
      );
    } finally {
      isSaving.value = false;
    }
  }

  /// Delete Customer
  Future<bool> deleteCustomer(String id, [String? name]) async {
    try {
      await _supabase.from('customers').delete().eq('id', id);
      customers.removeWhere((c) => c.id == id);
      searchCustomer(searchController.text);

      SnackbarHelper.success(
        name != null && name.isNotEmpty
            ? 'Pelanggan "$name" berhasil dihapus.'
            : 'Data pelanggan berhasil dihapus.',
        title: 'Pelanggan Dihapus',
      );
      return true;
    } on PostgrestException catch (e) {
      SnackbarHelper.error(
        e.code == '23503'
            ? 'Tidak dapat menghapus pelanggan karena memiliki riwayat transaksi aktif.'
            : ErrorHelper.getHumanReadableMessage(e),
        title: 'Gagal Menghapus',
      );
      return false;
    } catch (e) {
      SnackbarHelper.error(
        ErrorHelper.getHumanReadableMessage(e),
        title: 'Gagal Menghapus',
      );
      return false;
    }
  }

  @override
  void onClose() {
    searchController.dispose();
    nameController.dispose();
    phoneController.dispose();
    addressController.dispose();
    super.onClose();
  }
}
