import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../controllers/transaction_controller.dart';
import '../../../services/offline_sync_service.dart';

class HomeOfflineSyncCard extends StatelessWidget {
  const HomeOfflineSyncCard({super.key});

  @override
  Widget build(BuildContext context) {
    final txController = Get.find<TransactionController>();

    return Obx(() {
      final count = OfflineSyncService.pendingCount.value;
      final syncing = OfflineSyncService.isSyncing.value;
      if (count == 0) return const SizedBox.shrink();

      return Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: const Color(0xFFFFFBEB),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFFDE68A)),
          boxShadow: [
            BoxShadow(
              color: Colors.amber.withValues(alpha: 0.08),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            onTap: syncing
                ? null
                : () async {
                    final res = await OfflineSyncService.syncAllPending();
                    if (res.syncedCount > 0) {
                      txController.fetchTransactions();
                      txController.fetchTodayStats();
                    }
                  },
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF59E0B).withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: syncing
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: Color(0xFFD97706),
                            ),
                          )
                        : const Icon(
                            Icons.cloud_off_rounded,
                            size: 20,
                            color: Color(0xFFD97706),
                          ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          syncing
                              ? 'Menyinkronkan $count Nota ke Cloud...'
                              : '$count Nota Tersimpan Offline',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF92400E),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          syncing
                              ? 'Sedang menghubungkan ke server...'
                              : 'Tersimpan aman di HP • Otomatis diunggah saat online',
                          style: const TextStyle(
                            fontSize: 11,
                            color: Color(0xFFB45309),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (!syncing)
                    const Padding(
                      padding: EdgeInsets.only(left: 4),
                      child: Icon(
                        Icons.sync_rounded,
                        size: 18,
                        color: Color(0xFFD97706),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
    });
  }
}
