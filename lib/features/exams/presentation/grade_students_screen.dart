import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../app/theme.dart';
import '../../../shared/widgets/app_header_bar.dart';
import '../../../shared/widgets/error_state_view.dart';
import '../../../shared/widgets/initials_avatar.dart';
import '../../../shared/widgets/status_badge.dart';
import '../data/exams_models.dart';
import '../data/exams_repository.dart';

const Map<String, (String, BadgeTone)> _statusLabels = {
  'not_started': ('Not started', BadgeTone.neutral),
  'in_progress': ('In progress', BadgeTone.warning),
  'submitted': ('Submitted', BadgeTone.success),
  'auto_submitted': ('Auto-submitted', BadgeTone.info),
};

class GradeStudentsScreen extends ConsumerWidget {
  final String examId;
  final String examName;

  const GradeStudentsScreen({super.key, required this.examId, required this.examName});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final attempts = ref.watch(examAttemptsProvider(examId));
    final ungraded = ref.watch(ungradedEssaysProvider(examId));

    return Scaffold(
      appBar: AppHeaderBar(title: examName, subtitle: 'Grade Students'),
      body: attempts.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
          child: ErrorStateView(
            error: error,
            onRetry: () => ref.invalidate(examAttemptsProvider(examId)),
            fallbackMessage: 'Could not load results.',
          ),
        ),
        data: (list) {
          final gradedCount = list.where((a) => a.score != null).length;
          final pendingCount = list.length - gradedCount;
          final ungradedByStudent = <String, List<UngradedEssayAnswer>>{};
          for (final a in ungraded.value ?? const <UngradedEssayAnswer>[]) {
            ungradedByStudent.putIfAbsent(a.studentId, () => []).add(a);
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFFE2E8F0))),
                child: Text('Total Students', style: const TextStyle(color: kGreyColor)),
              ),
              const SizedBox(height: 4),
              Text('${list.length}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              const Text('Grade Students', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
              const SizedBox(height: 8),
              Row(
                children: [
                  StatusBadge(label: '$gradedCount graded', tone: BadgeTone.success),
                  const SizedBox(width: 8),
                  StatusBadge(label: '$pendingCount pending'),
                ],
              ),
              const SizedBox(height: 12),
              Text('${list.length} students total', style: const TextStyle(color: kGreyColor, fontSize: 12)),
              const SizedBox(height: 8),
              ...list.map((attempt) {
                final (label, tone) = _statusLabels[attempt.status] ?? ('Unknown', BadgeTone.neutral);
                final studentUngraded = ungradedByStudent[attempt.studentId] ?? const <UngradedEssayAnswer>[];
                return InkWell(
                  onTap: attempt.status == 'not_started'
                      ? null
                      : () => context.push(
                            Routes.gradeEssay,
                            extra: {
                              'examId': examId,
                              'studentId': attempt.studentId,
                              'studentName': attempt.fullName,
                              'admissionNumber': attempt.admissionNumber,
                              'totalScore': attempt.score,
                              'totalPossible': attempt.totalPossible,
                              'answers': studentUngraded,
                            },
                          ),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFE2E8F0))),
                    child: Row(
                      children: [
                        InitialsAvatar(name: attempt.fullName, size: 36),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(attempt.fullName, style: const TextStyle(fontWeight: FontWeight.w600)),
                              StatusBadge(label: label, tone: tone),
                            ],
                          ),
                        ),
                        if (attempt.score != null)
                          Text('${attempt.score!.toStringAsFixed(0)}/${attempt.totalPossible}', style: const TextStyle(fontWeight: FontWeight.w600)),
                        if (attempt.status != 'not_started') const Icon(Icons.chevron_right, color: kGreyColor),
                      ],
                    ),
                  ),
                );
              }),
            ],
          );
        },
      ),
    );
  }
}
