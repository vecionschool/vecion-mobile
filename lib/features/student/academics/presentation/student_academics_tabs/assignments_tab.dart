import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../../app/routes.dart';
import '../../../../../app/theme.dart';
import '../../../../../shared/widgets/error_state_view.dart';
import '../../data/student_academics_models.dart';
import '../../data/student_academics_repository.dart';

class AssignmentsTab extends ConsumerWidget {
  const AssignmentsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final assignments = ref.watch(myAssignmentsAsStudentProvider);

    return assignments.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => Center(
        child: ErrorStateView(
          error: error,
          onRetry: () => ref.invalidate(myAssignmentsAsStudentProvider),
          fallbackMessage: 'Could not load your assignments.',
        ),
      ),
      data: (list) {
        final due = list.where((a) => !a.isSubmitted).toList();
        final graded = list.where((a) => a.isSubmitted && a.submission!.isGraded).toList();
        final submittedUngraded = list.where((a) => a.isSubmitted && !a.submission!.isGraded).toList();

        if (list.isEmpty) {
          return const Center(child: Text('No assignments yet.', style: TextStyle(color: kGreyColor)));
        }

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            ...due.map((a) => _DueTile(assignment: a)),
            ...submittedUngraded.map((a) => _SubmittedTile(assignment: a)),
            if (graded.isNotEmpty) ...[
              const SizedBox(height: 12),
              const Text('My Graded Assignments/Test', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
              const SizedBox(height: 8),
              ...graded.map((a) => _GradedTile(assignment: a)),
            ],
          ],
        );
      },
    );
  }
}

class _DueTile extends StatelessWidget {
  final StudentAssignment assignment;
  const _DueTile({required this.assignment});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: assignment.isOverdue ? const Color(0xFFFCA5A5) : const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(assignment.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                Text(assignment.subjectName, style: const TextStyle(color: kGreyColor, fontSize: 12)),
                Text(
                  assignment.isOverdue ? 'Overdue' : 'Due ${DateFormat('MMM d').format(assignment.deadline)}',
                  style: TextStyle(color: assignment.isOverdue ? const Color(0xFFDC2626) : kGreyColor, fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
          ElevatedButton(
            onPressed: () => context.push(Routes.studentAssignmentSubmit, extra: {'assignment': assignment}),
            child: const Text('Submit'),
          ),
        ],
      ),
    );
  }
}

class _SubmittedTile extends StatelessWidget {
  final StudentAssignment assignment;
  const _SubmittedTile({required this.assignment});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFE2E8F0))),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(assignment.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                Text(assignment.subjectName, style: const TextStyle(color: kGreyColor, fontSize: 12)),
              ],
            ),
          ),
          Row(
            children: [
              if (assignment.submission!.isLate) ...[
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: const Color(0xFFFEF2F2), borderRadius: BorderRadius.circular(999)),
                  child: const Text('Late', style: TextStyle(color: Color(0xFFDC2626), fontSize: 11, fontWeight: FontWeight.w600)),
                ),
                const SizedBox(width: 6),
              ],
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: const Color(0xFFECFDF5), borderRadius: BorderRadius.circular(999)),
                child: const Text('Submitted', style: TextStyle(color: Color(0xFF059669), fontSize: 11, fontWeight: FontWeight.w600)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _GradedTile extends StatelessWidget {
  final StudentAssignment assignment;
  const _GradedTile({required this.assignment});

  @override
  Widget build(BuildContext context) {
    final submission = assignment.submission!;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFE2E8F0))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(child: Text(assignment.title, style: const TextStyle(fontWeight: FontWeight.w700))),
              Text('${submission.score!.toStringAsFixed(0)}/${assignment.maxScore}', style: const TextStyle(fontWeight: FontWeight.bold)),
            ],
          ),
          if (submission.feedback != null && submission.feedback!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: const Color(0xFFEAF2FB), borderRadius: BorderRadius.circular(10)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Teacher Feedback', style: TextStyle(color: Theme.of(context).colorScheme.primary, fontSize: 11, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Text(submission.feedback!, style: const TextStyle(fontSize: 13)),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
