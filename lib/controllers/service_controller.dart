import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/utils/error_helper.dart';
import '../core/utils/snackbar_helper.dart';
import '../models/service_model.dart';
import '../services/offline_sync_service.dart';

class ServiceController extends GetxController {
  final SupabaseClient? _customClient;
  SupabaseClient get _supabase => _customClient ?? Supabase.instance.client;

  ServiceController({SupabaseClient? supabaseClient})
      : _customClient = supabaseClient;

  final RxList<ServiceModel> services = <ServiceModel>[].obs;
  final RxList<ServiceModel> filteredServices = <ServiceModel>[].obs;

  final RxString selectedFilter = 'ALL'.obs; // 'ALL', 'KILOAN', 'SATUAN', 'METER'
  final RxString selectedUnitType = 'KILOAN'.obs; // 'KILOAN', 'SATUAN', 'METER'
  final RxString selectedDurationUnit = 'HARI'.obs; // 'HARI' atau 'JAM'

  final RxBool isLoading = false.obs;
  final RxBool isSaving = false.obs;

  // Form Controllers
  final nameController = TextEditingController();
  final priceController = TextEditingController();
  final durationController = TextEditingController();
  final descController = TextEditingController();
  final formKey = GlobalKey<FormState>();

  @override
  void onInit() {
    super.onInit();
    final hasSession = _supabase.auth.currentSession != null;
    if (hasSession) {
      try {
        fetchServices();
      } catch (_) {}
    } else {
      _loadCachedServicesQuietly();
    }
  }

  Future<void> _loadCachedServicesQuietly() async {
    try {
      final cached = await OfflineSyncService.getCachedServices();
      if (cached.isNotEmpty && services.isEmpty) {
        services.value = cached;
        applyFilter(selectedFilter.value);
      }
    } catch (_) {}
  }

  /// FR-06: Fetch all master services with offline cache support
  Future<void> fetchServices() async {
    // 1. Load local cache first if available for zero-wait / offline readiness
    try {
      final cached = await OfflineSyncService.getCachedServices();
      if (cached.isNotEmpty && services.isEmpty) {
        services.value = cached;
        applyFilter(selectedFilter.value);
      }
    } catch (_) {}

    // Fast-path: jika offline, langsung gunakan cache lokal tanpa menunggu timeout jaringan
    final hasNet = await OfflineSyncService.hasInternetConnection();
    if (!hasNet) {
      final cached = await OfflineSyncService.getCachedServices();
      if (cached.isNotEmpty) {
        services.value = cached;
        applyFilter(selectedFilter.value);
      }
      isLoading.value = false;
      return;
    }

    isLoading.value = true;
    try {
      final List<dynamic> response = await _supabase
          .from('services')
          .select()
          .order('created_at', ascending: true)
          .timeout(const Duration(seconds: 4));

      services.value = response
          .map((json) => ServiceModel.fromJson(json))
          .toList();
      applyFilter(selectedFilter.value);

      // 2. Update local cache
      await OfflineSyncService.cacheServices(services);
    } on SocketException {
      if (services.isEmpty) {
        SnackbarHelper.warning(
          'Tidak dapat memuat daftar layanan karena offline.',
          title: 'Koneksi Terputus',
        );
      }
    } on TimeoutException {
      // Timeout jaringan, gunakan data lokal
    } catch (e) {
      if (!ErrorHelper.isNetworkError(e) || services.isEmpty) {
        SnackbarHelper.error(
          ErrorHelper.getHumanReadableMessage(e),
          title: 'Gagal Memuat Layanan',
        );
      }
    } finally {
      isLoading.value = false;
    }
  }

  /// Filter services by Kiloan / Satuan / Meter
  void applyFilter(String filter) {
    selectedFilter.value = filter;
    if (filter == 'ALL') {
      filteredServices.value = services;
    } else {
      filteredServices.value = services
          .where((s) => s.unitType.toUpperCase() == filter)
          .toList();
    }
  }

  void resetForm() {
    nameController.clear();
    priceController.clear();
    durationController.clear();
    descController.clear();
    selectedUnitType.value = 'KILOAN';
    selectedDurationUnit.value = 'HARI';
  }

  void prepareEdit(ServiceModel service) {
    nameController.text = service.name;
    priceController.text = service.price.toInt().toString();
    durationController.text = service.duration.toString();
    descController.text = service.description ?? '';
    selectedUnitType.value = service.unitType.toUpperCase();
    selectedDurationUnit.value = service.durationUnit.toUpperCase();
  }

  /// FR-06: Add new service with duration and description
  Future<void> addService() async {
    if (!formKey.currentState!.validate()) return;

    isSaving.value = true;
    try {
      final price =
          num.tryParse(priceController.text.replaceAll(RegExp(r'\D'), '')) ?? 0;
      final duration = int.tryParse(durationController.text.trim()) ?? 2;

      final res = await _supabase
          .from('services')
          .insert({
            'name': nameController.text.trim(),
            'unit_type': selectedUnitType.value,
            'price': price,
            'duration': duration,
            'duration_unit': selectedDurationUnit.value,
            'description': descController.text.trim().isNotEmpty
                ? descController.text.trim()
                : null,
          })
          .select()
          .single();

      final newService = ServiceModel.fromJson(res);
      services.add(newService);
      applyFilter(selectedFilter.value);

      Get.back(); // close modal
      resetForm();

      SnackbarHelper.success('Layanan "${newService.name}" berhasil ditambahkan.');
    } catch (e) {
      SnackbarHelper.error(
        ErrorHelper.getHumanReadableMessage(e),
        title: 'Gagal Menambahkan',
      );
    } finally {
      isSaving.value = false;
    }
  }

  /// FR-06: Update service with duration and description
  Future<void> updateService(String id) async {
    if (!formKey.currentState!.validate()) return;

    isSaving.value = true;
    try {
      final price =
          num.tryParse(priceController.text.replaceAll(RegExp(r'\D'), '')) ?? 0;
      final duration = int.tryParse(durationController.text.trim()) ?? 2;

      final res = await _supabase
          .from('services')
          .update({
            'name': nameController.text.trim(),
            'unit_type': selectedUnitType.value,
            'price': price,
            'duration': duration,
            'duration_unit': selectedDurationUnit.value,
            'description': descController.text.trim().isNotEmpty
                ? descController.text.trim()
                : null,
          })
          .eq('id', id)
          .select()
          .single();

      final updated = ServiceModel.fromJson(res);
      final index = services.indexWhere((s) => s.id == id);
      if (index != -1) {
        services[index] = updated;
        applyFilter(selectedFilter.value);
      }

      Get.back(); // close modal
      resetForm();

      SnackbarHelper.success(
        'Layanan "${updated.name}" berhasil diubah.',
        title: 'Berhasil Diperbarui',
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

  /// FR-06: Delete service
  Future<bool> deleteService(String id, [String? name]) async {
    try {
      await _supabase.from('services').delete().eq('id', id);
      services.removeWhere((s) => s.id == id);
      applyFilter(selectedFilter.value);

      SnackbarHelper.success(
        name != null && name.isNotEmpty
            ? 'Layanan "$name" berhasil dihapus dari sistem.'
            : 'Layanan berhasil dihapus dari sistem.',
        title: 'Layanan Dihapus',
      );
      return true;
    } on PostgrestException catch (e) {
      SnackbarHelper.error(
        e.code == '23503'
            ? 'Layanan tidak dapat dihapus karena sudah digunakan dalam transaksi.'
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
    nameController.dispose();
    priceController.dispose();
    durationController.dispose();
    descController.dispose();
    super.onClose();
  }
}
