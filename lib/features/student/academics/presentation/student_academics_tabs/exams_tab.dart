import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../../app/routes.dart';
import '../../../../../app/theme.dart';
import '../../../../../shared/widgets/error_state_view.dart';
import '../../../../../shared/widgets/status_badge.dart';
import '../../data/student_academics_models.dart';
import '../../data/student_academics_repository.dart';

class ExamsTab extends ConsumerWidget {
  const ExamsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final exams = ref.watch(myExamsProvider);

    return exams.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => Center(
        child: ErrorStateView(
          error: error,
          onRetry: () => ref.invalidate(myExamsProvider),
          fallbackMessage: 'Could not load your exams.',
        ),
      ),
      data: (list) {
        if (list.isEmpty) {
          return const Center(child: Text('No exams scheduled yet.', style: TextStyle(color: kGreyColor)));
        }
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: const Color(0xFFEAF2FB), borderRadius: BorderRadius.circular(12)),
              child: Row(
                children: [
                  Icon(Icons.event_note, color: Theme.of(context).colorScheme.primary),
                  const SizedBox(width: 10),
                  const Expanded(child: Text('Exam Timetable', style: TextStyle(fontWeight: FontWeight.w700))),
                ],
              ),
            ),
            const SizedBox(height: 12),
            ...list.map((e) => _ExamTile(exam: e)),
          ],
        );
      },
    );
  }
}

class _ExamTile extends StatelessWidget {
  final StudentExam exam;
  const _ExamTile({required this.exam});

  (BadgeTone, String) _statusVisuals() {
    if (exam.isTaken) return (BadgeTone.success, 'Completed');
    if (exam.isInProgress) return (BadgeTone.warning, 'In Progress');
    if (exam.isOpen) return (BadgeTone.info, 'Open');
    return (BadgeTone.neutral, 'Upcoming');
  }

  @override
  Widget build(BuildContext context) {
    final (tone, label) = _statusVisuals();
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
                Text(exam.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                Text('${exam.subjectName} · ${DateFormat('EEE, MMM d · h:mm a').format(exam.startTime)}', style: const TextStyle(color: kGreyColor, fontSize: 12)),
              ],
            ),
          ),
          if (exam.isTaken)
            Text('${exam.score?.toStringAsFixed(0) ?? '—'}/${exam.totalMarks}', style: const TextStyle(fontWeight: FontWeight.bold))
          else if (exam.isOpen || exam.isInProgress)
            ElevatedButton(
              onPressed: () => context.push(Routes.studentExamStart, extra: {'exam': exam}),
              child: Text(exam.isInProgress ? 'Continue' : 'Start'),
            )
          else
            StatusBadge(label: label, tone: tone),
        ],
      ),
    );
  }
}
