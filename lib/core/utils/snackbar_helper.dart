import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../constants/app_colors.dart';

/// Helper terpadu untuk menampilkan notifikasi snackbar yang konsisten di seluruh aplikasi.
/// Menjamin posisi selalu di atas (TOP) sehingga tidak terhalang navbar atau keyboard,
/// serta memiliki kontras warna & border radius yang seragam.
class SnackbarHelper {
  static void _prepare() {
    if (Get.isSnackbarOpen) {
      Get.closeCurrentSnackbar();
    }
  }

  static void success(
    String message, {
    String title = 'Berhasil',
    Duration? duration,
  }) {
    _prepare();
    Get.snackbar(
      title,
      message,
      snackPosition: SnackPosition.TOP,
      backgroundColor: AppColors.successContainer,
      colorText: AppColors.successDark,
      icon: const Icon(Icons.check_circle_rounded, color: AppColors.successDark),
      margin: const EdgeInsets.all(16),
      borderRadius: 12,
      duration: duration ?? const Duration(seconds: 3),
    );
  }

  static void error(
    String message, {
    String title = 'Gagal',
    Duration? duration,
  }) {
    _prepare();
    Get.snackbar(
      title,
      message,
      snackPosition: SnackPosition.TOP,
      backgroundColor: AppColors.dangerContainer,
      colorText: AppColors.dangerDark,
      icon: const Icon(Icons.error_outline_rounded, color: AppColors.dangerDark),
      margin: const EdgeInsets.all(16),
      borderRadius: 12,
      duration: duration ?? const Duration(seconds: 4),
    );
  }

  static void warning(
    String message, {
    String title = 'Peringatan',
    Duration? duration,
    TextButton? mainButton,
  }) {
    _prepare();
    Get.snackbar(
      title,
      message,
      snackPosition: SnackPosition.TOP,
      backgroundColor: AppColors.warningContainer,
      colorText: AppColors.warningDark,
      icon: const Icon(Icons.warning_amber_rounded, color: AppColors.warningDark),
      margin: const EdgeInsets.all(16),
      borderRadius: 12,
      duration: duration ?? const Duration(seconds: 3),
      mainButton: mainButton,
    );
  }

  static void info(
    String message, {
    String title = 'Informasi',
    Duration? duration,
    TextButton? mainButton,
  }) {
    _prepare();
    Get.snackbar(
      title,
      message,
      snackPosition: SnackPosition.TOP,
      backgroundColor: AppColors.primaryContainer,
      colorText: AppColors.primaryDark,
      icon: const Icon(Icons.info_outline_rounded, color: AppColors.primaryDark),
      margin: const EdgeInsets.all(16),
      borderRadius: 12,
      duration: duration ?? const Duration(seconds: 3),
      mainButton: mainButton,
    );
  }
}
