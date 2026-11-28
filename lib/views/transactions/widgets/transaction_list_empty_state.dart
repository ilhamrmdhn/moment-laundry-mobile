import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';

class TransactionListEmptyState extends StatelessWidget {
  final String currentFilter;
  final String searchQuery;

  const TransactionListEmptyState({
    super.key,
    required this.currentFilter,
    required this.searchQuery,
  });

  @override
  Widget build(BuildContext context) {
    if (searchQuery.trim().isNotEmpty) {
      return LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.all(32),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: (constraints.maxHeight - 64).clamp(0, double.infinity),
            ),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.search_off_rounded,
                    size: 48,
                    color: AppColors.textMuted,
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Transaksi Tidak Ditemukan',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Tidak ada transaksi yang cocok dengan kata kunci "$searchQuery".',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    String statusTitle = 'Tidak Ada Transaksi';
    String statusDesc =
        'Belum ada pesanan dengan status ini. Buat order baru untuk mulai mencatat transaksi.';

    switch (currentFilter.toUpperCase()) {
      case 'ALL':
      case 'SEMUA':
        statusTitle = 'Belum Ada Transaksi';
        statusDesc = 'Riwayat pesanan laundry Anda akan muncul di sini.';
        break;
      case 'HARI_INI':
      case 'HARI INI':
      case 'MASUK HARI INI':
        statusTitle = 'Belum Ada Order Masuk Hari Ini';
        statusDesc = 'Belum ada transaksi atau pesanan laundry yang masuk pada hari ini.';
        break;
      case 'HARUS_SELESAI':
      case 'HARUS SELESAI':
        statusTitle = 'Tidak Ada Yang Harus Selesai Hari Ini';
        statusDesc =
            'Semua pesanan yang dijadwalkan selesai hari ini sudah tuntas atau belum ada estimasi selesai hari ini.';
        break;
      case 'LEWAT_WAKTU':
      case 'LEWAT WAKTU':
      case 'TERLAMBAT':
      case 'OVERDUE':
        statusTitle = 'Tidak Ada Cucian Terlambat';
        statusDesc =
            'Semua pesanan tepat waktu. Tidak ada cucian yang melewati estimasi selesai.';
        break;
      case 'ANTREAN':
      case 'ANTRIAN':
        statusTitle = 'Tidak Ada Antrean';
        statusDesc = 'Tidak ada pesanan di antrean awal.';
        break;
      case 'DIPROSES':
      case 'PROSES':
        statusTitle = 'Tidak Ada yang Diproses';
        statusDesc =
            'Saat ini tidak ada pakaian yang sedang dicuci atau disetrika.';
        break;
      case 'SIAP_AMBIL':
      case 'SIAP AMBIL':
        statusTitle = 'Tidak Ada Siap Ambil';
        statusDesc = 'Belum ada cucian yang menunggu untuk diambil pelanggan.';
        break;
      case 'SELESAI':
      case 'DIAMBIL':
        statusTitle = 'Belum Ada yang Selesai';
        statusDesc =
            'Transaksi yang telah diambil dan selesai akan tercatat di sini.';
        break;
      case 'BATAL':
        statusTitle = 'Tidak Ada Transaksi Batal';
        statusDesc = 'Tidak ada pesanan laundry yang dibatalkan.';
        break;
    }

    final isOverdueClean = currentFilter.toUpperCase().contains('LEWAT') ||
        currentFilter.toUpperCase().contains('OVERDUE');

    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.all(32),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: (constraints.maxHeight - 64).clamp(0, double.infinity),
          ),
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  isOverdueClean
                      ? Icons.task_alt_rounded
                      : Icons.receipt_long_rounded,
                  size: 48,
                  color: AppColors.textMuted,
                ),
                const SizedBox(height: 20),
                Text(
                  statusTitle,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    letterSpacing: -0.3,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  statusDesc,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
