import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme.dart';
import '../../../shared/widgets/app_header_bar.dart';
import '../../../shared/widgets/feedback_chips.dart';
import '../data/exams_models.dart';
import '../data/exams_repository.dart';

/// Grades every ungraded essay answer this student submitted for an exam,
/// one score box per question, saved together — mirrors the mockup's
/// "Grade Submission" screen (Question 1/2/3, one Save Grade button).
class GradeEssayScreen extends ConsumerStatefulWidget {
  final String examId;
  final String studentName;
  final String admissionNumber;
  final double? totalScore;
  final int totalPossible;
  final List<UngradedEssayAnswer> answers;

  const GradeEssayScreen({
    super.key,
    required this.examId,
    required this.studentName,
    required this.admissionNumber,
    required this.totalScore,
    required this.totalPossible,
    required this.answers,
  });

  @override
  ConsumerState<GradeEssayScreen> createState() => _GradeEssayScreenState();
}

class _GradeEssayScreenState extends ConsumerState<GradeEssayScreen> {
  late final Map<String, TextEditingController> _scoreControllers = {
    for (final a in widget.answers) a.id: TextEditingController(),
  };
  late final TextEditingController _feedbackController = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    for (final c in _scoreControllers.values) {
      c.dispose();
    }
    _feedbackController.dispose();
    super.dispose();
  }

  Future<void> _saveAll() async {
    setState(() => _saving = true);
    try {
      final repo = ref.read(examsRepositoryProvider);
      for (final answer in widget.answers) {
        final raw = _scoreControllers[answer.id]!.text;
        if (raw.isEmpty) continue;
        final marks = int.tryParse(raw);
        if (marks == null) continue;
        await repo.gradeEssayAnswer(
          answer.id,
          marksAwarded: marks.clamp(0, answer.maxMarks),
          comment: _feedbackController.text.trim().isEmpty ? null : _feedbackController.text.trim(),
        );
      }
      ref.invalidate(examAttemptsProvider(widget.examId));
      ref.invalidate(ungradedEssaysProvider(widget.examId));
      if (mounted) context.pop();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not save these grades. Please try again.')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppHeaderBar(title: 'Grade Submission', subtitle: null),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFFE2E8F0))),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(widget.studentName, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                    Text(widget.admissionNumber, style: const TextStyle(color: kGreyColor, fontSize: 12)),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(color: const Color(0xFFEAF2FB), borderRadius: BorderRadius.circular(999)),
                  child: Text(
                    '${widget.totalScore?.toStringAsFixed(0) ?? 0} / ${widget.totalPossible}',
                    style: TextStyle(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (widget.answers.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Center(child: Text('No essay answers awaiting grading for this student.', style: TextStyle(color: kGreyColor))),
            )
          else ...[
            const Text('EVALUATION', style: TextStyle(color: kGreyColor, fontSize: 11, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            ...widget.answers.asMap().entries.map((entry) {
              final index = entry.key;
              final answer = entry.value;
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
                        Text('Question ${index + 1}', style: const TextStyle(fontWeight: FontWeight.w700)),
                        Text('Max: ${answer.maxMarks} Marks', style: const TextStyle(color: kGreyColor, fontSize: 12)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(answer.questionText, style: const TextStyle(fontSize: 13)),
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(color: const Color(0xFFF8FAFC), borderRadius: BorderRadius.circular(10)),
                      child: Text(answer.answerText, style: const TextStyle(fontSize: 13)),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Text('Score:', style: TextStyle(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.w600)),
                        const SizedBox(width: 8),
                        SizedBox(
                          width: 70,
                          child: TextField(
                            controller: _scoreControllers[answer.id],
                            keyboardType: TextInputType.number,
                            textAlign: TextAlign.center,
                            decoration: InputDecoration(isDense: true, hintText: '0 / ${answer.maxMarks}'),
                          ),
                        ),
                        Text(' / ${answer.maxMarks}', style: const TextStyle(color: kGreyColor)),
                      ],
                    ),
                  ],
                ),
              );
            }),
            const SizedBox(height: 8),
            const Text('Feedback to student (Optional)', style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            TextField(controller: _feedbackController, maxLines: 3, decoration: const InputDecoration(hintText: 'Type a message here')),
            const SizedBox(height: 10),
            FeedbackChips(onSelect: (label) => setState(() => _feedbackController.text = label)),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _saving ? null : _saveAll,
              child: Text(_saving ? 'Saving…' : 'Save Grade'),
            ),
          ],
        ],
      ),
    );
  }
}
