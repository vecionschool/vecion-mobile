import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme.dart';
import '../../../core/sessions/sessions_repository.dart';
import '../../../shared/widgets/app_header_bar.dart';
import '../../../shared/widgets/error_state_view.dart';
import '../../classes/data/classes_models.dart';
import '../../classes/data/classes_repository.dart';
import '../data/assignments_repository.dart';

enum _AssignTo { wholeClass, specificStudents }

class CreateAssignmentScreen extends ConsumerStatefulWidget {
  const CreateAssignmentScreen({super.key});

  @override
  ConsumerState<CreateAssignmentScreen> createState() => _CreateAssignmentScreenState();
}

class _CreateAssignmentScreenState extends ConsumerState<CreateAssignmentScreen> {
  final _titleController = TextEditingController();
  final _noteController = TextEditingController();
  TeacherAssignment? _classSubject;
  _AssignTo _assignTo = _AssignTo.wholeClass;
  final Set<String> _selectedStudentIds = {};
  DateTime? _dueDate;
  TimeOfDay? _dueTime;
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _titleController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate ?? DateTime.now(),
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _dueDate = picked);
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _dueTime ?? const TimeOfDay(hour: 23, minute: 59),
    );
    if (picked != null) setState(() => _dueTime = picked);
  }

  Future<void> _handlePublish() async {
    final classSubject = _classSubject;
    if (_titleController.text.trim().isEmpty || classSubject == null || _dueDate == null || _dueTime == null) {
      setState(() => _error = 'Title, class & subject, and due date/time are required.');
      return;
    }
    if (_assignTo == _AssignTo.specificStudents && _selectedStudentIds.isEmpty) {
      setState(() => _error = 'Select at least one student, or switch to Whole Class.');
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final term = await ref.read(currentTermProvider.future);
      final deadline = DateTime(
        _dueDate!.year,
        _dueDate!.month,
        _dueDate!.day,
        _dueTime!.hour,
        _dueTime!.minute,
      );
      await ref.read(assignmentsRepositoryProvider).create(
            title: _titleController.text.trim(),
            classId: classSubject.classId,
            subjectId: classSubject.subjectId,
            deadline: deadline,
            academicSession: term.sessionLabel ?? '',
            term: term.termName ?? '',
            description: _noteController.text.trim().isEmpty ? null : _noteController.text.trim(),
            targetStudentIds: _assignTo == _AssignTo.specificStudents ? _selectedStudentIds.toList() : null,
          );
      ref.invalidate(myAssignmentsListProvider);
      if (mounted) context.pop();
    } catch (e) {
      setState(() => _error = 'Could not create this assignment. Please try again.');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final assignments = ref.watch(myAssignmentsProvider);

    return Scaffold(
      appBar: const AppHeaderBar(title: 'Create Assignment'),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('Assignment Title', style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          TextField(controller: _titleController, decoration: const InputDecoration(hintText: 'Enter assignment title')),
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
                initialValue: _classSubject,
                hint: const Text('Select class & subject'),
                isExpanded: true,
                items: unique.values
                    .map((a) => DropdownMenuItem(value: a, child: Text('${a.className} — ${a.subjectName}')))
                    .toList(),
                onChanged: (value) => setState(() {
                  _classSubject = value;
                  _selectedStudentIds.clear();
                }),
              );
            },
          ),
          const SizedBox(height: 16),
          const Text('Assign To', style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(child: _assignToButton(context, _AssignTo.wholeClass, 'Whole Class')),
              const SizedBox(width: 8),
              Expanded(child: _assignToButton(context, _AssignTo.specificStudents, 'Specific Students')),
            ],
          ),
          if (_assignTo == _AssignTo.specificStudents && _classSubject != null) ...[
            const SizedBox(height: 12),
            _StudentChecklist(
              classId: _classSubject!.classId,
              selected: _selectedStudentIds,
              onChanged: (ids) => setState(() {
                _selectedStudentIds
                  ..clear()
                  ..addAll(ids);
              }),
            ),
          ],
          const SizedBox(height: 16),
          const Text('Assignment Note', style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          TextField(
            controller: _noteController,
            maxLines: 3,
            decoration: const InputDecoration(hintText: 'Type assignment work or note for student here…'),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Due Date', style: TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 6),
                    _pickerField(
                      _dueDate == null ? 'Select date' : '${_dueDate!.year}-${_dueDate!.month.toString().padLeft(2, '0')}-${_dueDate!.day.toString().padLeft(2, '0')}',
                      Icons.calendar_today_outlined,
                      _pickDate,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Due Time', style: TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 6),
                    _pickerField(_dueTime == null ? 'Select time' : _dueTime!.format(context), Icons.access_time, _pickTime),
                  ],
                ),
              ),
            ],
          ),
          if (_error != null) ...[
            const SizedBox(height: 14),
            Text(_error!, style: const TextStyle(color: Colors.red)),
          ],
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: _submitting ? null : _handlePublish,
            child: Text(_submitting ? 'Publishing…' : 'Publish Assignment'),
          ),
        ],
      ),
    );
  }

  Widget _assignToButton(BuildContext context, _AssignTo value, String label) {
    final selected = _assignTo == value;
    final brandColor = Theme.of(context).colorScheme.primary;
    return OutlinedButton(
      onPressed: () => setState(() => _assignTo = value),
      style: OutlinedButton.styleFrom(
        backgroundColor: selected ? brandColor : Colors.white,
        foregroundColor: selected ? Colors.white : brandColor,
        side: BorderSide(color: brandColor),
        padding: const EdgeInsets.symmetric(vertical: 14),
      ),
      child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
    );
  }

  Widget _pickerField(String label, IconData icon, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: const TextStyle(fontSize: 13)),
            Icon(icon, size: 16, color: kGreyColor),
          ],
        ),
      ),
    );
  }
}

class _StudentChecklist extends ConsumerWidget {
  final String classId;
  final Set<String> selected;
  final ValueChanged<Set<String>> onChanged;

  const _StudentChecklist({required this.classId, required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final roster = ref.watch(rosterProvider(classId));

    return roster.when(
      loading: () => const Padding(padding: EdgeInsets.all(12), child: LinearProgressIndicator()),
      error: (error, _) => ErrorStateView(
        error: error,
        onRetry: () => ref.invalidate(rosterProvider(classId)),
        fallbackMessage: 'Could not load the roster.',
      ),
      data: (students) {
        return Container(
          constraints: const BoxConstraints(maxHeight: 220),
          decoration: BoxDecoration(
            border: Border.all(color: const Color(0xFFE2E8F0)),
            borderRadius: BorderRadius.circular(12),
          ),
          child: ListView(
            shrinkWrap: true,
            children: students.map((s) {
              final isChecked = selected.contains(s.id);
              return CheckboxListTile(
                dense: true,
                value: isChecked,
                title: Text(s.fullName, style: const TextStyle(fontSize: 13)),
                onChanged: (checked) {
                  final next = Set<String>.from(selected);
                  if (checked ?? false) {
                    next.add(s.id);
                  } else {
                    next.remove(s.id);
                  }
                  onChanged(next);
                },
              );
            }).toList(),
          ),
        );
      },
    );
  }
}
