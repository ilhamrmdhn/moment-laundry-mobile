import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../controllers/transaction_controller.dart';
import '../../../models/transaction_model.dart';
import 'payment_method_picker_sheet.dart';

/// Helper optimistik untuk memastikan responsivitas instan di UI
Future<void> applyOptimisticTxUpdate({
  required Rx<TransactionModel> tx,
  required TransactionController txController,
  required TransactionModel optimistic,
  required Future<bool> Function() execute,
}) async {
  final prev = tx.value;
  tx.value = optimistic;
  final success = await execute();
  if (!success) {
    tx.value = prev;
  } else {
    final updated =
        txController.transactions.firstWhereOrNull((t) => t.id == prev.id);
    if (updated != null) {
      tx.value = updated;
    }
  }
}

class TransactionStatusSection extends StatelessWidget {
  final Rx<TransactionModel> tx;
  final TransactionController txController;

  const TransactionStatusSection({
    super.key,
    required this.tx,
    required this.txController,
  });

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final currentTx = tx.value;
      final isPaid = currentTx.isPaid;
      final isTerminal = currentTx.isTerminalStatus;
      final orderStatus = currentTx.orderStatusDisplayName;

      return Row(
        children: [
          // Pill Pengerjaan (Clean Static Indicator)
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
              decoration: BoxDecoration(
                color: currentTx.orderStatusBgColor,
                borderRadius: BorderRadius.circular(10),
              ),
              alignment: Alignment.center,
              child: Text(
                orderStatus,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: currentTx.orderStatusColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                  letterSpacing: 0.2,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),

          // Pill Pembayaran (Tappable for Quick Pre-payment if BELUM BAYAR)
          Expanded(
            child: InkWell(
              onTap: (isTerminal || isPaid)
                  ? null
                  : () async {
                      final chosen = await PaymentMethodPickerSheet.show();
                      if (chosen == null) return;

                      await applyOptimisticTxUpdate(
                        tx: tx,
                        txController: txController,
                        optimistic: currentTx.copyWith(
                          paymentStatus: 'LUNAS',
                          paymentMethod: chosen,
                        ),
                        execute: () => txController.updatePaymentStatus(
                          currentTx.id,
                          'LUNAS',
                          paymentMethod: chosen,
                        ),
                      );
                    },
              borderRadius: BorderRadius.circular(10),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
                decoration: BoxDecoration(
                  color: currentTx.paymentStatusBgColor,
                  borderRadius: BorderRadius.circular(10),
                  border: (!isPaid && !isTerminal)
                      ? Border.all(
                          color: currentTx.paymentStatusColor
                              .withValues(alpha: 0.3),
                          width: 1,
                        )
                      : null,
                ),
                alignment: Alignment.center,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: Text(
                        isPaid
                            ? 'LUNAS (${currentTx.paymentMethod ?? "Tunai"})'
                            : currentTx.paymentStatusDisplayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: currentTx.paymentStatusColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ),
                    if (!isPaid && !isTerminal) ...[
                      const SizedBox(width: 2),
                      Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 16,
                        color: currentTx.paymentStatusColor,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      );
    });
  }
}
