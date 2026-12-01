import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme.dart';
import '../../../../shared/widgets/app_header_bar.dart';
import '../../../../shared/widgets/error_state_view.dart';
import '../data/parent_fees_models.dart';
import '../data/parent_fees_repository.dart';
import 'transaction_receipt_sheet.dart';

class PaymentHistoryScreen extends ConsumerWidget {
  final String studentId;
  const PaymentHistoryScreen({super.key, required this.studentId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final payments = ref.watch(childPaymentsProvider(studentId));

    return Scaffold(
      appBar: const AppHeaderBar(title: 'Payment History'),
      body: payments.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
          child: ErrorStateView(
            error: error,
            onRetry: () => ref.invalidate(childPaymentsProvider(studentId)),
            fallbackMessage: 'Could not load payment history.',
          ),
        ),
        data: (list) {
          final approvedTotal = list
              .where((p) => p.isApproved)
              .fold<double>(0, (sum, p) => sum + p.amount);
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: kDarkCardColor,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'All Time Total Paid',
                      style: TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '₦${approvedTotal.toStringAsFixed(0)}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 26,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'All Transactions',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
              ),
              const SizedBox(height: 10),
              if (list.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Center(
                    child: Text(
                      'No payments yet.',
                      style: TextStyle(color: kGreyColor),
                    ),
                  ),
                )
              else
                ...list.map((p) => _PaymentTile(payment: p)),
            ],
          );
        },
      ),
    );
  }
}

class _PaymentTile extends StatelessWidget {
  final ChildPayment payment;
  const _PaymentTile({required this.payment});

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (payment.status) {
      'approved' => ('Success', kSuccessColor),
      'rejected' => ('Failed', kErrorColor),
      _ => ('Pending', kWarningColor),
    };
    return InkWell(
      onTap: payment.isApproved
          ? () => showTransactionReceiptSheet(context, payment)
          : null,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: payment.isRejected
                ? const Color(0xFFFCA5A5)
                : const Color(0xFFE2E8F0),
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    payment.feeStructureName ?? 'Payment',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  Text(
                    DateFormat('d MMM yyyy · h:mm a').format(payment.createdAt),
                    style: const TextStyle(color: kGreyColor, fontSize: 12),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${payment.isRejected ? '-' : '+'}₦${payment.amount.toStringAsFixed(0)}',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: payment.isRejected ? kErrorColor : kSuccessColor,
                  ),
                ),
                Container(
                  margin: const EdgeInsets.only(top: 4),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    label,
                    style: TextStyle(
                      color: color,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
