import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../../app/routes.dart';
import '../../../../../app/theme.dart';
import '../../../../../shared/widgets/error_state_view.dart';
import '../../data/learning_repository.dart';

class QuizTab extends ConsumerWidget {
  const QuizTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final subjects = ref.watch(quizSubjectsProvider);

    return subjects.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => Center(
        child: ErrorStateView(
          error: error,
          onRetry: () => ref.invalidate(quizSubjectsProvider),
          fallbackMessage: 'Could not load quiz subjects.',
        ),
      ),
      data: (list) {
        if (list.isEmpty) {
          return const Center(child: Text('No quizzes available yet.', style: TextStyle(color: kGreyColor)));
        }
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: const Color(0xFFEAF2FB), borderRadius: BorderRadius.circular(12)),
              child: Row(
                children: [
                  Icon(Icons.emoji_events_outlined, color: Theme.of(context).colorScheme.primary),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Practice quizzes from JAMB/WAEC/NECO-style questions. Compete on the school leaderboard!',
                      style: TextStyle(color: Theme.of(context).colorScheme.primary, fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const Text('Choose a subject', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            const SizedBox(height: 10),
            ...list.map((s) => _SubjectTile(subjectTag: s.subjectTag, questionCount: s.questionCount)),
          ],
        );
      },
    );
  }
}

class _SubjectTile extends ConsumerStatefulWidget {
  final String subjectTag;
  final int questionCount;
  const _SubjectTile({required this.subjectTag, required this.questionCount});

  @override
  ConsumerState<_SubjectTile> createState() => _SubjectTileState();
}

class _SubjectTileState extends ConsumerState<_SubjectTile> {
  bool _starting = false;

  Future<void> _start() async {
    setState(() => _starting = true);
    try {
      final session = await ref.read(learningRepositoryProvider).startQuiz(widget.subjectTag);
      if (mounted) {
        context.push(Routes.studentQuizQuestion, extra: {'session': session});
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not start this quiz. Please try again.')),
        );
      }
    } finally {
      if (mounted) setState(() => _starting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFE2E8F0))),
      child: ListTile(
        title: Text(widget.subjectTag, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text('${widget.questionCount} questions available', style: const TextStyle(color: kGreyColor, fontSize: 12)),
        trailing: ElevatedButton(
          onPressed: _starting ? null : _start,
          child: _starting
              ? const SizedBox(height: 16, width: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : const Text('Start Quiz'),
        ),
      ),
    );
  }
}
