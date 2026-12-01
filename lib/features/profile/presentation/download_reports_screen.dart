import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';

import '../../../app/theme.dart';
import '../../../core/sessions/sessions_repository.dart';
import '../../../shared/widgets/app_header_bar.dart';
import '../../../shared/widgets/error_state_view.dart';
import '../../classes/data/classes_models.dart';
import '../../classes/data/classes_repository.dart';
import '../data/profile_repository.dart';

enum _ReportType { classPerformance, subjectPerformance, attendance }

extension on _ReportType {
  String get apiValue {
    switch (this) {
      case _ReportType.classPerformance:
        return 'class-performance';
      case _ReportType.subjectPerformance:
        return 'subject-performance';
      case _ReportType.attendance:
        return 'attendance';
    }
  }

  String get label {
    switch (this) {
      case _ReportType.classPerformance:
        return 'Class Performance';
      case _ReportType.subjectPerformance:
        return 'Subject Performance';
      case _ReportType.attendance:
        return 'Attendance';
    }
  }

  String get previewText {
    switch (this) {
      case _ReportType.classPerformance:
        return 'Report will include: Average Score and Student Count for the selected class, term, and academic session.';
      case _ReportType.subjectPerformance:
        return 'Report will include: Average Score and Student Count for the selected subject, term, and academic session.';
      case _ReportType.attendance:
        return 'Report will include: Total Records, Present Count, and Attendance Rate for the selected class and date range.';
    }
  }
}

class DownloadReportsScreen extends ConsumerStatefulWidget {
  const DownloadReportsScreen({super.key});

  @override
  ConsumerState<DownloadReportsScreen> createState() => _DownloadReportsScreenState();
}

class _DownloadReportsScreenState extends ConsumerState<DownloadReportsScreen> {
  _ReportType _reportType = _ReportType.classPerformance;
  TeacherAssignment? _classSubject;
  DateTime? _startDate;
  DateTime? _endDate;
  bool _downloading = false;
  bool _prefilledTerm = false;
  final _termController = TextEditingController();

  @override
  void dispose() {
    _termController.dispose();
    super.dispose();
  }

  Future<void> _pickDate({required bool isStart}) async {
    final initial = (isStart ? _startDate : _endDate) ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 30)),
    );
    if (picked == null) return;
    setState(() {
      if (isStart) {
        _startDate = picked;
      } else {
        _endDate = picked;
      }
    });
  }

  Future<void> _generate(String format) async {
    final classSubject = _classSubject;
    if (classSubject == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select a class first.')),
      );
      return;
    }
    if (_reportType == _ReportType.attendance && (_startDate == null || _endDate == null)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select a start and end date.')),
      );
      return;
    }
    if (_reportType != _ReportType.attendance && _termController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a term.')),
      );
      return;
    }

    setState(() => _downloading = true);
    try {
      final term = await ref.read(currentTermProvider.future);
      final isoFormat = DateFormat('yyyy-MM-dd');
      final bytes = await ref.read(profileRepositoryProvider).downloadReport(
            reportType: _reportType.apiValue,
            format: format,
            classId: classSubject.classId,
            subjectId: _reportType == _ReportType.subjectPerformance ? classSubject.subjectId : null,
            academicSession: _reportType != _ReportType.attendance ? (term.sessionLabel ?? '') : null,
            term: _reportType != _ReportType.attendance ? _termController.text.trim() : null,
            startDate: _reportType == _ReportType.attendance ? isoFormat.format(_startDate!) : null,
            endDate: _reportType == _ReportType.attendance ? isoFormat.format(_endDate!) : null,
          );

      final dir = await getTemporaryDirectory();
      final fileName = '${_reportType.apiValue}-report.$format';
      final file = File('${dir.path}/$fileName');
      await file.writeAsBytes(bytes);
      await OpenFilex.open(file.path);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not generate this report. Please try again.')),
        );
      }
    } finally {
      if (mounted) setState(() => _downloading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final assignments = ref.watch(myAssignmentsProvider);
    final currentTerm = ref.watch(currentTermProvider);

    currentTerm.whenData((term) {
      if (!_prefilledTerm && term.termName != null) {
        _prefilledTerm = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) setState(() => _termController.text = term.termName!);
        });
      }
    });

    return Scaffold(
      appBar: const AppHeaderBar(title: 'Download Reports'),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('Report Type', style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          DropdownButtonFormField<_ReportType>(
            initialValue: _reportType,
            items: _ReportType.values
                .map((t) => DropdownMenuItem(value: t, child: Text(t.label)))
                .toList(),
            onChanged: (value) => setState(() => _reportType = value ?? _reportType),
          ),
          const SizedBox(height: 16),
          const Text('Class', style: TextStyle(fontWeight: FontWeight.w600)),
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
                unique['${a.classId}-${a.subjectId}'] = a;
              }
              final options = unique.values.toList();
              _classSubject ??= options.isNotEmpty ? options.first : null;
              return DropdownButtonFormField<TeacherAssignment>(
                initialValue: _classSubject,
                items: options
                    .map((a) => DropdownMenuItem(
                          value: a,
                          child: Text(
                            _reportType == _ReportType.subjectPerformance
                                ? '${a.className} — ${a.subjectName}'
                                : a.className,
                          ),
                        ))
                    .toList(),
                onChanged: (value) => setState(() => _classSubject = value),
              );
            },
          ),
          if (_reportType != _ReportType.attendance) ...[
            const SizedBox(height: 16),
            const Text('Term', style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            TextField(controller: _termController, decoration: const InputDecoration(hintText: 'e.g. Term 1')),
          ],
          if (_reportType == _ReportType.attendance) ...[
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Start Date', style: TextStyle(fontWeight: FontWeight.w600)),
                      const SizedBox(height: 6),
                      _DateField(
                        label: _startDate == null ? 'Select date' : DateFormat('d MMM yyyy').format(_startDate!),
                        onTap: () => _pickDate(isStart: true),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('End Date', style: TextStyle(fontWeight: FontWeight.w600)),
                      const SizedBox(height: 6),
                      _DateField(
                        label: _endDate == null ? 'Select date' : DateFormat('d MMM yyyy').format(_endDate!),
                        onTap: () => _pickDate(isStart: false),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 20),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Report Preview', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                const SizedBox(height: 6),
                Text(_reportType.previewText, style: const TextStyle(color: kGreyColor, fontSize: 12)),
              ],
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _downloading ? null : () => _generate('pdf'),
              child: _downloading
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Text('Generate & Download PDF'),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: _downloading ? null : () => _generate('csv'),
              child: const Text('Generate & Download CSV'),
            ),
          ),
        ],
      ),
    );
  }
}

class _DateField extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _DateField({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: const TextStyle(color: kGreyColor)),
            const Icon(Icons.calendar_today_outlined, size: 16, color: kGreyColor),
          ],
        ),
      ),
    );
  }
}
