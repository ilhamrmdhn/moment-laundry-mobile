import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/transaction_controller.dart';
import '../../core/constants/app_colors.dart';
import '../../models/transaction_model.dart';
import 'widgets/order_status_dialogs.dart';
import 'widgets/payment_method_picker_sheet.dart';
import 'widgets/transaction_action_buttons.dart';
import 'widgets/transaction_more_options_sheet.dart';
import 'widgets/transaction_receipt_card.dart';
import 'widgets/transaction_status_badges.dart';

class TransactionDetailView extends StatefulWidget {
  final TransactionModel transaction;

  const TransactionDetailView({
    super.key,
    required this.transaction,
  });

  @override
  State<TransactionDetailView> createState() => _TransactionDetailViewState();
}

class _TransactionDetailViewState extends State<TransactionDetailView> {
  late final Rx<TransactionModel> _tx;
  final TransactionController _txController = Get.find<TransactionController>();

  @override
  void initState() {
    super.initState();
    final existing = _txController.transactions
        .firstWhereOrNull((t) => t.id == widget.transaction.id);
    _tx = (existing ?? widget.transaction).obs;

    // Keep in sync with global transactions list if updated from other events
    ever(_txController.transactions, (transactions) {
      final updated = transactions
          .firstWhereOrNull((t) => t.id == widget.transaction.id);
      if (updated != null && mounted) {
        _tx.value = updated;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Detail Nota Transaksi'),
        actions: [
          Obx(() {
            final liveTx = _tx.value;
            if (liveTx.isCancelled) {
              return const SizedBox.shrink();
            }

            return IconButton(
              icon: const Icon(Icons.more_vert_rounded),
              tooltip: 'Kelola Pesanan',
              onPressed: () async {
                final action = await TransactionMoreOptionsSheet.show(
                  context,
                  liveTx,
                );
                if (action == null || !context.mounted) return;

                if (action == 'change_payment') {
                  final chosen = await PaymentMethodPickerSheet.show();
                  if (chosen == null || chosen == liveTx.paymentMethod) return;

                  await applyOptimisticTxUpdate(
                    tx: _tx,
                    txController: _txController,
                    optimistic: liveTx.copyWith(
                      paymentStatus: 'LUNAS',
                      paymentMethod: chosen,
                    ),
                    execute: () => _txController.updatePaymentStatus(
                      liveTx.id,
                      'LUNAS',
                      paymentMethod: chosen,
                    ),
                  );
                } else if (action == 'rollback') {
                  final confirm =
                      await OrderStatusDialogs.confirmRollbackToProcessing(
                          context, liveTx);
                  if (!confirm) return;

                  await applyOptimisticTxUpdate(
                    tx: _tx,
                    txController: _txController,
                    optimistic: liveTx.copyWith(orderStatus: 'DIPROSES'),
                    execute: () => _txController.updateOrderStatus(
                      liveTx.id,
                      'DIPROSES',
                    ),
                  );
                } else if (action == 'cancel') {
                  final confirm = await OrderStatusDialogs.confirmCancelOrder(
                      context, liveTx);
                  if (!confirm) return;

                  final isPaid = liveTx.isPaid;
                  await applyOptimisticTxUpdate(
                    tx: _tx,
                    txController: _txController,
                    optimistic: liveTx.copyWith(
                      orderStatus: 'BATAL',
                      paymentStatus: isPaid ? 'BELUM' : liveTx.paymentStatus,
                      paymentMethod: isPaid ? null : liveTx.paymentMethod,
                      paidAt: isPaid ? null : liveTx.paidAt,
                    ),
                    execute: () => _txController.cancelOrder(
                      liveTx.id,
                      isPaid: isPaid,
                    ),
                  );
                }
              },
            );
          }),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(18.0),
                child: TransactionReceiptCard(
                  tx: _tx,
                  txController: _txController,
                ),
              ),
            ),

            // Sticky Bottom Action Center (Cetak, WA & Status Flow)
            TransactionActionButtons(
              tx: _tx,
              txController: _txController,
            ),
          ],
        ),
      ),
    );
  }
}
