import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme.dart';
import '../../../../shared/widgets/app_header_bar.dart';
import '../data/student_academics_models.dart';
import '../data/student_academics_repository.dart';

class AssignmentSubmitScreen extends ConsumerStatefulWidget {
  final StudentAssignment assignment;
  const AssignmentSubmitScreen({super.key, required this.assignment});

  @override
  ConsumerState<AssignmentSubmitScreen> createState() => _AssignmentSubmitScreenState();
}

class _AssignmentSubmitScreenState extends ConsumerState<AssignmentSubmitScreen> {
  final List<PlatformFile> _files = [];
  bool _submitting = false;
  String? _error;

  Future<void> _pickFiles() async {
    final result = await FilePicker.pickFiles(allowMultiple: true, withReadStream: false);
    if (result == null) return;
    setState(() => _files.addAll(result.files.where((f) => f.path != null)));
  }

  Future<void> _submit() async {
    if (_files.isEmpty) {
      setState(() => _error = 'Attach at least one file to submit.');
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await ref.read(studentAcademicsRepositoryProvider).submitAssignment(
            widget.assignment.id,
            _files.map((f) => f.path!).toList(),
          );
      ref.invalidate(myAssignmentsAsStudentProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Assignment submitted successfully.')),
        );
        context.pop();
      }
    } catch (_) {
      setState(() {
        _submitting = false;
        _error = 'Could not submit this assignment. Please try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.assignment;
    return Scaffold(
      appBar: const AppHeaderBar(title: 'Submit Assignment'),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFFE2E8F0))),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(a.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 4),
                Text('${a.subjectName} · Max Score ${a.maxScore}', style: const TextStyle(color: kGreyColor, fontSize: 13)),
                if (a.description != null && a.description!.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(a.description!, style: const TextStyle(fontSize: 13)),
                ],
              ],
            ),
          ),
          const SizedBox(height: 20),
          const Text('Attach your work', style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          ..._files.map((f) => Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: const Color(0xFFF8FAFC), borderRadius: BorderRadius.circular(10)),
                child: Row(
                  children: [
                    Icon(Icons.insert_drive_file_outlined, size: 18, color: Theme.of(context).colorScheme.primary),
                    const SizedBox(width: 8),
                    Expanded(child: Text(f.name, overflow: TextOverflow.ellipsis)),
                    IconButton(
                      icon: const Icon(Icons.close, size: 18),
                      onPressed: () => setState(() => _files.remove(f)),
                    ),
                  ],
                ),
              )),
          OutlinedButton.icon(
            onPressed: _pickFiles,
            icon: const Icon(Icons.attach_file),
            label: const Text('Add File'),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!, style: const TextStyle(color: Colors.red)),
          ],
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _submitting ? null : _submit,
              child: _submitting
                  ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Text('Submit Assignment'),
            ),
          ),
        ],
      ),
    );
  }
}
