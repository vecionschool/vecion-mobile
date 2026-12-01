import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../app/routes.dart';
import '../../../app/theme.dart';
import '../../../shared/widgets/error_state_view.dart';
import '../data/exams_models.dart';
import '../data/exams_repository.dart';

const Map<String, (String, Color, Color)> _badgeStyles = {
  'draft': ('Draft', Color(0xFFF1F5F9), Color(0xFF64748B)),
  'sent_for_review': ('Sent for Review', Color(0xFFFFFBEB), Color(0xFFD97706)),
  'approved': ('Approved', Color(0xFFECFDF5), Color(0xFF059669)),
  'awaiting_grading': ('Awaiting Grading', Color(0xFFF5F3FF), Color(0xFF7C3AED)),
  'graded': ('Graded', Color(0xFFECFDF5), Color(0xFF059669)),
  'rejected': ('Rejected', Color(0xFFFEF2F2), Color(0xFFDC2626)),
};

class ExamsListTab extends ConsumerWidget {
  const ExamsListTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final exams = ref.watch(myExamsListProvider);

    return RefreshIndicator(
      onRefresh: () => ref.refresh(myExamsListProvider.future),
      child: exams.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => ListView(
          children: [
            Padding(
              padding: const EdgeInsets.all(32),
              child: ErrorStateView(
                error: error,
                onRetry: () => ref.invalidate(myExamsListProvider),
                fallbackMessage: 'Could not load your exams right now.',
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
                  child: Center(child: Text('No exams yet. Tap + to create one.', style: TextStyle(color: kGreyColor))),
                ),
              ],
            );
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
            children: [
              const Text('Recent exams', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              ...list.map((e) => _ExamCard(exam: e)),
            ],
          );
        },
      ),
    );
  }
}

class _ExamCard extends ConsumerWidget {
  final ExamSummary exam;
  const _ExamCard({required this.exam});

  String _timestampLabel() {
    switch (exam.reviewBadge) {
      case 'sent_for_review':
        return 'Sent: ${DateFormat('MMM d, h:mm a').format(exam.updatedAt)}';
      case 'approved':
        return 'Approved: ${DateFormat('MMM d, h:mm a').format(exam.updatedAt)}';
      case 'awaiting_grading':
      case 'graded':
        return 'Completed: ${DateFormat('MMM d, h:mm a').format(exam.endTime)}';
      case 'rejected':
        return 'Rejected: ${DateFormat('MMM d, h:mm a').format(exam.updatedAt)}';
      default:
        return 'Last edited: ${DateFormat('MMM d').format(exam.updatedAt)}';
    }
  }

  void _showMenu(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (sheetContext) {
        final items = <Widget>[];
        if (exam.hasAttempts) {
          items.add(ListTile(
            leading: const Icon(Icons.bar_chart_outlined),
            title: const Text('Grade students'),
            onTap: () {
              Navigator.pop(sheetContext);
              context.push(Routes.gradeStudents, extra: {'examId': exam.id, 'examName': exam.name});
            },
          ));
        } else {
          items.add(ListTile(
            leading: const Icon(Icons.visibility_outlined),
            title: const Text('Preview exam'),
            onTap: () {
              Navigator.pop(sheetContext);
              context.push(Routes.examDetail, extra: {'examId': exam.id});
            },
          ));
          items.add(ListTile(
            leading: const Icon(Icons.edit_outlined),
            title: const Text('Edit exam'),
            onTap: () async {
              Navigator.pop(sheetContext);
              try {
                final detail = await ref.read(examsRepositoryProvider).getExamDetail(exam.id);
                if (context.mounted) {
                  context.push(Routes.examCreate, extra: {'existingExam': detail});
                }
              } catch (_) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Could not load this exam for editing.')),
                  );
                }
              }
            },
          ));
        }
        items.add(ListTile(
          leading: const Icon(Icons.delete_outline, color: Colors.red),
          title: const Text('Delete exam', style: TextStyle(color: Colors.red)),
          onTap: () async {
            Navigator.pop(sheetContext);
            await ref.read(examsRepositoryProvider).deleteExam(exam.id);
            ref.invalidate(myExamsListProvider);
          },
        ));
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(mainAxisSize: MainAxisSize.min, children: items),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (label, bg, fg) = _badgeStyles[exam.reviewBadge] ?? _badgeStyles['draft']!;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFFE2E8F0))),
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
              Text('${exam.subjectName} — ${exam.className}', style: const TextStyle(color: kGreyColor, fontSize: 12)),
              IconButton(
                icon: const Icon(Icons.more_vert, size: 18),
                onPressed: () => _showMenu(context, ref),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(exam.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
          const SizedBox(height: 4),
          Text(
            '${exam.questionCount} Questions | ${exam.durationMinutes ~/ 60 > 0 ? '${exam.durationMinutes ~/ 60}hr ' : ''}${exam.durationMinutes % 60}min | ${exam.totalStudents} Students',
            style: const TextStyle(color: kGreyColor, fontSize: 12),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(Icons.calendar_today_outlined, size: 12, color: kGreyColor),
              const SizedBox(width: 5),
              Text(_timestampLabel(), style: const TextStyle(color: kGreyColor, fontSize: 12)),
            ],
          ),
        ],
      ),
    );
  }
}
