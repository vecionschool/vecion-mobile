import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme.dart';
import '../../../../shared/widgets/app_header_bar.dart';
import '../../../../shared/widgets/error_state_view.dart';
import '../data/learning_repository.dart';
import '../data/past_questions_models.dart';

class PastQuestionPaperScreen extends ConsumerWidget {
  final String paperId;
  final String title;
  const PastQuestionPaperScreen({
    super.key,
    required this.paperId,
    required this.title,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final paper = ref.watch(_paperProvider(paperId));

    return Scaffold(
      appBar: AppHeaderBar(title: title, subtitle: 'Past Questions'),
      body: paper.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
          child: ErrorStateView(
            error: error,
            onRetry: () => ref.invalidate(_paperProvider(paperId)),
            fallbackMessage: 'Could not load this paper.',
          ),
        ),
        data: (p) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (p.questions.any((q) => q.isSample))
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFBEB),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.info_outline,
                      color: Color(0xFFD97706),
                      size: 18,
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'These are sample practice questions, not official past exam papers.',
                        style: TextStyle(
                          color: Color(0xFFD97706),
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ...p.questions.asMap().entries.map(
              (entry) =>
                  _QuestionCard(index: entry.key + 1, question: entry.value),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuestionCard extends StatelessWidget {
  final int index;
  final PastQuestionItem question;
  const _QuestionCard({required this.index, required this.question});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF2FB),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  'Q$index',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.primary,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  question.text,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...question.options.map((option) {
            final isCorrect = option == question.correctAnswer;
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: isCorrect
                    ? const Color(0xFFECFDF5)
                    : const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: isCorrect
                      ? const Color(0xFF059669)
                      : const Color(0xFFE2E8F0),
                ),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 11,
                    backgroundColor: isCorrect
                        ? const Color(0xFF059669)
                        : const Color(0xFFE2E8F0),
                    child: Text(
                      String.fromCharCode(
                        65 + question.options.indexOf(option),
                      ),
                      style: TextStyle(
                        fontSize: 10,
                        color: isCorrect ? Colors.white : kGreyColor,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      option,
                      style: TextStyle(
                        color: isCorrect
                            ? const Color(0xFF059669)
                            : Colors.black87,
                        fontWeight: isCorrect
                            ? FontWeight.w600
                            : FontWeight.normal,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
          const Divider(height: 24),
          Text(
            'Correct Answer: ${question.correctAnswer}',
            style: TextStyle(
              color: Theme.of(context).colorScheme.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (question.explanation != null &&
              question.explanation!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              question.explanation!,
              style: const TextStyle(color: kGreyColor, fontSize: 13),
            ),
          ],
        ],
      ),
    );
  }
}

final _paperProvider = FutureProvider.autoDispose
    .family<PastQuestionPaperDetail, String>((ref, paperId) {
      return ref
          .watch(learningRepositoryProvider)
          .getPastQuestionPaper(paperId);
    });
