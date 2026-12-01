import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../app/theme.dart';
import '../../../core/sessions/sessions_repository.dart';
import '../../../shared/widgets/error_state_view.dart';
import '../../classes/data/classes_models.dart';
import '../../classes/data/classes_repository.dart';
import '../data/exams_models.dart';
import '../data/exams_repository.dart';

enum _Step { details, questions, marks }

class CreateExamScreen extends ConsumerStatefulWidget {
  /// When set, this screen edits an already-created exam (PATCH) instead of
  /// creating a new one — reached via "Edit exam" on the exams list.
  final ExamDetail? existingExam;
  const CreateExamScreen({super.key, this.existingExam});

  @override
  ConsumerState<CreateExamScreen> createState() => _CreateExamScreenState();
}

class _CreateExamScreenState extends ConsumerState<CreateExamScreen> {
  _Step _step = _Step.details;

  late final _nameController = TextEditingController(text: widget.existingExam?.name);
  late final _durationController = TextEditingController(text: '${widget.existingExam?.durationMinutes ?? 60}');
  late final _instructionsController = TextEditingController(text: widget.existingExam?.instructions ?? '');
  TeacherAssignment? _classSubject;
  DateTime? _startDate;
  TimeOfDay? _startTime;
  DateTime? _endDate;
  TimeOfDay? _endTime;

  late final List<ExamQuestionSelection> _selected = [...?widget.existingExam?.questions];
  bool _submitting = false;

  bool get _isEditing => widget.existingExam != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingExam;
    if (existing != null) {
      _startDate = existing.startTime;
      _startTime = TimeOfDay.fromDateTime(existing.startTime);
      _endDate = existing.endTime;
      _endTime = TimeOfDay.fromDateTime(existing.endTime);
      _resolveClassSubject(existing.classId, existing.subjectId);
    }
  }

  /// The dropdown needs the actual [TeacherAssignment] instance from the
  /// loaded list (not a lookalike we construct ourselves) to show as
  /// selected, since it compares by object identity.
  Future<void> _resolveClassSubject(String classId, String subjectId) async {
    final assignments = await ref.read(myAssignmentsProvider.future);
    final match = assignments.where((a) => a.classId == classId && a.subjectId == subjectId);
    if (match.isNotEmpty && mounted) {
      setState(() => _classSubject = match.first);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _durationController.dispose();
    _instructionsController.dispose();
    super.dispose();
  }

  DateTime? get _startDateTime => (_startDate != null && _startTime != null)
      ? DateTime(_startDate!.year, _startDate!.month, _startDate!.day, _startTime!.hour, _startTime!.minute)
      : null;

  DateTime? get _endDateTime => (_endDate != null && _endTime != null)
      ? DateTime(_endDate!.year, _endDate!.month, _endDate!.day, _endTime!.hour, _endTime!.minute)
      : null;

  ExamDraft _buildDraft(CurrentTerm term) {
    return ExamDraft(
      name: _nameController.text.trim(),
      classId: _classSubject!.classId,
      className: _classSubject!.className,
      subjectId: _classSubject!.subjectId,
      subjectName: _classSubject!.subjectName,
      durationMinutes: int.tryParse(_durationController.text) ?? 60,
      startTime: _startDateTime!,
      endTime: _endDateTime!,
      instructions: _instructionsController.text.trim().isEmpty ? null : _instructionsController.text.trim(),
      targetStudentIds: null,
      questions: _selected,
      academicSession: term.sessionLabel ?? '',
      term: term.termName ?? '',
    );
  }

  void _goToQuestions() {
    if (_nameController.text.trim().isEmpty ||
        _classSubject == null ||
        _startDateTime == null ||
        _endDateTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Fill in the exam title, subject, and start/end date & time.')),
      );
      return;
    }
    if (!_endDateTime!.isAfter(_startDateTime!)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('End time must be after start time.')),
      );
      return;
    }
    setState(() => _step = _Step.questions);
  }

  Future<void> _createAndSendForReview() async {
    setState(() => _submitting = true);
    try {
      final repo = ref.read(examsRepositoryProvider);
      final term = await ref.read(currentTermProvider.future);
      final examId = await repo.createExam(_buildDraft(term));
      await repo.sendForReview(examId);
      ref.invalidate(myExamsListProvider);
      if (mounted) context.pushReplacement(Routes.examSentForReview, extra: {'examName': _nameController.text.trim()});
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not create this exam. Please try again.')),
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _saveEdit() async {
    setState(() => _submitting = true);
    try {
      final repo = ref.read(examsRepositoryProvider);
      final term = await ref.read(currentTermProvider.future);
      await repo.updateExam(widget.existingExam!.id, _buildDraft(term));
      ref.invalidate(myExamsListProvider);
      ref.invalidate(examDetailProvider(widget.existingExam!.id));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Exam updated.')));
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not save these changes. Please try again.')),
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _showPreviewSheet() {
    if (_isEditing) {
      _saveEdit();
      return;
    }
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Preview before submitting?', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                const Text('Review the exam layout, questions, and scoring before sharing it with students.', style: TextStyle(color: kGreyColor, fontSize: 13)),
                const SizedBox(height: 16),
                ListTile(
                  leading: Icon(Icons.school_outlined, color: Theme.of(sheetContext).colorScheme.primary),
                  title: const Text('Preview Exam'),
                  subtitle: const Text('Review the exam layout, questions, and scoring before sharing it with students.'),
                  onTap: () async {
                    Navigator.pop(sheetContext);
                    final term = await ref.read(currentTermProvider.future);
                    if (!mounted) return;
                    context.push(
                      Routes.examPreview,
                      extra: {'draft': _buildDraft(term), 'onSend': _createAndSendForReview},
                    );
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.visibility_off_outlined, color: kGreyColor),
                  title: const Text('Skip & Send for Review'),
                  subtitle: const Text('Send directly to proprietor and fast-track the approval process.'),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _createAndSendForReview();
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Exam' : 'Create Exam'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(36),
          child: Container(
            width: double.infinity,
            color: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Text(
              'Step ${_step.index + 1} of 3 — ${switch (_step) {
                _Step.details => 'Exam Details',
                _Step.questions => 'Questions',
                _Step.marks => 'Assign Marks',
              }}',
              style: TextStyle(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.w600, fontSize: 13),
            ),
          ),
        ),
      ),
      body: switch (_step) {
        _Step.details => _DetailsStep(
            nameController: _nameController,
            durationController: _durationController,
            instructionsController: _instructionsController,
            classSubject: _classSubject,
            onClassSubjectChanged: (v) => setState(() => _classSubject = v),
            startDate: _startDate,
            startTime: _startTime,
            endDate: _endDate,
            endTime: _endTime,
            onPickStartDate: (d) => setState(() => _startDate = d),
            onPickStartTime: (t) => setState(() => _startTime = t),
            onPickEndDate: (d) => setState(() => _endDate = d),
            onPickEndTime: (t) => setState(() => _endTime = t),
            onNext: _goToQuestions,
          ),
        _Step.questions => _QuestionsStep(
            subjectId: _classSubject?.subjectId,
            selected: _selected,
            onDone: () => setState(() => _step = _Step.marks),
          ),
        _Step.marks => _MarksStep(
            selected: _selected,
            onMarksChanged: (index, marks) => setState(() => _selected[index] = _selected[index].copyWith(marks: marks)),
            onDone: _submitting ? null : _showPreviewSheet,
            doneLabel: _isEditing ? (_submitting ? 'Saving…' : 'Save Changes') : 'Done',
          ),
      },
    );
  }
}

class _DetailsStep extends ConsumerWidget {
  final TextEditingController nameController;
  final TextEditingController durationController;
  final TextEditingController instructionsController;
  final TeacherAssignment? classSubject;
  final ValueChanged<TeacherAssignment?> onClassSubjectChanged;
  final DateTime? startDate;
  final TimeOfDay? startTime;
  final DateTime? endDate;
  final TimeOfDay? endTime;
  final ValueChanged<DateTime> onPickStartDate;
  final ValueChanged<TimeOfDay> onPickStartTime;
  final ValueChanged<DateTime> onPickEndDate;
  final ValueChanged<TimeOfDay> onPickEndTime;
  final VoidCallback onNext;

  const _DetailsStep({
    required this.nameController,
    required this.durationController,
    required this.instructionsController,
    required this.classSubject,
    required this.onClassSubjectChanged,
    required this.startDate,
    required this.startTime,
    required this.endDate,
    required this.endTime,
    required this.onPickStartDate,
    required this.onPickStartTime,
    required this.onPickEndDate,
    required this.onPickEndTime,
    required this.onNext,
  });

  Future<void> _pickDate(BuildContext context, ValueChanged<DateTime> onPicked) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) onPicked(picked);
  }

  Future<void> _pickTime(BuildContext context, ValueChanged<TimeOfDay> onPicked) async {
    final picked = await showTimePicker(context: context, initialTime: TimeOfDay.now());
    if (picked != null) onPicked(picked);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final assignments = ref.watch(myAssignmentsProvider);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text('Exam Title', style: TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        TextField(controller: nameController, decoration: const InputDecoration(hintText: 'e.g. JSS2 Mid-Term Mathematics')),
        const SizedBox(height: 16),
        const Text('Class & Subject', style: TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        assignments.when(
          loading: () => const LinearProgressIndicator(),
          error: (error, _) => ErrorStateView(
            error: error,
            onRetry: () => ref.invalidate(myAssignmentsProvider),
            fallbackMessage: 'Could not load your classes.',
          ),
          data: (list) {
            final unique = <String, TeacherAssignment>{};
            for (final a in list) {
              unique['${a.classId}:${a.subjectId}'] = a;
            }
            return DropdownButtonFormField<TeacherAssignment>(
              initialValue: classSubject,
              hint: const Text('Select class & subject'),
              isExpanded: true,
              items: unique.values.map((a) => DropdownMenuItem(value: a, child: Text('${a.className} — ${a.subjectName}'))).toList(),
              onChanged: onClassSubjectChanged,
            );
          },
        ),
        const SizedBox(height: 16),
        const Text('Duration (minutes)', style: TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        TextField(controller: durationController, keyboardType: TextInputType.number),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Start Date', style: TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 6),
                  _field(startDate == null ? 'Select' : '${startDate!.year}-${startDate!.month.toString().padLeft(2, '0')}-${startDate!.day.toString().padLeft(2, '0')}', () => _pickDate(context, onPickStartDate)),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Start Time', style: TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 6),
                  _field(startTime == null ? 'Select' : startTime!.format(context), () => _pickTime(context, onPickStartTime)),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('End Date', style: TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 6),
                  _field(endDate == null ? 'Select' : '${endDate!.year}-${endDate!.month.toString().padLeft(2, '0')}-${endDate!.day.toString().padLeft(2, '0')}', () => _pickDate(context, onPickEndDate)),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('End Time', style: TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 6),
                  _field(endTime == null ? 'Select' : endTime!.format(context), () => _pickTime(context, onPickEndTime)),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        const Text('Instructions (optional)', style: TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        TextField(controller: instructionsController, maxLines: 3),
        const SizedBox(height: 24),
        ElevatedButton(onPressed: onNext, child: const Text('Next: Add Questions')),
      ],
    );
  }

  Widget _field(String label, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(color: const Color(0xFFF8FAFC), borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFE2E8F0))),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: const TextStyle(fontSize: 13)),
            const Icon(Icons.calendar_today_outlined, size: 15, color: kGreyColor),
          ],
        ),
      ),
    );
  }
}

class _QuestionsStep extends ConsumerStatefulWidget {
  final String? subjectId;
  final List<ExamQuestionSelection> selected;
  final VoidCallback onDone;

  const _QuestionsStep({required this.subjectId, required this.selected, required this.onDone});

  @override
  ConsumerState<_QuestionsStep> createState() => _QuestionsStepState();
}

class _QuestionsStepState extends ConsumerState<_QuestionsStep> {
  String _search = '';
  QuestionDifficulty? _difficulty;

  bool _isSelected(String questionId) => widget.selected.any((s) => s.question.id == questionId);

  void _toggle(QuestionBankItem question) {
    setState(() {
      final index = widget.selected.indexWhere((s) => s.question.id == question.id);
      if (index >= 0) {
        widget.selected.removeAt(index);
      } else {
        widget.selected.add(ExamQuestionSelection(question: question, marks: question.marks));
      }
    });
  }

  Future<void> _openNewQuestionSheet() async {
    if (widget.subjectId == null) return;
    final created = await showModalBottomSheet<QuestionBankItem>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (sheetContext) => _NewQuestionSheet(subjectId: widget.subjectId!),
    );
    if (created != null) {
      setState(() => widget.selected.add(ExamQuestionSelection(question: created, marks: created.marks)));
      ref.invalidate(questionsProvider(widget.subjectId!));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.subjectId == null) {
      return const Center(child: Padding(padding: EdgeInsets.all(32), child: Text('Select a class & subject first.', style: TextStyle(color: kGreyColor))));
    }
    final questions = ref.watch(questionsProvider(widget.subjectId!));

    return Column(
      children: [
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
              _difficultyChip(null, 'All Topics'),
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
          child: questions.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) => Center(
              child: ErrorStateView(
                error: error,
                onRetry: () => ref.invalidate(questionsProvider(widget.subjectId!)),
                fallbackMessage: 'Could not load the question bank.',
              ),
            ),
            data: (list) {
              final filtered = list.where((q) {
                if (_difficulty != null && q.difficulty != _difficulty) return false;
                if (_search.trim().isNotEmpty && !q.text.toLowerCase().contains(_search.trim().toLowerCase())) return false;
                return true;
              }).toList();
              return ListView(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 90),
                children: [
                  Text('${list.length} questions', style: const TextStyle(color: kGreyColor, fontSize: 12)),
                  const SizedBox(height: 8),
                  ...filtered.map((q) => _QuestionTile(question: q, selected: _isSelected(q.id), onTap: () => _toggle(q))),
                  if (filtered.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: Text('No questions match. Add a new one below.', style: TextStyle(color: kGreyColor))),
                    ),
                ],
              );
            },
          ),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _openNewQuestionSheet,
                    icon: const Icon(Icons.add),
                    label: const Text('New Question'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: widget.selected.isEmpty ? null : widget.onDone,
                    child: Text('${widget.selected.length} selected · Done'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _difficultyChip(QuestionDifficulty? value, String label) {
    final selected = _difficulty == value;
    return ChoiceChip(label: Text(label), selected: selected, onSelected: (_) => setState(() => _difficulty = value));
  }
}

class _QuestionTile extends StatelessWidget {
  final QuestionBankItem question;
  final bool selected;
  final VoidCallback onTap;
  const _QuestionTile({required this.question, required this.selected, required this.onTap});

  Color get _difficultyColor => switch (question.difficulty) {
        QuestionDifficulty.easy => const Color(0xFF059669),
        QuestionDifficulty.medium => const Color(0xFFD97706),
        QuestionDifficulty.hard => const Color(0xFFDC2626),
      };

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFEAF2FB) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: selected ? Theme.of(context).colorScheme.primary : const Color(0xFFE2E8F0)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(selected ? Icons.check_box : Icons.check_box_outline_blank, color: selected ? Theme.of(context).colorScheme.primary : kGreyColor, size: 20),
            const SizedBox(width: 10),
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
                  Text('Used in ${question.usedInExamsCount} exam${question.usedInExamsCount == 1 ? '' : 's'}', style: const TextStyle(color: kGreyColor, fontSize: 11)),
                ],
              ),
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

class _NewQuestionSheet extends ConsumerStatefulWidget {
  final String subjectId;
  const _NewQuestionSheet({required this.subjectId});

  @override
  ConsumerState<_NewQuestionSheet> createState() => _NewQuestionSheetState();
}

class _NewQuestionSheetState extends ConsumerState<_NewQuestionSheet> {
  final _textController = TextEditingController();
  final _marksController = TextEditingController(text: '5');
  QuestionType _type = QuestionType.multipleChoice;
  final List<TextEditingController> _optionControllers = List.generate(4, (_) => TextEditingController());
  String? _correctAnswer;
  bool _saving = false;

  @override
  void dispose() {
    _textController.dispose();
    _marksController.dispose();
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
      final question = await ref.read(examsRepositoryProvider).createQuestion(
            subjectId: widget.subjectId,
            type: _type,
            text: _textController.text.trim(),
            options: options,
            correctAnswer: _correctAnswer,
            marks: int.tryParse(_marksController.text) ?? 1,
          );
      if (mounted) Navigator.pop(context, question);
    } catch (e) {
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
            const Text('New Question', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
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
                child: Row(
                  children: const [
                    Expanded(child: RadioListTile<String>(value: 'true', title: Text('True'))),
                    Expanded(child: RadioListTile<String>(value: 'false', title: Text('False'))),
                  ],
                ),
              ),
            const SizedBox(height: 8),
            TextField(
              controller: _marksController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Default marks'),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _saving ? null : _save,
              child: Text(_saving ? 'Saving…' : 'Add Question'),
            ),
          ],
        ),
      ),
    );
  }
}

class _MarksStep extends StatelessWidget {
  final List<ExamQuestionSelection> selected;
  final void Function(int index, int marks) onMarksChanged;
  final VoidCallback? onDone;
  final String doneLabel;

  const _MarksStep({
    required this.selected,
    required this.onMarksChanged,
    required this.onDone,
    this.doneLabel = 'Done',
  });

  @override
  Widget build(BuildContext context) {
    final total = selected.fold<int>(0, (sum, s) => sum + s.marks);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${selected.length} Questions Selected', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                    const Text('Set marks for each question below', style: TextStyle(color: kGreyColor, fontSize: 12)),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(color: const Color(0xFFEAF2FB), borderRadius: BorderRadius.circular(999)),
                child: Text('Total: $total marks', style: TextStyle(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.w600, fontSize: 12)),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 90),
            itemCount: selected.length,
            itemBuilder: (context, index) {
              final item = selected[index];
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFE2E8F0))),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${index + 1}. ${item.question.text}', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                    const SizedBox(height: 8),
                    const Text('Max marks', style: TextStyle(color: kGreyColor, fontSize: 11)),
                    const SizedBox(height: 4),
                    SizedBox(
                      width: 90,
                      child: TextFormField(
                        initialValue: item.marks.toString(),
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(isDense: true),
                        onChanged: (v) => onMarksChanged(index, int.tryParse(v) ?? item.marks),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: ElevatedButton(onPressed: onDone, child: Text(doneLabel)),
          ),
        ),
      ],
    );
  }
}
