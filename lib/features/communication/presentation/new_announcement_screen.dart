import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme.dart';
import '../../../shared/widgets/app_header_bar.dart';
import '../../../shared/widgets/error_state_view.dart';
import '../../classes/data/classes_repository.dart';
import '../data/communication_repository.dart';

enum _Recipients { parents, students, both }
enum _Priority { normal, urgent }

/// A teacher composing and sending a class announcement — the backend has
/// always allowed TEACHER to `POST /communication/announcements`, but no
/// mobile screen ever called it. Matches Figma's "New Announcement" frame,
/// simplified to what the backend actually supports: one class per
/// announcement (multi-class "Send to" fans out to one API call per class,
/// not a single multi-class announcement, since the backend has no such
/// concept) and no Schedule option (there's no scheduled-send capability).
class NewAnnouncementScreen extends ConsumerStatefulWidget {
  const NewAnnouncementScreen({super.key});

  @override
  ConsumerState<NewAnnouncementScreen> createState() => _NewAnnouncementScreenState();
}

class _NewAnnouncementScreenState extends ConsumerState<NewAnnouncementScreen> {
  final _titleController = TextEditingController();
  final _bodyController = TextEditingController();
  final Set<String> _selectedClassIds = {};
  _Recipients _recipients = _Recipients.both;
  _Priority _priority = _Priority.normal;
  final List<String> _attachmentPaths = [];
  bool _sending = false;

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  Future<void> _pickAttachment() async {
    final result = await FilePicker.pickFiles(allowMultiple: true, withReadStream: false);
    if (result == null) return;
    setState(() {
      _attachmentPaths.addAll(result.files.map((f) => f.path!).where((p) => !_attachmentPaths.contains(p)));
    });
  }

  List<String>? get _targetRoles => switch (_recipients) {
        _Recipients.parents => ['parent'],
        _Recipients.students => ['student'],
        _Recipients.both => null,
      };

  Future<void> _send() async {
    if (_selectedClassIds.isEmpty || _titleController.text.trim().isEmpty || _bodyController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Choose at least one class and fill in the title and message.')),
      );
      return;
    }
    setState(() => _sending = true);
    try {
      final repo = ref.read(communicationRepositoryProvider);
      for (final classId in _selectedClassIds) {
        await repo.createAnnouncement(
          classId: classId,
          title: _titleController.text.trim(),
          body: _bodyController.text.trim(),
          targetRoles: _targetRoles,
          filePaths: _attachmentPaths,
          priority: _priority == _Priority.urgent ? 'urgent' : 'normal',
        );
      }
      ref.invalidate(announcementsListProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Announcement sent.')));
        context.pop();
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not send this announcement. Please try again.')),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final assignments = ref.watch(myAssignmentsProvider);

    return Scaffold(
      appBar: const AppHeaderBar(title: 'New Announcement'),
      body: assignments.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
          child: ErrorStateView(
            error: error,
            onRetry: () => ref.invalidate(myAssignmentsProvider),
            fallbackMessage: 'Could not load your classes.',
          ),
        ),
        data: (list) {
          final classes = <String, String>{};
          for (final a in list) {
            classes[a.classId] = a.className;
          }
          final studentCounts = _selectedClassIds
              .map((id) => ref.watch(rosterProvider(id)).maybeWhen(data: (r) => r.length, orElse: () => null))
              .toList();
          final knownStudentCount = studentCounts.every((c) => c != null)
              ? studentCounts.fold<int>(0, (sum, c) => sum + (c ?? 0))
              : null;

          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    const Text('Send to', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final id in _selectedClassIds)
                          _RemovableChip(
                            label: classes[id] ?? id,
                            onRemove: () => setState(() => _selectedClassIds.remove(id)),
                          ),
                        ActionChip(
                          avatar: const Icon(Icons.add, size: 16),
                          label: const Text('Add class'),
                          onPressed: () => _showClassPicker(classes),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    const Text('Recipients', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    const SizedBox(height: 8),
                    RadioGroup<_Recipients>(
                      groupValue: _recipients,
                      onChanged: (v) => setState(() => _recipients = v ?? _recipients),
                      child: Row(
                        children: const [
                          Expanded(child: RadioListTile(value: _Recipients.parents, title: Text('Parents'), contentPadding: EdgeInsets.zero)),
                          Expanded(child: RadioListTile(value: _Recipients.students, title: Text('Students'), contentPadding: EdgeInsets.zero)),
                          Expanded(child: RadioListTile(value: _Recipients.both, title: Text('Both'), contentPadding: EdgeInsets.zero)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Text('Priority', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    const SizedBox(height: 8),
                    RadioGroup<_Priority>(
                      groupValue: _priority,
                      onChanged: (v) => setState(() => _priority = v ?? _priority),
                      child: Row(
                        children: const [
                          Expanded(child: RadioListTile(value: _Priority.normal, title: Text('Normal'), contentPadding: EdgeInsets.zero)),
                          Expanded(child: RadioListTile(value: _Priority.urgent, title: Text('Urgent'), contentPadding: EdgeInsets.zero)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text('Title', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _titleController,
                      decoration: const InputDecoration(hintText: 'Enter announcement title'),
                    ),
                    const SizedBox(height: 16),
                    const Text('Message', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _bodyController,
                      maxLines: 5,
                      decoration: const InputDecoration(hintText: 'Write your announcement...'),
                    ),
                    const SizedBox(height: 16),
                    OutlinedButton.icon(
                      onPressed: _pickAttachment,
                      icon: const Icon(Icons.attach_file),
                      label: Text(_attachmentPaths.isEmpty ? 'Add Image/File' : '${_attachmentPaths.length} file(s) attached'),
                    ),
                    if (_selectedClassIds.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.info_outline, size: 16, color: kGreyColor),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _recipients == _Recipients.students
                                  ? (knownStudentCount != null ? 'Will notify $knownStudentCount students.' : 'Will notify students in the selected classes.')
                                  : (knownStudentCount != null
                                      ? 'Will notify $knownStudentCount students and their linked parents.'
                                      : 'Will notify students and parents in the selected classes.'),
                              style: const TextStyle(color: kGreyColor, fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                  child: SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _sending ? null : _send,
                      child: Text(_sending ? 'Sending…' : 'Send Now'),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showClassPicker(Map<String, String> classes) {
    final remaining = classes.entries.where((e) => !_selectedClassIds.contains(e.key)).toList();
    if (remaining.isEmpty) return;
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('Add a class', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            ),
            for (final entry in remaining)
              ListTile(
                title: Text(entry.value),
                onTap: () {
                  setState(() => _selectedClassIds.add(entry.key));
                  Navigator.pop(sheetContext);
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _RemovableChip extends StatelessWidget {
  final String label;
  final VoidCallback onRemove;
  const _RemovableChip({required this.label, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    return Chip(
      label: Text(label),
      backgroundColor: Theme.of(context).colorScheme.primary,
      labelStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 12),
      deleteIcon: const Icon(Icons.close, size: 16, color: Colors.white),
      onDeleted: onRemove,
    );
  }
}
