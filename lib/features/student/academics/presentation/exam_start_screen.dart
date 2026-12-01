import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../app/routes.dart';
import '../../../../app/theme.dart';
import '../../../../shared/widgets/app_header_bar.dart';
import '../data/student_academics_models.dart';
import '../data/student_academics_repository.dart';

class ExamStartScreen extends ConsumerStatefulWidget {
  final StudentExam exam;
  const ExamStartScreen({super.key, required this.exam});

  @override
  ConsumerState<ExamStartScreen> createState() => _ExamStartScreenState();
}

class _ExamStartScreenState extends ConsumerState<ExamStartScreen> {
  bool _starting = false;

  Future<void> _start() async {
    setState(() => _starting = true);
    try {
      final attempt = await ref.read(studentAcademicsRepositoryProvider).startExamAttempt(widget.exam.id);
      if (mounted) {
        context.pushReplacement(Routes.studentExamQuestion, extra: {'exam': widget.exam, 'attempt': attempt});
      }
    } catch (_) {
      if (mounted) {
        setState(() => _starting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not start this exam. Please try again.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final exam = widget.exam;
    return Scaffold(
      appBar: const AppHeaderBar(title: 'Exam'),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: const Color(0xFF0F172A), borderRadius: BorderRadius.circular(16)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: const Color(0xFF7C3AED), borderRadius: BorderRadius.circular(999)),
                  child: const Text('EXAM', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                ),
                const SizedBox(height: 10),
                Text(exam.name, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 2),
                Text('${exam.subjectName} · Due ${DateFormat('MMM d').format(exam.endTime)}', style: const TextStyle(color: Colors.white70, fontSize: 13)),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: _StatBox(value: '${exam.totalMarks}', label: 'Marks')),
              const SizedBox(width: 10),
              Expanded(child: _StatBox(value: '${exam.durationMinutes}', label: 'Duration (mins)')),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFFE2E8F0))),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Exam Rules', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                SizedBox(height: 10),
                _RuleItem(1, "The timer starts as soon as you click 'Start Exam' and cannot be paused."),
                _RuleItem(2, 'You can navigate between questions freely and change your answers.'),
                _RuleItem(3, 'Unanswered questions will be marked as incorrect upon submission.'),
                _RuleItem(4, 'Ensure a stable internet connection before starting.'),
              ],
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _starting ? null : _start,
              child: _starting
                  ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Text('Start Exam Now'),
            ),
          ),
          const SizedBox(height: 8),
          Center(
            child: TextButton(onPressed: () => context.pop(), child: const Text('Cancel')),
          ),
        ],
      ),
    );
  }
}

class _StatBox extends StatelessWidget {
  final String value;
  final String label;
  const _StatBox({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFFE2E8F0))),
      child: Column(
        children: [
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 22)),
          Text(label, style: const TextStyle(color: kGreyColor, fontSize: 11)),
        ],
      ),
    );
  }
}

class _RuleItem extends StatelessWidget {
  final int number;
  final String text;
  const _RuleItem(this.number, this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$number. ', style: const TextStyle(fontWeight: FontWeight.w600)),
          Expanded(child: Text(text, style: const TextStyle(color: kGreyColor, fontSize: 13))),
        ],
      ),
    );
  }
}
