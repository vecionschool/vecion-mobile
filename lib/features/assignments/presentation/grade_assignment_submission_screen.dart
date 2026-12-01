import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme.dart';
import '../../../shared/widgets/app_header_bar.dart';
import '../../../shared/widgets/feedback_chips.dart';
import '../data/assignments_repository.dart';

class GradeAssignmentSubmissionScreen extends ConsumerStatefulWidget {
  final String assignmentId;
  final String submissionId;
  final String studentName;
  final String admissionNumber;
  final int maxScore;
  final double? existingScore;
  final String? existingFeedback;

  const GradeAssignmentSubmissionScreen({
    super.key,
    required this.assignmentId,
    required this.submissionId,
    required this.studentName,
    required this.admissionNumber,
    required this.maxScore,
    this.existingScore,
    this.existingFeedback,
  });

  @override
  ConsumerState<GradeAssignmentSubmissionScreen> createState() => _GradeAssignmentSubmissionScreenState();
}

class _GradeAssignmentSubmissionScreenState extends ConsumerState<GradeAssignmentSubmissionScreen> {
  late final _scoreController = TextEditingController(text: widget.existingScore?.toStringAsFixed(0) ?? '');
  late final _feedbackController = TextEditingController(text: widget.existingFeedback ?? '');
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _scoreController.dispose();
    _feedbackController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final score = double.tryParse(_scoreController.text);
    if (score == null || score < 0 || score > widget.maxScore) {
      setState(() => _error = 'Enter a score between 0 and ${widget.maxScore}.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref.read(assignmentsRepositoryProvider).gradeSubmission(
            widget.submissionId,
            score: score,
            feedback: _feedbackController.text.trim(),
          );
      ref.invalidate(assignmentRosterProvider(widget.assignmentId));
      if (mounted) context.pop();
    } catch (e) {
      setState(() => _error = 'Could not save this grade. Please try again.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppHeaderBar(title: widget.studentName, subtitle: widget.admissionNumber),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Score / ${widget.maxScore}', style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          TextField(
            controller: _scoreController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            decoration: InputDecoration(hintText: '0 - ${widget.maxScore}'),
          ),
          const SizedBox(height: 20),
          const Text('Feedback to student (Optional)', style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          TextField(
            controller: _feedbackController,
            maxLines: 5,
            decoration: const InputDecoration(hintText: 'Type a message here'),
          ),
          const SizedBox(height: 10),
          FeedbackChips(onSelect: (label) => setState(() => _feedbackController.text = label)),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!, style: const TextStyle(color: Colors.red)),
          ],
          const SizedBox(height: 8),
          Center(
            child: Text(
              _scoreController.text.isEmpty ? 'Enter a score to save this grade' : ' ',
              style: const TextStyle(color: kGreyColor, fontSize: 12),
            ),
          ),
          const SizedBox(height: 8),
          ElevatedButton(
            onPressed: _saving ? null : _save,
            child: Text(_saving ? 'Saving…' : 'Save Grade'),
          ),
        ],
      ),
    );
  }
}
