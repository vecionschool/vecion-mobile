import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes.dart';
import '../../../../app/theme.dart';
import '../../../../core/sessions/sessions_repository.dart';
import '../../../../shared/widgets/error_state_view.dart';
import '../../../../shared/widgets/parent_bottom_nav.dart';
import '../../home/data/parent_home_repository.dart';
import '../../shared/child_switcher.dart';
import '../../shared/parent_section_header.dart';
import '../../shared/parent_top_bar.dart';
import '../data/parent_fees_models.dart';
import '../data/parent_fees_repository.dart';

const _kFeeTypeFilters = [
  (null, 'All'),
  ('tuition', 'Tuition'),
  ('hostel', 'Boarding'),
  ('exam', 'Exam'),
  ('ict', 'ICT'),
  ('pta', 'PTA'),
];

const _kFeeTypeIcons = {
  'tuition': Icons.school_outlined,
  'hostel': Icons.home_outlined,
  'exam': Icons.edit_note_outlined,
  'ict': Icons.laptop_mac_outlined,
  'pta': Icons.groups_outlined,
};

final _feeTypeFilterProvider = StateProvider.autoDispose<String?>(
  (ref) => null,
);

class ParentFeesScreen extends ConsumerWidget {
  const ParentFeesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final child = ref.watch(selectedChildProvider);

    return Scaffold(
      bottomNavigationBar: const ParentBottomNav(current: ParentTab.fees),
      body: SafeArea(
        child: Column(
          children: [
            const ParentTopBar(),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: ChildSwitcher(),
            ),
            const ParentSectionHeader(title: 'Finance'),
            if (child != null)
              Expanded(child: _FeesBody(studentId: child.studentId)),
          ],
        ),
      ),
    );
  }
}

class _FeesBody extends ConsumerWidget {
  final String studentId;
  const _FeesBody({required this.studentId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final invoices = ref.watch(childFeesProvider(studentId));
    final filter = ref.watch(_feeTypeFilterProvider);
    final term = ref.watch(currentTermProvider);

    return invoices.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => Center(
        child: ErrorStateView(
          error: error,
          onRetry: () => ref.invalidate(childFeesProvider(studentId)),
          fallbackMessage: 'Could not load fees.',
        ),
      ),
      data: (list) {
        final outstanding = list.fold<double>(
          0,
          (sum, i) => sum + i.outstanding,
        );
        final totalPaid = list.fold<double>(0, (sum, i) => sum + i.amountPaid);
        final overdueCount = list.where((i) => i.isOverdue).length;
        final unpaidByDueDate = list.where((i) => !i.isPaid).toList()
          ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
        final nextUnpaidInvoice = unpaidByDueDate.isEmpty
            ? null
            : unpaidByDueDate.first;
        final filtered = filter == null
            ? list
            : list.where((i) => i.feeStructure?.feeType == filter).toList();
        final termLine = term.maybeWhen(
          data: (t) => (t.termName != null && t.sessionLabel != null)
              ? '${t.termName} · ${t.sessionLabel}'
              : null,
          orElse: () => null,
        );

        return RefreshIndicator(
          onRefresh: () => ref.refresh(childFeesProvider(studentId).future),
          child: ListView(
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
                    Text(
                      termLine != null
                          ? 'Finance Summary · $termLine'
                          : 'Finance Summary',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: _SummaryTile(
                            label: overdueCount > 0
                                ? '$overdueCount overdue'
                                : 'Outstanding',
                            value: '₦${outstanding.toStringAsFixed(0)}',
                            onTap: nextUnpaidInvoice == null
                                ? null
                                : () => context.push(
                                    Routes.parentPayInvoice,
                                    extra: {
                                      'invoice': nextUnpaidInvoice,
                                      'studentId': studentId,
                                    },
                                  ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _SummaryTile(
                            label:
                                '${list.where((i) => i.amountPaid > 0).length} payments',
                            value: '₦${totalPaid.toStringAsFixed(0)}',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () => context.push(
                          Routes.parentPaymentHistory,
                          extra: {'studentId': studentId},
                        ),
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.white,
                        ),
                        child: const Text(
                          'View payment history',
                          style: TextStyle(
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 36,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _kFeeTypeFilters.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final (value, label) = _kFeeTypeFilters[index];
                    final selected = filter == value;
                    return ChoiceChip(
                      label: Text(label),
                      selected: selected,
                      onSelected: (_) =>
                          ref.read(_feeTypeFilterProvider.notifier).state =
                              value,
                      selectedColor: kDarkCardColor,
                      backgroundColor: Colors.white,
                      labelStyle: TextStyle(
                        color: selected ? Colors.white : Colors.black87,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                      shape: StadiumBorder(
                        side: BorderSide(
                          color: selected
                              ? kDarkCardColor
                              : const Color(0xFFE2E8F0),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Invoices',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
              ),
              const Text(
                'Tap any overdue or unpaid card to make payment',
                style: TextStyle(color: kGreyColor, fontSize: 12),
              ),
              const SizedBox(height: 10),
              if (filtered.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Center(
                    child: Text(
                      'No invoices in this category.',
                      style: TextStyle(color: kGreyColor),
                    ),
                  ),
                )
              else
                ...filtered.map(
                  (i) => _InvoiceTile(invoice: i, studentId: studentId),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _SummaryTile extends StatelessWidget {
  final String label;
  final String value;
  final VoidCallback? onTap;
  const _SummaryTile({required this.label, required this.value, this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  label,
                  style: const TextStyle(color: Colors.white70, fontSize: 11),
                ),
                if (onTap != null) ...[
                  const SizedBox(width: 4),
                  const Icon(
                    Icons.chevron_right,
                    color: Colors.white54,
                    size: 14,
                  ),
                ],
              ],
            ),
            const SizedBox(height: 2),
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InvoiceTile extends StatelessWidget {
  final ChildInvoice invoice;
  final String studentId;
  const _InvoiceTile({required this.invoice, required this.studentId});

  @override
  Widget build(BuildContext context) {
    final canPay = !invoice.isPaid;
    final icon =
        _kFeeTypeIcons[invoice.feeStructure?.feeType] ??
        Icons.receipt_long_outlined;
    return InkWell(
      onTap: canPay
          ? () => context.push(
              Routes.parentPayInvoice,
              extra: {'invoice': invoice, 'studentId': studentId},
            )
          : null,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: invoice.isOverdue
                ? const Color(0xFFFCA5A5)
                : const Color(0xFFE2E8F0),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: const Color(0xFFEAF2FB),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 18, color: Theme.of(context).colorScheme.primary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    invoice.feeStructure?.name ?? 'Fee',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  Text(
                    'Due ${invoice.dueDate}',
                    style: const TextStyle(color: kGreyColor, fontSize: 12),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '₦${(invoice.isPaid ? invoice.amount : invoice.outstanding).toStringAsFixed(0)}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                if (invoice.lateFeeAmount > 0)
                  Text(
                    '+₦${invoice.lateFeeAmount.toStringAsFixed(0)} late fee',
                    style: const TextStyle(color: kErrorColor, fontSize: 10, fontWeight: FontWeight.w600),
                  ),
                _StatusBadge(invoice: invoice),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final ChildInvoice invoice;
  const _StatusBadge({required this.invoice});

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (invoice.status) {
      'paid' => ('Paid', kSuccessColor),
      'overdue' => ('Overdue', kErrorColor),
      'partially_paid' => ('Partial', kWarningColor),
      _ => ('Unpaid', Theme.of(context).colorScheme.primary),
    };
    return Container(
      margin: const EdgeInsets.only(top: 4),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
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
    );
  }
}
