import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme.dart';
import '../../../shared/widgets/error_state_view.dart';
import '../data/exams_models.dart';
import '../data/exams_repository.dart';

/// Fetches an already-created exam by id and shows it read-only via
/// [ExamPreviewScreen] — the "Preview exam" action on the exams list.
class ExamDetailPreviewScreen extends ConsumerWidget {
  final String examId;
  const ExamDetailPreviewScreen({super.key, required this.examId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(examDetailProvider(examId));
    return detail.when(
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (error, _) => Scaffold(
        appBar: AppBar(title: const Text('Preview Exam')),
        body: Center(
          child: ErrorStateView(
            error: error,
            onRetry: () => ref.invalidate(examDetailProvider(examId)),
            fallbackMessage: 'Could not load this exam.',
          ),
        ),
      ),
      data: (exam) => ExamPreviewScreen(draft: exam.toDraft()),
    );
  }
}

/// A teacher-side simulation of the student exam-taking view. In the create
/// flow this is purely client-side (no backend call happens here) — a
/// preview of the draft before it's actually created and sent for review.
/// Also reused read-only (no [onSend]) to preview an already-created exam
/// from the exams list, in which case the footer is just a Close button.
class ExamPreviewScreen extends StatefulWidget {
  final ExamDraft draft;
  final Future<void> Function()? onSend;

  const ExamPreviewScreen({super.key, required this.draft, this.onSend});

  @override
  State<ExamPreviewScreen> createState() => _ExamPreviewScreenState();
}

class _ExamPreviewScreenState extends State<ExamPreviewScreen> {
  int _index = 0;
  bool _sending = false;

  Future<void> _handleSend() async {
    final onSend = widget.onSend;
    if (onSend == null) return;
    setState(() => _sending = true);
    await onSend();
    if (mounted) setState(() => _sending = false);
  }

  @override
  Widget build(BuildContext context) {
    final questions = widget.draft.questions;
    final current = questions[_index];

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => context.pop()),
        title: const Text('Exit Preview'),
        actions: const [Padding(padding: EdgeInsets.only(right: 16), child: Center(child: Text('Preview Mode')))],
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            color: const Color(0xFFEAF2FB),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('${widget.draft.subjectName} — ${widget.draft.className}', style: TextStyle(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.w600)),
                Row(
                  children: [
                    Icon(Icons.access_time, size: 16, color: Theme.of(context).colorScheme.primary),
                    const SizedBox(width: 4),
                    Text(_formatDuration(widget.draft.durationMinutes), style: TextStyle(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.w600)),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text('QUESTION ${_index + 1} OF ${questions.length}', style: TextStyle(color: Theme.of(context).colorScheme.primary, fontSize: 11, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Text(current.question.text, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),
                if (current.question.type == QuestionType.multipleChoice && current.question.options != null)
                  ...current.question.options!.asMap().entries.map((entry) {
                    final letter = String.fromCharCode(65 + entry.key);
                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFE2E8F0))),
                      child: Text('$letter) ${entry.value}'),
                    );
                  }),
                if (current.question.type == QuestionType.trueFalse)
                  ...['True', 'False'].map((opt) => Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFE2E8F0))),
                        child: Text(opt),
                      )),
                if (current.question.type == QuestionType.essay)
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFE2E8F0))),
                    child: const Text('Essay answer area', style: TextStyle(color: kGreyColor)),
                  ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: const BoxDecoration(border: Border(top: BorderSide(color: Color(0xFFE2E8F0)))),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TextButton(
                  onPressed: _index > 0 ? () => setState(() => _index--) : null,
                  child: const Text('Previous'),
                ),
                Text('Q${_index + 1} of ${questions.length}', style: const TextStyle(color: kGreyColor)),
                ElevatedButton(
                  onPressed: _index < questions.length - 1 ? () => setState(() => _index++) : null,
                  child: const Text('Next'),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Text('This is exactly how students will see this exam.', style: TextStyle(color: Theme.of(context).colorScheme.primary, fontSize: 12), textAlign: TextAlign.center),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: widget.onSend == null
                  ? SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(onPressed: () => context.pop(), child: const Text('Close')),
                    )
                  : Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(onPressed: () => context.pop(), child: const Text('Back to Edit')),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: _sending ? null : _handleSend,
                            child: Text(_sending ? 'Sending…' : 'Send for Review'),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatDuration(int minutes) {
    final h = minutes ~/ 60;
    final m = minutes % 60;
    return h > 0 ? '$h:${m.toString().padLeft(2, '0')}:00' : '${m}m';
  }
}
