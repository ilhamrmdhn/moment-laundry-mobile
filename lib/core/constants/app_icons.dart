import 'package:flutter/material.dart';

class AppIcons {
  // Local Icons8 Asset Paths
  static const String washingMachine = 'assets/icons/washing_machine.png';
  static const String home = 'assets/icons/home.png';
  static const String receipt = 'assets/icons/receipt.png';
  static const String customers = 'assets/icons/customers.png';
  static const String reports = 'assets/icons/reports.png';
  static const String profile = 'assets/icons/profile.png';
  static const String addOrder = 'assets/icons/add_order.png';
  static const String addCustomer = 'assets/icons/add_customer.png';
  static const String iron = 'assets/icons/iron.png';
  static const String moneyBag = 'assets/icons/money_bag.png';
  static const String expense = 'assets/icons/expense.png';
  static const String deliveryBox = 'assets/icons/delivery_box.png';
  static const String whatsapp = 'assets/icons/whatsapp.png';
  static const String checked = 'assets/icons/checked.png';
  static const String hourglass = 'assets/icons/hourglass.png';
  static const String timer = 'assets/icons/timer.png';

  /// Reusable widget for rendering Icons8 icon
  static Widget icon(
    String assetPath, {
    double size = 24,
    BoxFit fit = BoxFit.contain,
    Color? color,
  }) {
    return Image.asset(
      assetPath,
      width: size,
      height: size,
      fit: fit,
      color: color,
      gaplessPlayback: true,
    );
  }

  /// Mendapatkan icon Material Vector yang konsisten berdasarkan satuan layanan
  static IconData getServiceVectorIcon(String unitType) {
    final u = unitType.toUpperCase();
    if (u == 'METER' || u == 'M') {
      return Icons.straighten_rounded;
    }
    if (u == 'KILOAN' || u == 'KG') {
      return Icons.scale_rounded;
    }
    // Default Satuan (Pcs): Gantungan Baju / Dry Cleaning
    return Icons.dry_cleaning_rounded;
  }
}
