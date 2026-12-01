import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme.dart';
import '../data/student_academics_models.dart';
import '../data/student_academics_repository.dart';

class ExamQuestionScreen extends ConsumerStatefulWidget {
  final StudentExam exam;
  final ExamAttemptView attempt;
  const ExamQuestionScreen({super.key, required this.exam, required this.attempt});

  @override
  ConsumerState<ExamQuestionScreen> createState() => _ExamQuestionScreenState();
}

class _ExamQuestionScreenState extends ConsumerState<ExamQuestionScreen> {
  int _index = 0;
  final Map<String, String> _answers = {};
  final Set<String> _flagged = {};
  Timer? _timer;
  Duration _remaining = Duration.zero;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _remaining = widget.attempt.endsAt.difference(DateTime.now());
    if (_remaining.isNegative) _remaining = Duration.zero;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      final left = widget.attempt.endsAt.difference(DateTime.now());
      if (left.isNegative) {
        _timer?.cancel();
        _submit(auto: true);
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

  void _selectAnswer(String questionId, String answer) {
    setState(() => _answers[questionId] = answer);
    ref.read(studentAcademicsRepositoryProvider).saveExamAnswer(widget.attempt.attemptId, questionId: questionId, answerText: answer);
  }

  void _toggleFlag(String questionId) {
    setState(() {
      if (_flagged.contains(questionId)) {
        _flagged.remove(questionId);
      } else {
        _flagged.add(questionId);
      }
    });
    ref.read(studentAcademicsRepositoryProvider).saveExamAnswer(widget.attempt.attemptId, questionId: questionId, isFlagged: _flagged.contains(questionId));
  }

  Future<void> _submit({bool auto = false}) async {
    if (_submitting) return;
    setState(() => _submitting = true);
    try {
      final result = await ref.read(studentAcademicsRepositoryProvider).submitExamAttempt(widget.attempt.attemptId, _answers);
      ref.invalidate(myExamsProvider);
      if (mounted) {
        while (context.canPop()) {
          context.pop();
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(auto
              ? 'Time\'s up — your exam was submitted automatically. Score: ${result.score ?? '—'}/${result.totalPossible}'
              : 'Exam submitted. Score: ${result.score ?? '—'}/${result.totalPossible}')),
        );
      }
    } catch (_) {
      if (mounted) {
        setState(() => _submitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not submit your exam. Please try again.')),
        );
      }
    }
  }

  Future<void> _confirmSubmit() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Submit exam?'),
        content: Text('You have answered ${_answers.length} of ${widget.attempt.questions.length} questions.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Keep working')),
          FilledButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Submit')),
        ],
      ),
    );
    if (confirmed == true) _submit();
  }

  @override
  Widget build(BuildContext context) {
    final questions = widget.attempt.questions;
    final question = questions[_index];
    final minutes = _remaining.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = _remaining.inSeconds.remainder(60).toString().padLeft(2, '0');

    return PopScope(
      canPop: false,
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.exam.name, style: const TextStyle(fontSize: 16)),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(999)),
                  child: Text('$minutes:$seconds', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              ),
            ),
          ],
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Text('Question ${_index + 1} of ${questions.length}', style: const TextStyle(color: kGreyColor)),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFFE2E8F0))),
                    child: Text(question.text, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
                  ),
                  const SizedBox(height: 16),
                  if (question.type == 'essay')
                    TextField(
                      maxLines: 6,
                      decoration: const InputDecoration(hintText: 'Type your answer...'),
                      controller: TextEditingController(text: _answers[question.id]),
                      onChanged: (v) => _selectAnswer(question.id, v),
                    )
                  else
                    ...(question.options ?? ['True', 'False']).map((option) {
                      final selected = _answers[question.id] == option;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: InkWell(
                          onTap: () => _selectAnswer(question.id, option),
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                            decoration: BoxDecoration(
                              color: selected ? const Color(0xFFEAF2FB) : Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: selected ? Theme.of(context).colorScheme.primary : const Color(0xFFE2E8F0), width: selected ? 2 : 1),
                            ),
                            child: Row(
                              children: [
                                Icon(selected ? Icons.radio_button_checked : Icons.radio_button_off, color: selected ? Theme.of(context).colorScheme.primary : kGreyColor, size: 20),
                                const SizedBox(width: 12),
                                Expanded(child: Text(option, style: TextStyle(color: selected ? Theme.of(context).colorScheme.primary : Colors.black87, fontWeight: selected ? FontWeight.w600 : FontWeight.normal))),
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
                  TextButton.icon(
                    onPressed: _index == 0 ? null : () => setState(() => _index--),
                    icon: const Icon(Icons.chevron_left),
                    label: const Text('Previous'),
                  ),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: () => _toggleFlag(question.id),
                    icon: Icon(_flagged.contains(question.id) ? Icons.bookmark : Icons.bookmark_outline, size: 18),
                    label: const Text('Flag'),
                  ),
                  const SizedBox(width: 8),
                  if (_index == questions.length - 1)
                    ElevatedButton(
                      onPressed: _submitting ? null : _confirmSubmit,
                      child: _submitting
                          ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : const Text('Submit'),
                    )
                  else
                    ElevatedButton.icon(
                      onPressed: () => setState(() => _index++),
                      icon: const Icon(Icons.chevron_right),
                      label: const Text('Next'),
                    ),
                ],
              ),
            ),
            SizedBox(
              height: 44,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: questions.length,
                separatorBuilder: (_, __) => const SizedBox(width: 6),
                itemBuilder: (context, i) {
                  final isCurrent = i == _index;
                  final isAnswered = _answers.containsKey(questions[i].id);
                  return InkWell(
                    onTap: () => setState(() => _index = i),
                    child: CircleAvatar(
                      radius: 16,
                      backgroundColor: isCurrent ? Theme.of(context).colorScheme.primary : (isAnswered ? const Color(0xFFECFDF5) : const Color(0xFFF1F5F9)),
                      child: Text(
                        '${i + 1}',
                        style: TextStyle(color: isCurrent ? Colors.white : (isAnswered ? const Color(0xFF059669) : kGreyColor), fontWeight: FontWeight.w600, fontSize: 12),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}
