import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes.dart';
import '../../../../app/theme.dart';
import '../data/learning_repository.dart';
import '../data/quiz_models.dart';

class QuizQuestionScreen extends ConsumerStatefulWidget {
  final QuizSession session;
  const QuizQuestionScreen({super.key, required this.session});

  @override
  ConsumerState<QuizQuestionScreen> createState() => _QuizQuestionScreenState();
}

class _QuizQuestionScreenState extends ConsumerState<QuizQuestionScreen> {
  int _index = 0;
  final Map<String, String> _answers = {};
  Timer? _timer;
  Duration _remaining = Duration.zero;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _remaining = Duration(minutes: widget.session.durationMinutes);
    final deadline = widget.session.startedAt.add(
      Duration(minutes: widget.session.durationMinutes),
    );
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      final left = deadline.difference(DateTime.now());
      if (left.isNegative) {
        _timer?.cancel();
        _submit();
        return;
      }
      if (mounted) setState(() => _remaining = left);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting) return;
    setState(() => _submitting = true);
    try {
      final result = await ref
          .read(learningRepositoryProvider)
          .submitQuiz(
            subjectTag: widget.session.subjectTag,
            questionIds: widget.session.questions.map((q) => q.id).toList(),
            answers: _answers,
            startedAt: widget.session.startedAt,
          );
      if (mounted) {
        context.pushReplacement(
          Routes.studentQuizResult,
          extra: {'result': result, 'subjectTag': widget.session.subjectTag},
        );
      }
    } catch (_) {
      if (mounted) {
        setState(() => _submitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not submit your quiz. Please try again.'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final questions = widget.session.questions;
    final question = questions[_index];
    final progress = (_index + 1) / questions.length;
    final minutes = _remaining.inMinutes
        .remainder(60)
        .toString()
        .padLeft(2, '0');
    final seconds = _remaining.inSeconds
        .remainder(60)
        .toString()
        .padLeft(2, '0');

    return PopScope(
      canPop: false,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            widget.session.subjectTag,
            style: const TextStyle(fontSize: 16),
          ),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.red,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '$minutes:$seconds',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Question ${_index + 1} of ${questions.length}',
                    style: const TextStyle(color: kGreyColor),
                  ),
                  Text(
                    '${(progress * 100).round()}%',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: LinearProgressIndicator(
                value: progress,
                backgroundColor: const Color(0xFFF1F5F9),
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Text(
                      question.text,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  ...question.options.map((option) {
                    final selected = _answers[question.id] == option;
                    final letter = String.fromCharCode(
                      65 + question.options.indexOf(option),
                    );
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: InkWell(
                        onTap: () =>
                            setState(() => _answers[question.id] = option),
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          decoration: BoxDecoration(
                            color: selected
                                ? const Color(0xFFEAF2FB)
                                : Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: selected
                                  ? Theme.of(context).colorScheme.primary
                                  : const Color(0xFFE2E8F0),
                              width: selected ? 2 : 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 12,
                                backgroundColor: selected
                                    ? Theme.of(context).colorScheme.primary
                                    : const Color(0xFFF1F5F9),
                                child: Text(
                                  letter,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: selected ? Colors.white : kGreyColor,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  option,
                                  style: TextStyle(
                                    color: selected
                                        ? Theme.of(context).colorScheme.primary
                                        : Colors.black87,
                                    fontWeight: selected
                                        ? FontWeight.w600
                                        : FontWeight.normal,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _index == 0
                          ? null
                          : () => setState(() => _index--),
                      child: const Text('Previous'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _submitting
                          ? null
                          : (_index == questions.length - 1
                                ? _submit
                                : () => setState(() => _index++)),
                      child: _submitting
                          ? const SizedBox(
                              height: 18,
                              width: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              _index == questions.length - 1
                                  ? 'Submit'
                                  : 'Next',
                            ),
                    ),
                  ),
                ],
              ),
            ),
            const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: Text(
                '⏱ Quiz will auto-submit when time is up',
                style: TextStyle(color: kGreyColor, fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
