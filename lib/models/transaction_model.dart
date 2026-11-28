import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import 'customer_model.dart';
import 'service_model.dart';

class TransactionItemModel {
  final String id;
  final String transactionId;
  final String serviceId;
  final num unitPrice;
  final num quantity;
  final num subtotal;
  final ServiceModel? service;

  TransactionItemModel({
    required this.id,
    required this.transactionId,
    required this.serviceId,
    this.unitPrice = 0,
    required this.quantity,
    required this.subtotal,
    this.service,
  });

  factory TransactionItemModel.fromJson(Map<String, dynamic> json) {
    final s = json['services'] != null
        ? ServiceModel.fromJson(json['services'])
        : null;
    final parsedUnitPrice = json['unit_price'] ?? s?.price ?? 0;

    return TransactionItemModel(
      id: json['id'] ?? '',
      transactionId: json['transaction_id'] ?? '',
      serviceId: json['service_id'] ?? '',
      unitPrice: parsedUnitPrice,
      quantity: json['quantity'] ?? 0,
      subtotal: json['subtotal'] ?? 0,
      service: s,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'transaction_id': transactionId,
      'service_id': serviceId,
      'unit_price': unitPrice,
      'quantity': quantity,
      'subtotal': subtotal,
      if (service != null) 'services': service!.toJson(),
    };
  }

  /// Format kuantitas: Jika Pcs / Satuan atau bilangan bulat, jangan gunakan desimal
  String get formattedQuantity {
    final unit = service?.unitDisplayName.toLowerCase() ?? '';
    final isPcs =
        service?.isSatuan == true || unit == 'pcs' || unit == 'satuan';
    if (isPcs) {
      return quantity.toInt().toString();
    }
    if (quantity == quantity.roundToDouble()) {
      return quantity.toInt().toString();
    }
    final fixed1 = quantity.toStringAsFixed(1);
    if (double.tryParse(fixed1) == quantity) {
      return fixed1;
    }
    return quantity.toString();
  }

  /// Tarif satuan historis layanan transaksi (Snapshot riil saat transaksi dibuat)
  num get historicalUnitPrice {
    if (unitPrice > 0) return unitPrice;
    if (service != null && service!.price > 0) return service!.price;
    if (quantity > 0) return (subtotal / quantity).round();
    return 0;
  }
}

class TransactionModel {
  final String id;
  final String invoiceNumber;
  final String userId;
  final String customerId;
  final num totalAmount;
  final String paymentStatus; // 'LUNAS' or 'BELUM'
  final String orderStatus; // 'ANTREAN', 'DIPROSES', 'SELESAI', 'DIAMBIL', 'BATAL'
  final DateTime? createdAt;
  final DateTime? estCompletedAt; // Janji selesai pengerjaan
  final String? notes; // Catatan khusus dari pelanggan
  final String? paymentMethod; // e.g. 'Tunai', 'QRIS', 'Transfer Bank'
  final DateTime? paidAt;
  final List<TransactionItemModel>? items;
  final CustomerModel? customer;

  TransactionModel({
    required this.id,
    required this.invoiceNumber,
    required this.userId,
    required this.customerId,
    required this.totalAmount,
    required this.paymentStatus,
    required this.orderStatus,
    this.createdAt,
    this.estCompletedAt,
    this.notes,
    this.paymentMethod,
    this.paidAt,
    this.items,
    this.customer,
  });

  bool get isPaid => paymentStatus.toUpperCase() == 'LUNAS';

  String get paymentStatusDisplayName {
    if (isCancelled) return 'DIBATALKAN';
    return isPaid ? 'LUNAS' : 'BELUM BAYAR';
  }

  Color get paymentStatusColor {
    if (isCancelled) return AppColors.textSecondary;
    return isPaid ? AppColors.success : AppColors.danger;
  }

  Color get paymentStatusBgColor {
    if (isCancelled) return AppColors.background;
    return isPaid ? AppColors.successContainer : AppColors.dangerContainer;
  }
  bool get isOffline => id.startsWith('off_') || invoiceNumber.contains('-OFF');

  TransactionModel copyWith({
    String? id,
    String? invoiceNumber,
    String? userId,
    String? customerId,
    num? totalAmount,
    String? paymentStatus,
    String? orderStatus,
    DateTime? createdAt,
    DateTime? estCompletedAt,
    String? notes,
    String? paymentMethod,
    DateTime? paidAt,
    List<TransactionItemModel>? items,
    CustomerModel? customer,
  }) {
    return TransactionModel(
      id: id ?? this.id,
      invoiceNumber: invoiceNumber ?? this.invoiceNumber,
      userId: userId ?? this.userId,
      customerId: customerId ?? this.customerId,
      totalAmount: totalAmount ?? this.totalAmount,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      orderStatus: orderStatus ?? this.orderStatus,
      createdAt: createdAt ?? this.createdAt,
      estCompletedAt: estCompletedAt ?? this.estCompletedAt,
      notes: notes ?? this.notes,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      paidAt: paidAt ?? this.paidAt,
      items: items ?? this.items,
      customer: customer ?? this.customer,
    );
  }

  bool get isActive {
    final s = orderStatusDisplayName;
    return s == 'ANTREAN' || s == 'DIPROSES';
  }

  bool get isTerminalStatus {
    final s = orderStatusDisplayName;
    return s == 'SELESAI' || s == 'BATAL';
  }

  bool get isReadyForPickup => orderStatusDisplayName == 'SIAP AMBIL';

  bool get isCompleted => orderStatusDisplayName == 'SELESAI';

  bool get isCancelled => orderStatusDisplayName == 'BATAL';

  bool get isMustFinishToday {
    if (isTerminalStatus || isReadyForPickup || estCompletedAt == null) return false;
    final now = DateTime.now();
    final est = estCompletedAt!.toLocal();
    return est.year == now.year && est.month == now.month && est.day == now.day;
  }

  bool get isOverdue {
    if (estCompletedAt == null || isTerminalStatus || isReadyForPickup) return false;
    return DateTime.now().isAfter(estCompletedAt!);
  }

  String get orderStatusDisplayName {
    switch (orderStatus.toUpperCase().replaceAll('_', ' ').trim()) {
      case 'ANTREAN':
      case 'ANTRIAN':
        return 'ANTREAN';
      case 'DIPROSES':
      case 'PROSES':
        return 'DIPROSES';
      case 'SIAP AMBIL':
        return 'SIAP AMBIL';
      case 'SELESAI':
      case 'DIAMBIL':
        return 'SELESAI';
      case 'BATAL':
        return 'BATAL';
      default:
        return orderStatus;
    }
  }

  Color get orderStatusColor {
    switch (orderStatus.toUpperCase().replaceAll('_', ' ').trim()) {
      case 'ANTREAN':
      case 'ANTRIAN':
        return AppColors.warning;
      case 'DIPROSES':
      case 'PROSES':
        return AppColors.primary;
      case 'SIAP AMBIL':
        return AppColors.purpleDark;
      case 'SELESAI':
      case 'DIAMBIL':
        return AppColors.success;
      case 'BATAL':
      default:
        return AppColors.danger;
    }
  }

  Color get orderStatusBgColor {
    switch (orderStatus.toUpperCase().replaceAll('_', ' ').trim()) {
      case 'ANTREAN':
      case 'ANTRIAN':
        return AppColors.warningContainer;
      case 'DIPROSES':
      case 'PROSES':
        return AppColors.primaryContainer;
      case 'SIAP AMBIL':
        return AppColors.purpleContainer;
      case 'SELESAI':
      case 'DIAMBIL':
        return AppColors.successContainer;
      case 'BATAL':
      default:
        return AppColors.dangerContainer;
    }
  }

  factory TransactionModel.fromJson(Map<String, dynamic> json) {
    return TransactionModel(
      id: json['id'] ?? '',
      invoiceNumber: json['invoice_number'] ?? '',
      userId: json['user_id'] ?? '',
      customerId: json['customer_id'] ?? '',
      totalAmount: json['total_amount'] ?? 0,
      paymentStatus: json['payment_status'] ?? 'BELUM',
      orderStatus: json['order_status'] ?? 'ANTREAN',
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'])
          : null,
      estCompletedAt: json['est_completed_at'] != null
          ? DateTime.tryParse(json['est_completed_at'])
          : null,
      notes: json['notes'],
      paymentMethod: json['payment_method'] as String?,
      paidAt: json['paid_at'] != null
          ? DateTime.tryParse(json['paid_at'])
          : null,
      items: json['transaction_items'] != null
          ? (json['transaction_items'] as List)
              .map((item) => TransactionItemModel.fromJson(item))
              .toList()
          : null,
      customer: json['customers'] != null
          ? CustomerModel.fromJson(json['customers'])
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'invoice_number': invoiceNumber,
      'user_id': userId,
      'customer_id': customerId,
      'total_amount': totalAmount,
      'payment_status': paymentStatus,
      'order_status': orderStatus,
      if (createdAt != null) 'created_at': createdAt!.toIso8601String(),
      if (estCompletedAt != null)
        'est_completed_at': estCompletedAt!.toIso8601String(),
      if (notes != null && notes!.trim().isNotEmpty) 'notes': notes!.trim(),
      if (paymentMethod != null && paymentMethod!.trim().isNotEmpty)
        'payment_method': paymentMethod!.trim(),
      if (paidAt != null) 'paid_at': paidAt!.toIso8601String(),
      if (customer != null) 'customers': customer!.toJson(),
      if (items != null)
        'transaction_items': items!.map((e) => e.toJson()).toList(),
    };
  }
}
