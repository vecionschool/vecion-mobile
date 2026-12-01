import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../shared/widgets/app_header_bar.dart';
import '../../../shared/widgets/error_state_view.dart';
import '../../classes/data/classes_models.dart';
import '../../classes/data/classes_repository.dart';
import '../data/exams_models.dart';
import '../data/exams_repository.dart';

/// Standalone question-bank management — browse/add/edit/delete reusable
/// questions per subject, separate from picking questions while building an
/// exam (`create_exam_screen.dart`'s `_QuestionsStep`, which reuses the same
/// [questionsProvider]/[QuestionBankItem]).
class QuestionBankScreen extends ConsumerStatefulWidget {
  const QuestionBankScreen({super.key});

  @override
  ConsumerState<QuestionBankScreen> createState() => _QuestionBankScreenState();
}

class _QuestionBankScreenState extends ConsumerState<QuestionBankScreen> {
  TeacherAssignment? _subject;
  String _search = '';
  QuestionDifficulty? _difficulty;

  Future<void> _openForm({QuestionBankItem? existing}) async {
    final subject = _subject;
    if (subject == null) return;
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (sheetContext) => _QuestionFormSheet(subjectId: subject.subjectId, existing: existing),
    );
    if (saved == true) {
      ref.invalidate(questionsProvider(subject.subjectId));
    }
  }

  Future<void> _delete(QuestionBankItem question) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete question?'),
        content: const Text('This removes it from the question bank. Exams it\'s already part of are unaffected.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await ref.read(examsRepositoryProvider).deleteQuestion(question.id);
      if (mounted && _subject != null) ref.invalidate(questionsProvider(_subject!.subjectId));
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not delete this question.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final assignments = ref.watch(myAssignmentsProvider);

    return Scaffold(
      appBar: const AppHeaderBar(title: 'Question Bank', subtitle: 'Manage your reusable exam questions'),
      body: assignments.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
          child: ErrorStateView(
            error: error,
            onRetry: () => ref.invalidate(myAssignmentsProvider),
            fallbackMessage: 'Could not load your subjects.',
          ),
        ),
        data: (list) {
          final unique = <String, TeacherAssignment>{};
          for (final a in list) {
            unique[a.subjectId] = a;
          }
          final subjects = unique.values.toList();
          _subject ??= subjects.isNotEmpty ? subjects.first : null;

          if (_subject == null) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text('You have no assigned subjects yet.', style: TextStyle(color: kGreyColor)),
              ),
            );
          }

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: DropdownButtonFormField<TeacherAssignment>(
                  initialValue: subjects.contains(_subject) ? _subject : subjects.first,
                  decoration: const InputDecoration(labelText: 'Subject', isDense: true),
                  items: subjects
                      .map((a) => DropdownMenuItem(value: a, child: Text('${a.subjectName} · ${a.className}')))
                      .toList(),
                  onChanged: (v) => setState(() => _subject = v),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: TextField(
                  onChanged: (v) => setState(() => _search = v),
                  decoration: const InputDecoration(hintText: 'Search questions…', prefixIcon: Icon(Icons.search)),
                ),
              ),
              SizedBox(
                height: 40,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    _difficultyChip(null, 'All'),
                    const SizedBox(width: 8),
                    _difficultyChip(QuestionDifficulty.easy, 'Easy'),
                    const SizedBox(width: 8),
                    _difficultyChip(QuestionDifficulty.medium, 'Medium'),
                    const SizedBox(width: 8),
                    _difficultyChip(QuestionDifficulty.hard, 'Hard'),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: Consumer(
                  builder: (context, ref, _) {
                    final questions = ref.watch(questionsProvider(_subject!.subjectId));
                    return questions.when(
                      loading: () => const Center(child: CircularProgressIndicator()),
                      error: (error, _) => Center(
                        child: ErrorStateView(
                          error: error,
                          onRetry: () => ref.invalidate(questionsProvider(_subject!.subjectId)),
                          fallbackMessage: 'Could not load the question bank.',
                        ),
                      ),
                      data: (items) {
                        final filtered = items.where((q) {
                          if (_difficulty != null && q.difficulty != _difficulty) return false;
                          if (_search.trim().isNotEmpty && !q.text.toLowerCase().contains(_search.trim().toLowerCase())) {
                            return false;
                          }
                          return true;
                        }).toList();
                        if (filtered.isEmpty) {
                          return const Center(
                            child: Padding(
                              padding: EdgeInsets.all(24),
                              child: Text('No questions yet for this subject.', style: TextStyle(color: kGreyColor)),
                            ),
                          );
                        }
                        return ListView(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 90),
                          children: [
                            Text('${items.length} questions', style: const TextStyle(color: kGreyColor, fontSize: 12)),
                            const SizedBox(height: 8),
                            ...filtered.map(
                              (q) => _QuestionBankTile(
                                question: q,
                                onEdit: () => _openForm(existing: q),
                                onDelete: () => _delete(q),
                              ),
                            ),
                          ],
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add),
        label: const Text('Add Question'),
      ),
    );
  }

  Widget _difficultyChip(QuestionDifficulty? value, String label) {
    final selected = _difficulty == value;
    return ChoiceChip(label: Text(label), selected: selected, onSelected: (_) => setState(() => _difficulty = value));
  }
}

class _QuestionBankTile extends StatelessWidget {
  final QuestionBankItem question;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  const _QuestionBankTile({required this.question, required this.onEdit, required this.onDelete});

  Color get _difficultyColor => switch (question.difficulty) {
        QuestionDifficulty.easy => const Color(0xFF059669),
        QuestionDifficulty.medium => const Color(0xFFD97706),
        QuestionDifficulty.hard => const Color(0xFFDC2626),
      };

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onEdit,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(question.text, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      if (question.topic != null) _tag(question.topic!, const Color(0xFFF1F5F9), Colors.black87),
                      _tag(question.difficulty.name, _difficultyColor.withValues(alpha: 0.12), _difficultyColor),
                      _tag('${question.marks} marks', const Color(0xFFF1F5F9), Colors.black87),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Used in ${question.usedInExamsCount} exam${question.usedInExamsCount == 1 ? '' : 's'}',
                    style: const TextStyle(color: kGreyColor, fontSize: 11),
                  ),
                ],
              ),
            ),
            PopupMenuButton<String>(
              onSelected: (v) => v == 'edit' ? onEdit() : onDelete(),
              itemBuilder: (context) => const [
                PopupMenuItem(value: 'edit', child: Text('Edit')),
                PopupMenuItem(value: 'delete', child: Text('Delete', style: TextStyle(color: Colors.red))),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _tag(String label, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
      child: Text(label, style: TextStyle(color: fg, fontSize: 10, fontWeight: FontWeight.w600)),
    );
  }
}

class _QuestionFormSheet extends ConsumerStatefulWidget {
  final String subjectId;
  final QuestionBankItem? existing;
  const _QuestionFormSheet({required this.subjectId, this.existing});

  @override
  ConsumerState<_QuestionFormSheet> createState() => _QuestionFormSheetState();
}

class _QuestionFormSheetState extends ConsumerState<_QuestionFormSheet> {
  late final _textController = TextEditingController(text: widget.existing?.text);
  late final _marksController = TextEditingController(text: '${widget.existing?.marks ?? 5}');
  late final _topicController = TextEditingController(text: widget.existing?.topic ?? '');
  late QuestionType _type = widget.existing?.type ?? QuestionType.multipleChoice;
  late QuestionDifficulty _difficulty = widget.existing?.difficulty ?? QuestionDifficulty.medium;
  late final List<TextEditingController> _optionControllers = List.generate(
    4,
    (i) => TextEditingController(text: (widget.existing?.options ?? const []).length > i ? widget.existing!.options![i] : ''),
  );
  String? _correctAnswer;
  bool _saving = false;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    _correctAnswer = widget.existing?.correctAnswer;
  }

  @override
  void dispose() {
    _textController.dispose();
    _marksController.dispose();
    _topicController.dispose();
    for (final c in _optionControllers) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (_textController.text.trim().isEmpty) return;
    setState(() => _saving = true);
    try {
      final options = _type == QuestionType.multipleChoice
          ? _optionControllers.map((c) => c.text.trim()).where((o) => o.isNotEmpty).toList()
          : null;
      final repo = ref.read(examsRepositoryProvider);
      if (_isEditing) {
        await repo.updateQuestion(
          questionId: widget.existing!.id,
          subjectId: widget.subjectId,
          type: _type,
          text: _textController.text.trim(),
          options: options,
          correctAnswer: _correctAnswer,
          marks: int.tryParse(_marksController.text) ?? 1,
          difficulty: _difficulty,
          topic: _topicController.text.trim(),
        );
      } else {
        await repo.createQuestion(
          subjectId: widget.subjectId,
          type: _type,
          text: _textController.text.trim(),
          options: options,
          correctAnswer: _correctAnswer,
          marks: int.tryParse(_marksController.text) ?? 1,
          difficulty: _difficulty,
          topic: _topicController.text.trim(),
        );
      }
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not save this question.')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_isEditing ? 'Edit Question' : 'New Question', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            SegmentedButton<QuestionType>(
              segments: const [
                ButtonSegment(value: QuestionType.multipleChoice, label: Text('MCQ')),
                ButtonSegment(value: QuestionType.trueFalse, label: Text('True/False')),
                ButtonSegment(value: QuestionType.essay, label: Text('Essay')),
              ],
              selected: {_type},
              onSelectionChanged: (s) => setState(() {
                _type = s.first;
                _correctAnswer = null;
              }),
            ),
            const SizedBox(height: 12),
            TextField(controller: _textController, maxLines: 2, decoration: const InputDecoration(hintText: 'Question text')),
            const SizedBox(height: 12),
            if (_type == QuestionType.multipleChoice)
              RadioGroup<String>(
                groupValue: _correctAnswer,
                onChanged: (v) => setState(() => _correctAnswer = v),
                child: Column(
                  children: [
                    for (var i = 0; i < 4; i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          children: [
                            Radio<String>(value: _optionControllers[i].text),
                            Expanded(
                              child: TextField(
                                controller: _optionControllers[i],
                                decoration: InputDecoration(hintText: 'Option ${i + 1}'),
                                onChanged: (_) => setState(() {}),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            if (_type == QuestionType.trueFalse)
              RadioGroup<String>(
                groupValue: _correctAnswer,
                onChanged: (v) => setState(() => _correctAnswer = v),
                child: const Row(
                  children: [
                    Expanded(child: RadioListTile<String>(value: 'true', title: Text('True'))),
                    Expanded(child: RadioListTile<String>(value: 'false', title: Text('False'))),
                  ],
                ),
              ),
            const SizedBox(height: 8),
            DropdownButtonFormField<QuestionDifficulty>(
              initialValue: _difficulty,
              decoration: const InputDecoration(labelText: 'Difficulty'),
              items: QuestionDifficulty.values
                  .map((d) => DropdownMenuItem(value: d, child: Text(d.name)))
                  .toList(),
              onChanged: (v) => setState(() => _difficulty = v ?? _difficulty),
            ),
            const SizedBox(height: 8),
            TextField(controller: _topicController, decoration: const InputDecoration(labelText: 'Topic (optional)')),
            const SizedBox(height: 8),
            TextField(
              controller: _marksController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Default marks'),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _saving ? null : _save,
                child: Text(_saving ? 'Saving…' : (_isEditing ? 'Save Changes' : 'Add Question')),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
