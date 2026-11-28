import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/utils/error_helper.dart';
import '../core/utils/snackbar_helper.dart';
import '../core/utils/whatsapp_helper.dart';
import '../models/customer_model.dart';
import '../models/service_model.dart';
import '../models/transaction_model.dart';
import '../services/offline_sync_service.dart';
import '../services/receipt_settings_service.dart';
import '../views/pos/widgets/pos_order_success_dialog.dart';
import 'transaction_controller.dart';

/// Item dalam keranjang order POS
class PosOrderItem {
  final ServiceModel service;
  final RxDouble quantity;
  final TextEditingController qtyController;
  final VoidCallback? onQuantityChanged;

  PosOrderItem({
    required this.service,
    double initialQty = 0.0,
    this.onQuantityChanged,
  })  : quantity = ((service.isKiloan || service.isMeter)
                ? initialQty
                : initialQty.roundToDouble())
            .obs,
        qtyController = TextEditingController(
          text: _formatQty(
              initialQty, service.isKiloan || service.isMeter),
        ) {
    qtyController.addListener(_onTextChanged);
  }

  static String _formatQty(double val, [bool allowsDecimal = true]) {
    if (val == 0) return '0';
    if (!allowsDecimal || val == val.roundToDouble()) {
      return val.toInt().toString();
    }
    final fixed1 = val.toStringAsFixed(1);
    if (double.tryParse(fixed1) == val) {
      return fixed1;
    }
    return val.toStringAsFixed(2);
  }

  void _onTextChanged() {
    final text = qtyController.text.replaceAll(',', '.').trim();
    final val = double.tryParse(text);
    if (val != null && val >= 0 && (val - quantity.value).abs() > 0.0001) {
      quantity.value = !allowsDecimal ? val.roundToDouble() : val;
      onQuantityChanged?.call();
    }
  }

  double get subtotal => service.price.toDouble() * quantity.value;

  /// Pembulatan ke kelipatan Rp 500 terdekat (MOMent Laundry standard rounding)
  num get subtotalRounded {
    if (subtotal <= 0) return 0;
    return (subtotal / 500).round() * 500;
  }

  bool get allowsDecimal => service.isKiloan || service.isMeter;
  String get unitLabel => service.unitDisplayName;

  /// Format kuantitas: Jika Pcs / Satuan atau bilangan bulat, jangan gunakan desimal
  String get formattedQuantity {
    if (!allowsDecimal) {
      return quantity.value.toInt().toString();
    }
    if (quantity.value == quantity.value.roundToDouble()) {
      return quantity.value.toInt().toString();
    }
    final fixed1 = quantity.value.toStringAsFixed(1);
    if (double.tryParse(fixed1) == quantity.value) {
      return fixed1;
    }
    return quantity.value.toString();
  }

  void increment() {
    final step = allowsDecimal ? 0.5 : 1.0;
    final newQty = quantity.value == 0
        ? 1.0
        : ((quantity.value + step) * 100).roundToDouble() / 100;
    setQuantity(newQty);
  }

  void decrement([VoidCallback? onMinReached]) {
    final step = allowsDecimal ? 0.5 : 1.0;
    const minVal = 0.0;
    if (quantity.value - step >= minVal) {
      final newQty = ((quantity.value - step) * 100).roundToDouble() / 100;
      setQuantity(newQty);
    } else if (onMinReached != null) {
      onMinReached();
    }
  }

  void setQuantity(double qty) {
    if (qty < 0) return;
    final finalQty = !allowsDecimal ? qty.roundToDouble() : qty;
    quantity.value = finalQty;
    final formatted = _formatQty(finalQty, allowsDecimal);
    if (qtyController.text != formatted) {
      qtyController.text = formatted;
      qtyController.selection = TextSelection.fromPosition(
        TextPosition(offset: qtyController.text.length),
      );
    }
    onQuantityChanged?.call();
  }

  void dispose() {
    qtyController.removeListener(_onTextChanged);
    qtyController.dispose();
  }
}

class PosController extends GetxController {
  final SupabaseClient? _customClient;
  SupabaseClient get _supabase => _customClient ?? Supabase.instance.client;

  PosController({SupabaseClient? supabaseClient}) : _customClient = supabaseClient;

  // Selected State
  final Rxn<CustomerModel> selectedCustomer = Rxn<CustomerModel>();
  final RxList<PosOrderItem> orderItems = <PosOrderItem>[].obs;

  // Payment & Order Status
  final RxString paymentStatus = 'BELUM'.obs; // 'BELUM' or 'LUNAS'
  final RxnString selectedPaymentMethod = RxnString(); // null by default (uncheck)
  final RxString orderStatus = 'ANTREAN'.obs;

  // Customer Special Instructions / Notes
  final TextEditingController notesController = TextEditingController();

  // Form State
  final RxBool isSubmitting = false.obs;

  // Automatic calculation of grand subtotal
  double get subtotal =>
      orderItems.fold(0.0, (sum, item) => sum + item.subtotal);

  /// Grand Total tagihan: Pembulatan ke kelipatan Rp 500 terdekat
  num get totalAmount {
    if (orderItems.isEmpty || subtotal <= 0) return 0;
    if (orderItems.length == 1) {
      return orderItems.first.subtotalRounded;
    }
    return orderItems.fold<num>(0, (sum, item) => sum + item.subtotalRounded);
  }

  bool get allowsDecimal =>
      orderItems.isNotEmpty && orderItems.any((i) => i.allowsDecimal);

  String get unitLabel =>
      orderItems.isNotEmpty ? orderItems.first.unitLabel : 'Kg';

  DateTime? get estimatedCompletionTime {
    if (orderItems.isEmpty) return null;
    DateTime? maxEst;
    for (final item in orderItems) {
      final est = item.service.calculateEstimatedCompletion();
      if (maxEst == null || est.isAfter(maxEst)) {
        maxEst = est;
      }
    }
    return maxEst;
  }

  void selectCustomer(CustomerModel customer) {
    selectedCustomer.value = customer;
  }

  /// Tambah Layanan ke Nota Order (fokus penambahan layanan)
  void addService(ServiceModel service,
      {double initialQty = 0.0, bool showSnackbar = false}) {
    final existingIndex = orderItems.indexWhere((item) =>
        item.service.id.toString() == service.id.toString() ||
        item.service.name.trim().toLowerCase() ==
            service.name.trim().toLowerCase());

    if (existingIndex < 0) {
      orderItems.add(
        PosOrderItem(
          service: service,
          initialQty: initialQty,
          onQuantityChanged: () => orderItems.refresh(),
        ),
      );
      if (showSnackbar) {
        SnackbarHelper.info(
          '${service.name} berhasil ditambahkan ke daftar pesanan.',
          title: 'Layanan Ditambahkan',
          duration: const Duration(seconds: 2),
        );
      }
    }
  }

  /// Hapus layanan dari daftar order
  void removeService(int index) {
    if (index >= 0 && index < orderItems.length) {
      final removed = orderItems.removeAt(index);
      removed.dispose();
    }
  }

  void clearAllServices() {
    for (final item in orderItems) {
      item.dispose();
    }
    orderItems.clear();
  }

  void togglePaymentStatus(bool isPaid) {
    paymentStatus.value = isPaid ? 'LUNAS' : 'BELUM';
    // Whenever payment status toggles, reset selectedPaymentMethod so cashier explicitly chooses
    selectedPaymentMethod.value = null;
  }

  /// NFR-03: Generate unique invoice number (e.g. INV-YYYYMMDD-001)
  Future<String> generateUniqueInvoiceNumber() async {
    final now = DateTime.now();
    final todayStr = DateFormat('yyyyMMdd').format(now);

    try {
      // Ambil seluruh invoice hari ini untuk menghitung urutan numerik tertinggi
      final res = await _supabase
          .from('transactions')
          .select('invoice_number')
          .like('invoice_number', 'INV-$todayStr-%')
          .timeout(const Duration(seconds: 3));

      int maxSeq = 0;

      // 1. Cek semua transaksi hari ini di Supabase untuk nomor urut tertinggi
      for (final row in res) {
        final inv = row['invoice_number']?.toString() ?? '';
        final seq = parseInvoiceSequence(inv, todayStr);
        if (seq != null && seq > maxSeq) {
          maxSeq = seq;
        }
      }

      // 2. Cek juga transaksi offline lokal yang belum tersinkron agar tidak tabrakan
      try {
        final pending = await OfflineSyncService.getPendingTransactions();
        for (final p in pending) {
          final inv = p['invoice_number']?.toString() ?? '';
          final seq = parseInvoiceSequence(inv, todayStr);
          if (seq != null && seq > maxSeq) {
            maxSeq = seq;
          }
        }
      } catch (_) {}

      final nextSeq = maxSeq + 1;
      final sequence = nextSeq.toString().padLeft(3, '0');
      return 'INV-$todayStr-$sequence';
    } catch (_) {
      // Fallback offline: cari sequence tertinggi dari antrean lokal dan cache transaksi
      int maxSeq = 0;
      try {
        final pending = await OfflineSyncService.getPendingTransactions();
        for (final p in pending) {
          final inv = p['invoice_number']?.toString() ?? '';
          final seq = parseInvoiceSequence(inv, todayStr);
          if (seq != null && seq > maxSeq) maxSeq = seq;
        }

        final cached = await OfflineSyncService.getCachedTransactions();
        for (final c in cached) {
          final seq = parseInvoiceSequence(c.invoiceNumber, todayStr);
          if (seq != null && seq > maxSeq) maxSeq = seq;
        }
      } catch (_) {}

      if (maxSeq > 0) {
        final nextSeq = maxSeq + 1;
        return 'INV-$todayStr-${nextSeq.toString().padLeft(3, '0')}';
      }

      final suffix = (now.millisecondsSinceEpoch % 1000).toString().padLeft(3, '0');
      return 'INV-$todayStr-$suffix';
    }
  }

  /// Helper untuk mengekstrak nomor urut dari format INV-YYYYMMDD-XXX (mengabaikan nota offline / non-numerik)
  static int? parseInvoiceSequence(String invoiceNumber, String todayStr) {
    if (!invoiceNumber.startsWith('INV-$todayStr-')) return null;
    final parts = invoiceNumber.split('-');
    if (parts.length >= 3) {
      return int.tryParse(parts[2]);
    }
    return null;
  }

  /// FR-10, FR-11: Submit transaction with all items to Supabase
  Future<void> submitTransaction() async {
    // Guard double-submit / rapid tap
    if (isSubmitting.value) return;

    if (selectedCustomer.value == null) {
      SnackbarHelper.warning(
        'Silakan pilih pelanggan terlebih dahulu.',
        title: 'Pilih Pelanggan',
      );
      return;
    }

    if (orderItems.isEmpty) {
      SnackbarHelper.warning(
        'Silakan tambahkan minimal 1 layanan laundry.',
        title: 'Pilih Layanan',
      );
      return;
    }

    final zeroQtyIndex =
        orderItems.indexWhere((item) => item.quantity.value <= 0);
    if (zeroQtyIndex >= 0) {
      final item = orderItems[zeroQtyIndex];
      SnackbarHelper.warning(
        'Silakan masukkan berat/jumlah untuk layanan "${item.service.name}".',
        title: 'Kuantitas Belum Diisi',
      );
      return;
    }

    if (paymentStatus.value == 'LUNAS' &&
        (selectedPaymentMethod.value == null ||
            selectedPaymentMethod.value!.trim().isEmpty)) {
      SnackbarHelper.warning(
        'Silakan pilih metode pembayaran (Tunai, QRIS, Transfer, dll) untuk transaksi lunas.',
        title: 'Pilih Metode Pembayaran',
      );
      return;
    }

    final currentUserId = _supabase.auth.currentUser?.id;
    if (currentUserId == null) {
      SnackbarHelper.error(
        'Silakan login kembali untuk melanjutkan.',
        title: 'Sesi Berakhir',
      );
      return;
    }

    isSubmitting.value = true;
    try {
      // 0. Fast-path offline: jika jaringan terputus, langsung simpan lokal tanpa menunggu socket timeout Supabase
      final hasNet = await OfflineSyncService.hasInternetConnection();
      if (!hasNet) {
        throw const SocketException('Offline mode detected');
      }

      final invoiceNumber = await generateUniqueInvoiceNumber();
      final now = DateTime.now();
      final estCompletedAt =
          estimatedCompletionTime ?? now.add(const Duration(days: 2));
      final notesText = notesController.text.trim();

      final isPaid = paymentStatus.value == 'LUNAS';

      // 1. Siapkan payload items untuk transaksi
      final List<Map<String, dynamic>> itemsPayload = orderItems.map((item) {
        return {
          'service_id': item.service.id,
          'unit_price': item.service.price,
          'quantity': item.quantity.value,
          'subtotal': item.subtotalRounded,
        };
      }).toList();

      // 2. Simpan Header & Seluruh Items secara ATOMIK dalam 1 panggilan RPC database
      final dynamic atomicRes = await _supabase.rpc('create_order_atomic', params: {
        'p_invoice_number': invoiceNumber,
        'p_user_id': currentUserId,
        'p_customer_id': selectedCustomer.value!.id,
        'p_total_amount': totalAmount,
        'p_payment_status': paymentStatus.value,
        'p_order_status': orderStatus.value,
        'p_items': itemsPayload,
        'p_payment_method': isPaid ? selectedPaymentMethod.value : null,
        'p_paid_at': isPaid ? now.toUtc().toIso8601String() : null,
        'p_est_completed_at': estCompletedAt.toUtc().toIso8601String(),
        'p_notes': notesText.isNotEmpty ? notesText : null,
        'p_created_at': now.toUtc().toIso8601String(),
      }).timeout(const Duration(seconds: 5));

      final txMap = Map<String, dynamic>.from(atomicRes as Map);
      txMap['customers'] = selectedCustomer.value!.toJson();
      final createdTx = TransactionModel.fromJson(txMap);

      // Background sync if any offline transactions were pending
      unawaited(OfflineSyncService.syncAllPending());

      // Refresh transaction list and today stats if TransactionController is initialized
      if (Get.isRegistered<TransactionController>()) {
        final txController = Get.find<TransactionController>();
        // Optimistic update: langsung tampilkan data baru detik ini juga
        if (!txController.transactions.any((t) => t.id == createdTx.id)) {
          txController.transactions.insert(0, createdTx);
          txController.applyFilter(txController.selectedFilter.value);
        }
        txController.todayOrdersCount.value++;
        txController.todayRevenue.value += createdTx.totalAmount.toDouble();
        unawaited(txController.fetchTodayStats());
        unawaited(txController.fetchTransactions());
      }

      // Reset form
      resetForm();

      // Show Success Dialog with direct WhatsApp receipt trigger
      _showSuccessDialog(createdTx, isOffline: false);
    } catch (e) {
      if (ErrorHelper.isNetworkError(e)) {
        final now = DateTime.now();
        final estCompletedAt =
            estimatedCompletionTime ?? now.add(const Duration(days: 2));
        final todayStr = DateFormat('yyyyMMdd').format(now);
        final offlineSuffix = (Random().nextInt(90000) + 10000).toString();
        final offlineInvoice = 'INV-$todayStr-OFF$offlineSuffix';
        final notesText = notesController.text.trim();
        final isPaid = paymentStatus.value == 'LUNAS';

        final List<Map<String, dynamic>> itemsPayload = orderItems.map((item) {
          return {
            'service_id': item.service.id,
            'unit_price': item.service.price,
            'quantity': item.quantity.value,
            'subtotal': item.subtotalRounded,
          };
        }).toList();

        final List<TransactionItemModel> itemsModels = orderItems.map((item) {
          return TransactionItemModel(
            id: 'off_item_${now.millisecondsSinceEpoch}_${item.service.id}',
            transactionId: 'off_tx_${now.millisecondsSinceEpoch}',
            serviceId: item.service.id,
            unitPrice: item.service.price,
            quantity: item.quantity.value,
            subtotal: item.subtotalRounded,
            service: item.service,
          );
        }).toList();

        final offlineTx = await OfflineSyncService.saveOfflineTransaction(
          invoiceNumber: offlineInvoice,
          userId: currentUserId,
          customer: selectedCustomer.value!,
          totalAmount: totalAmount,
          paymentStatus: paymentStatus.value,
          paymentMethod: isPaid ? selectedPaymentMethod.value : null,
          paidAt: isPaid ? now : null,
          orderStatus: orderStatus.value,
          estCompletedAt: estCompletedAt,
          notes: notesText.isNotEmpty ? notesText : null,
          itemsPayload: itemsPayload,
          itemsModels: itemsModels,
        );

        // Langsung masukkan ke TransactionController agar detik ini juga muncul di list view!
        if (Get.isRegistered<TransactionController>()) {
          Get.find<TransactionController>().addOfflineTransaction(offlineTx);
        }

        // Reset form
        resetForm();

        // Show Success Dialog marked as OFFLINE
        _showSuccessDialog(offlineTx, isOffline: true);
      } else {
        SnackbarHelper.error(
          ErrorHelper.getHumanReadableMessage(e),
          title: 'Gagal Menyimpan Transaksi',
        );
      }
    } finally {
      isSubmitting.value = false;
    }
  }

  void resetForm() {
    selectedCustomer.value = null;
    clearAllServices();
    notesController.clear();
    paymentStatus.value = 'BELUM';
    selectedPaymentMethod.value = null; // Uncheck by default
    orderStatus.value = 'ANTREAN';
  }

  /// FR-13: Deep link WhatsApp: Otomatis memilih format pesan berdasarkan status transaksi:
  /// - SIAP AMBIL: Mengirim pengingat pengambilan cucian
  /// - SELESAI / DIAMBIL: Mengirim kuitansi digital lunas & ucapan terima kasih
  /// - Status lainnya: Mengirim nota transaksi awal beserta S&K
  static Future<void> sendWhatsAppReceipt(
    TransactionModel tx, {
    bool forceReceipt = false,
  }) async {
    final customer = tx.customer;
    if (customer == null || customer.phone.isEmpty) {
      SnackbarHelper.warning(
        'Nomor WhatsApp pelanggan tidak valid.',
        title: 'WhatsApp Tidak Tersedia',
      );
      return;
    }

    String message;
    if (forceReceipt) {
      message = ReceiptSettingsService.formatReceiptMessage(tx: tx);
    } else if (tx.isReadyForPickup) {
      message = ReceiptSettingsService.formatPickupReminderMessage(tx: tx);
    } else if (tx.isCompleted) {
      message = ReceiptSettingsService.formatCompletedReceiptMessage(tx: tx);
    } else {
      message = ReceiptSettingsService.formatReceiptMessage(tx: tx);
    }

    await WhatsAppHelper.launchWhatsApp(
      phone: customer.phone,
      message: message,
    );
  }

  /// Khusus mengirim pesan pengingat cucian siap diambil
  static Future<void> sendWhatsAppPickupReminder(TransactionModel tx) async {
    final customer = tx.customer;
    if (customer == null || customer.phone.isEmpty) {
      SnackbarHelper.warning(
        'Nomor WhatsApp pelanggan tidak valid.',
        title: 'WhatsApp Tidak Tersedia',
      );
      return;
    }

    final message = ReceiptSettingsService.formatPickupReminderMessage(tx: tx);

    await WhatsAppHelper.launchWhatsApp(
      phone: customer.phone,
      message: message,
    );
  }

  void _showSuccessDialog(TransactionModel tx, {bool isOffline = false}) {
    PosOrderSuccessDialog.show(tx, isOffline: isOffline);
  }

  @override
  void onClose() {
    notesController.dispose();
    clearAllServices();
    super.onClose();
  }
}
