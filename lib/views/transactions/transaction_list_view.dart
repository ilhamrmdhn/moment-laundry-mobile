import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../../controllers/transaction_controller.dart';
import '../../core/constants/app_colors.dart';
import '../../services/offline_sync_service.dart';
import 'widgets/transaction_active_filter_banner.dart';
import 'widgets/transaction_list_card.dart';
import 'widgets/transaction_list_empty_state.dart';

class TransactionListView extends StatefulWidget {
  const TransactionListView({super.key});

  @override
  State<TransactionListView> createState() => _TransactionListViewState();
}

class _TransactionListViewState extends State<TransactionListView> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    if (_scrollController.hasClients &&
        _scrollController.position.pixels >=
            _scrollController.position.maxScrollExtent - 250) {
      final controller = Get.find<TransactionController>();
      controller.loadMoreTransactions();
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<TransactionController>();

    final List<Map<String, String>> statusTabs = const [
      {'label': 'Semua', 'value': 'SEMUA'},
      {'label': 'Antrean', 'value': 'ANTREAN'},
      {'label': 'Diproses', 'value': 'DIPROSES'},
      {'label': 'Siap Ambil', 'value': 'SIAP AMBIL'},
      {'label': 'Selesai', 'value': 'SELESAI'},
      {'label': 'Batal', 'value': 'BATAL'},
    ];

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Riwayat Transaksi'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Search Bar Header (100% Identik dengan Buku Pelanggan)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              color: AppColors.surface,
              child: TextField(
                controller: controller.searchController,
                onChanged: controller.searchTransactions,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'Cari no. invoice, nama, atau no. WA...',
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    size: 22,
                  ),
                  suffixIcon: Obx(
                    () => controller.searchQuery.value.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear_rounded, size: 20),
                            onPressed: () {
                              controller.searchController.clear();
                              controller.searchTransactions('');
                              FocusScope.of(context).unfocus();
                              FocusManager.instance.primaryFocus?.unfocus();
                              SystemChannels.textInput.invokeMethod('TextInput.hide');
                            },
                          )
                        : (controller.isSearchingServer.value
                            ? const Padding(
                                padding: EdgeInsets.all(12.0),
                                child: SizedBox(
                                  width: 16,
                                  height: 16,
                                  child:
                                      CircularProgressIndicator(strokeWidth: 2),
                                ),
                              )
                            : const SizedBox.shrink()),
                  ),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  filled: true,
                  fillColor: AppColors.background,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),

            // Filter Horizontal Capsule Tabs (6 Alur Status Utama)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(
                  bottom: BorderSide(color: AppColors.border, width: 1),
                ),
              ),
              child: Obx(() {
                final upperFilter =
                    controller.selectedFilter.value.toUpperCase();
                const specialFilters = {
                  'HARI_INI',
                  'HARI INI',
                  'MASUK HARI INI',
                  'HARUS_SELESAI',
                  'HARUS SELESAI',
                  'LEWAT_WAKTU',
                  'LEWAT WAKTU',
                  'TERLAMBAT',
                  'OVERDUE',
                };
                final isSpecialFilter = specialFilters.contains(upperFilter);

                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  child: Row(
                    children: statusTabs.map((tab) {
                      final val = tab['value']!;
                      final isSelected = val == 'SEMUA'
                          ? (isSpecialFilter ||
                              upperFilter == 'ALL' ||
                              upperFilter == 'SEMUA')
                          : (!isSpecialFilter &&
                              (val == upperFilter ||
                                  (val == 'ANTREAN' &&
                                      upperFilter == 'ANTRIAN') ||
                                  (val == 'DIPROSES' &&
                                      upperFilter == 'PROSES') ||
                                  (val == 'SIAP AMBIL' &&
                                      (upperFilter == 'SIAP AMBIL' ||
                                          upperFilter == 'SIAP_AMBIL'))));

                      return Padding(
                        padding: const EdgeInsets.only(right: 8.0),
                        child: InkWell(
                          onTap: () {
                            controller.applyFilter(val);
                            if (_scrollController.hasClients) {
                              _scrollController.jumpTo(0);
                            }
                          },
                          borderRadius: BorderRadius.circular(20),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 8),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? AppColors.primary
                                  : AppColors.background,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: isSelected
                                    ? AppColors.primary
                                    : AppColors.border,
                              ),
                            ),
                            child: Text(
                              tab['label']!,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: isSelected
                                    ? FontWeight.bold
                                    : FontWeight.w500,
                                color: isSelected
                                    ? Colors.white
                                    : AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                );
              }),
            ),

            // Banner Filter Khusus Dashboard
            TransactionActiveFilterBanner(
              controller: controller,
              scrollController: _scrollController,
            ),

            // Transactions List
            Expanded(
              child: RefreshIndicator(
                onRefresh: () async {
                  if (OfflineSyncService.pendingCount.value > 0) {
                    unawaited(OfflineSyncService.attemptAutoSync());
                  }
                  await controller.fetchTransactions();
                },
                child: Obx(() {
                  if (controller.isLoading.value) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (controller.filteredTransactions.isEmpty) {
                    return TransactionListEmptyState(
                      currentFilter: controller.selectedFilter.value,
                      searchQuery: controller.searchQuery.value,
                    );
                  }

                  final itemCount = controller.filteredTransactions.length +
                      (controller.isLoadingMore.value ? 1 : 0);

                  return ListView.separated(
                    controller: _scrollController,
                    physics: const AlwaysScrollableScrollPhysics(),
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
                    itemCount: itemCount,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      if (index == controller.filteredTransactions.length) {
                        return const Center(
                          child: Padding(
                            padding: EdgeInsets.symmetric(vertical: 16),
                            child: SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          ),
                        );
                      }
                      final tx = controller.filteredTransactions[index];
                      return TransactionListCard(tx: tx);
                    },
                  );
                }),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
