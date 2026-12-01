import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../../app/routes.dart';
import '../../../../../app/theme.dart';
import '../../../../../shared/widgets/error_state_view.dart';
import '../../../home/data/parent_home_repository.dart';
import '../../data/parent_school_life_models.dart';
import '../../data/parent_school_life_repository.dart';

class ParentLibraryFinesTab extends ConsumerWidget {
  const ParentLibraryFinesTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final child = ref.watch(selectedChildProvider);
    if (child == null) return const SizedBox.shrink();
    final fines = ref.watch(childLibraryFinesProvider(child.studentId));

    return fines.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => Center(
        child: ErrorStateView(
          error: error,
          onRetry: () => ref.invalidate(childLibraryFinesProvider(child.studentId)),
          fallbackMessage: 'Could not load library fines.',
        ),
      ),
      data: (summary) {
        final unpaid = summary.records
            .where((r) => r.hasFine && !r.isPaid)
            .toList();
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
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Outstanding Library Fines',
                          style: TextStyle(color: Colors.white70, fontSize: 12),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '₦${summary.totalOutstanding.toStringAsFixed(0)}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 24,
                          ),
                        ),
                        Text(
                          '${unpaid.length} unpaid fine${unpaid.length == 1 ? '' : 's'}',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (unpaid.isNotEmpty)
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: kDarkCardColor,
                      ),
                      onPressed: () => context.push(
                        Routes.parentPayFine,
                        extra: {
                          'studentId': child.studentId,
                          'records': unpaid,
                          'total': summary.totalOutstanding,
                        },
                      ),
                      child: const Text('Pay All'),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Text(
                'Fines are charged per day overdue. Unresolved fines may suspend future borrowing.',
                style: TextStyle(color: kGreyColor, fontSize: 12),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'All Fines',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
            const SizedBox(height: 10),
            if (summary.records.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: Text(
                    'No borrowed books yet.',
                    style: TextStyle(color: kGreyColor),
                  ),
                ),
              )
            else
              ...summary.records.map(
                (r) => _FineTile(record: r, studentId: child.studentId),
              ),
          ],
        );
      },
    );
  }
}

class _FineTile extends StatelessWidget {
  final LibraryBorrowRecord record;
  final String studentId;
  const _FineTile({required this.record, required this.studentId});

  @override
  Widget build(BuildContext context) {
    final canPay = record.hasFine && !record.isPaid && !record.isPending;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: record.hasFine && !record.isPaid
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
                  record.bookTitle,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                if (record.bookAuthor != null)
                  Text(
                    record.bookAuthor!,
                    style: const TextStyle(color: kGreyColor, fontSize: 12),
                  ),
                Text(
                  'Due ${record.dueDate}${record.returnedDate != null ? ' · Returned ${record.returnedDate}' : ' · Not yet returned'}',
                  style: const TextStyle(color: kGreyColor, fontSize: 11),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                record.hasFine
                    ? '₦${record.fineAmount.toStringAsFixed(0)}'
                    : '—',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: record.hasFine && !record.isPaid
                      ? kErrorColor
                      : kSuccessColor,
                ),
              ),
              if (canPay)
                TextButton(
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  onPressed: () => context.push(
                    Routes.parentPayFine,
                    extra: {
                      'studentId': studentId,
                      'records': [record],
                      'total': record.fineAmount,
                    },
                  ),
                  child: const Text('Pay Fine'),
                )
              else if (record.isPending)
                const Text(
                  'Pending',
                  style: TextStyle(
                    color: kWarningColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                )
              else if (record.isPaid)
                const Text(
                  'Paid',
                  style: TextStyle(
                    color: kSuccessColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
