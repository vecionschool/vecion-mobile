import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../app/routes.dart';
import '../../../app/theme.dart';
import '../../../shared/widgets/error_state_view.dart';
import '../data/assignments_models.dart';
import '../data/assignments_repository.dart';

/// The Assignments tab content within Academics — "Recent assignments" list,
/// each row navigating to Assignment Details.
class AssignmentsListTab extends ConsumerWidget {
  const AssignmentsListTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final assignments = ref.watch(myAssignmentsListProvider);

    return RefreshIndicator(
      onRefresh: () => ref.refresh(myAssignmentsListProvider.future),
      child: assignments.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => ListView(
          children: [
            Padding(
              padding: const EdgeInsets.all(32),
              child: ErrorStateView(
                error: error,
                onRetry: () => ref.invalidate(myAssignmentsListProvider),
                fallbackMessage: 'Could not load your assignments right now.',
              ),
            ),
          ],
        ),
        data: (list) {
          if (list.isEmpty) {
            return ListView(
              children: const [
                Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(child: Text('No assignments yet. Tap + to create one.', style: TextStyle(color: kGreyColor))),
                ),
              ],
            );
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
            children: [
              const Text('Recent assignments', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              ...list.map((a) => _AssignmentCard(assignment: a)),
            ],
          );
        },
      ),
    );
  }
}

class _AssignmentCard extends ConsumerWidget {
  final AssignmentSummary assignment;
  const _AssignmentCard({required this.assignment});

  (String, Color, Color) _dueChip(DateTime deadline) {
    final now = DateTime.now();
    final days = DateTime(deadline.year, deadline.month, deadline.day)
        .difference(DateTime(now.year, now.month, now.day))
        .inDays;
    if (days < 0) return ('Overdue', const Color(0xFFFEF2F2), const Color(0xFFDC2626));
    if (days == 0) return ('Due today', const Color(0xFFFEF2F2), const Color(0xFFDC2626));
    if (days == 1) return ('Due tomorrow', const Color(0xFFFEF2F2), const Color(0xFFDC2626));
    if (days <= 3) return ('Due in $days days', const Color(0xFFFFFBEB), const Color(0xFFD97706));
    return ('Due in $days days', const Color(0xFFEFF6FF), const Color(0xFF2563EB));
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete assignment?'),
        content: Text('"${assignment.title}" and all student submissions to it will be removed. This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await ref.read(assignmentsRepositoryProvider).delete(assignment.id);
      ref.invalidate(myAssignmentsListProvider);
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not delete this assignment.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (label, bg, fg) = _dueChip(assignment.deadline);

    return InkWell(
      onTap: () => context.push(Routes.assignmentDetails, extra: {'assignmentId': assignment.id}),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999), border: Border.all(color: fg.withValues(alpha: 0.3))),
                  child: Text(label, style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.w600)),
                ),
                const Spacer(),
                Text('${assignment.subjectName} ~ ${assignment.className}', style: const TextStyle(color: kGreyColor, fontSize: 12)),
                PopupMenuButton<String>(
                  padding: EdgeInsets.zero,
                  icon: const Icon(Icons.more_vert, size: 18, color: kGreyColor),
                  onSelected: (v) {
                    if (v == 'delete') _delete(context, ref);
                  },
                  itemBuilder: (context) => const [
                    PopupMenuItem(value: 'delete', child: Text('Delete', style: TextStyle(color: Colors.red))),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(assignment.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.calendar_today_outlined, size: 13, color: kGreyColor),
                const SizedBox(width: 5),
                Text('Due: ${DateFormat('MMM d, h:mm a').format(assignment.deadline)}', style: const TextStyle(color: kGreyColor, fontSize: 12)),
                const SizedBox(width: 14),
                const Icon(Icons.groups_outlined, size: 13, color: kGreyColor),
                const SizedBox(width: 5),
                Text('${assignment.totalStudents} students', style: const TextStyle(color: kGreyColor, fontSize: 12)),
                const SizedBox(width: 14),
                const Icon(Icons.description_outlined, size: 13, color: kGreyColor),
                const SizedBox(width: 5),
                Text('${assignment.submittedCount}/${assignment.totalStudents} submitted', style: const TextStyle(color: kGreyColor, fontSize: 12)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
