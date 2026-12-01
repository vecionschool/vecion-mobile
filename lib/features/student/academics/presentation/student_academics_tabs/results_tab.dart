import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';

import '../../../../../app/theme.dart';
import '../../../../../core/api/api_exception.dart';
import '../../../../../core/sessions/sessions_repository.dart';
import '../../../../../shared/widgets/report_card_download_status.dart';
import '../../data/student_academics_models.dart';
import '../../data/student_academics_repository.dart';

class ResultsTab extends ConsumerWidget {
  const ResultsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final term = ref.watch(currentTermProvider);

    return term.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                error is ApiException ? error.message : 'Could not resolve the current term.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: kGreyColor),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () => ref.invalidate(currentTermProvider),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
      data: (t) {
        if (t.sessionLabel == null || t.termName == null) {
          return const Center(child: Text('No active term configured yet.', style: TextStyle(color: kGreyColor)));
        }
        return _ReportCardBody(academicSession: t.sessionLabel!, term: t.termName!);
      },
    );
  }
}

class _ReportCardBody extends ConsumerStatefulWidget {
  final String academicSession;
  final String term;
  const _ReportCardBody({required this.academicSession, required this.term});

  @override
  ConsumerState<_ReportCardBody> createState() => _ReportCardBodyState();
}

class _ReportCardBodyState extends ConsumerState<_ReportCardBody> {
  bool _downloading = false;

  Future<void> _downloadPdf() async {
    setState(() => _downloading = true);
    try {
      final bytes = await ref.read(studentAcademicsRepositoryProvider).downloadReportCardPdf(
            academicSession: widget.academicSession,
            term: widget.term,
          );
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/report-card-${widget.term}.pdf');
      await file.writeAsBytes(bytes);
      await OpenFilex.open(file.path);
    } catch (e) {
      if (mounted) {
        final message = e is ApiException && e.statusCode == 403
            ? e.message
            : 'Could not download the report card. Please try again.';
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
      }
    } finally {
      if (mounted) setState(() => _downloading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final academicSession = widget.academicSession;
    final term = widget.term;
    final reportCardAsync = ref.watch(_reportCardProvider((academicSession: academicSession, term: term)));

    return reportCardAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) {
        final isNotFound = error is ApiException && error.statusCode == 404;
        return Padding(
          padding: const EdgeInsets.all(32),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  isNotFound
                      ? 'No published results for this term yet.'
                      : (error is ApiException ? error.message : 'Could not load your results.'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: kGreyColor),
                ),
                if (!isNotFound) ...[
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: () => ref.invalidate(_reportCardProvider((academicSession: academicSession, term: term))),
                    child: const Text('Retry'),
                  ),
                ],
              ],
            ),
          ),
        );
      },
      data: (report) => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFFE2E8F0))),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text('$term $academicSession Results', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    ),
                    IconButton(
                      icon: _downloading
                          ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2))
                          : Icon(Icons.download_outlined, color: report.downloadable ? Theme.of(context).colorScheme.primary : kGreyColor),
                      onPressed: (_downloading || !report.downloadable) ? null : _downloadPdf,
                    ),
                  ],
                ),
                ReportCardDownloadStatus(downloadable: report.downloadable, downloadExpiresAt: report.downloadExpiresAt),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _SummaryStat(label: 'Average', value: '${report.average.toStringAsFixed(0)}%'),
                    _SummaryStat(label: 'Position', value: report.rank != null ? '${report.rank}${_ordinalSuffix(report.rank!)} of ${report.totalStudents}' : '—'),
                    _SummaryStat(label: 'GPA', value: report.gpa.toStringAsFixed(2)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Text('My Results', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
          const SizedBox(height: 8),
          ...report.subjects.map((s) => _SubjectResultTile(subject: s)),
        ],
      ),
    );
  }

  String _ordinalSuffix(int n) {
    if (n % 100 >= 11 && n % 100 <= 13) return 'th';
    switch (n % 10) {
      case 1:
        return 'st';
      case 2:
        return 'nd';
      case 3:
        return 'rd';
      default:
        return 'th';
    }
  }
}

class _SummaryStat extends StatelessWidget {
  final String label;
  final String value;
  const _SummaryStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          Text(label, style: const TextStyle(color: kGreyColor, fontSize: 11)),
        ],
      ),
    );
  }
}

class _SubjectResultTile extends StatelessWidget {
  final ReportCardSubject subject;
  const _SubjectResultTile({required this.subject});

  Color _gradeColor(BuildContext context, String? grade) {
    if (grade == null) return kGreyColor;
    if (grade.startsWith('A')) return const Color(0xFF059669);
    if (grade.startsWith('B')) return Theme.of(context).colorScheme.primary;
    if (grade.startsWith('C')) return const Color(0xFFD97706);
    return const Color(0xFFDC2626);
  }

  @override
  Widget build(BuildContext context) {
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
              Text(subject.subjectName, style: const TextStyle(fontWeight: FontWeight.w700)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: _gradeColor(context, subject.grade).withValues(alpha: 0.12), borderRadius: BorderRadius.circular(999)),
                child: Text('${subject.grade ?? '—'} | ${subject.totalScore.toStringAsFixed(0)}%', style: TextStyle(color: _gradeColor(context, subject.grade), fontWeight: FontWeight.w700, fontSize: 12)),
              ),
            ],
          ),
          if (subject.teacherRemark != null && subject.teacherRemark!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(subject.teacherRemark!, style: const TextStyle(color: kGreyColor, fontSize: 12)),
          ],
        ],
      ),
    );
  }
}

final _reportCardProvider = FutureProvider.autoDispose.family<ReportCard, ({String academicSession, String term})>((ref, args) {
  return ref.watch(studentAcademicsRepositoryProvider).getReportCard(academicSession: args.academicSession, term: args.term);
});
