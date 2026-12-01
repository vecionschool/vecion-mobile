import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';

import '../../../../../app/theme.dart';
import '../../../../../core/api/api_exception.dart';
import '../../../../../core/sessions/sessions_repository.dart';
import '../../../../../shared/widgets/error_state_view.dart';
import '../../../../../shared/widgets/report_card_download_status.dart';
import '../../../home/data/parent_home_repository.dart';
import '../../data/parent_academics_repository.dart';

class ParentResultsTab extends ConsumerWidget {
  const ParentResultsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final child = ref.watch(selectedChildProvider);
    if (child == null) return const SizedBox.shrink();
    final examResults = ref.watch(childExamResultsProvider(child.studentId));

    return examResults.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => Center(
        child: ErrorStateView(
          error: error,
          onRetry: () => ref.invalidate(childExamResultsProvider(child.studentId)),
          fallbackMessage: 'Could not load results.',
        ),
      ),
      data: (results) => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const _ReportCardSummaryCard(),
          const SizedBox(height: 20),
          const Text(
            'Exam Results',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
          ),
          const SizedBox(height: 8),
          if (results.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: Text(
                  'No graded exam results yet.',
                  style: TextStyle(color: kGreyColor),
                ),
              ),
            )
          else
            ...results.map(
              (r) => _ExamResultTile(result: r, studentId: child.studentId),
            ),
        ],
      ),
    );
  }
}

/// The term report card (Average/Position/GPA + PDF download) — a real,
/// already-built separate feature from per-exam results, kept as a compact
/// summary at the top rather than dropped.
class _ReportCardSummaryCard extends ConsumerStatefulWidget {
  const _ReportCardSummaryCard();

  @override
  ConsumerState<_ReportCardSummaryCard> createState() => _ReportCardSummaryCardState();
}

class _ReportCardSummaryCardState extends ConsumerState<_ReportCardSummaryCard> {
  bool _downloading = false;

  Future<void> _downloadReportCard(
    String studentId,
    String academicSession,
    String term,
  ) async {
    setState(() => _downloading = true);
    try {
      final bytes = await ref
          .read(parentAcademicsRepositoryProvider)
          .downloadReportCardPdf(
            studentId,
            academicSession: academicSession,
            term: term,
          );
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/report-card-$studentId-$term.pdf');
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
    final child = ref.watch(selectedChildProvider);
    final term = ref.watch(currentTermProvider);
    if (child == null) return const SizedBox.shrink();

    return term.when(
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
      data: (t) {
        if (t.sessionLabel == null || t.termName == null) {
          return const SizedBox.shrink();
        }
        final reportCard = ref.watch(
          childReportCardProvider((
            studentId: child.studentId,
            academicSession: t.sessionLabel!,
            term: t.termName!,
          )),
        );
        return reportCard.when(
          loading: () => const SizedBox.shrink(),
          error: (_, __) => const SizedBox.shrink(),
          data: (report) => Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'Term Report Card · ${t.termName} ${t.sessionLabel}',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                    ),
                    IconButton(
                      icon: _downloading
                          ? const SizedBox(
                              height: 18,
                              width: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Icon(
                              Icons.download_outlined,
                              color: report.downloadable ? Theme.of(context).colorScheme.primary : kGreyColor,
                            ),
                      onPressed: (_downloading || !report.downloadable)
                          ? null
                          : () => _downloadReportCard(
                              child.studentId,
                              t.sessionLabel!,
                              t.termName!,
                            ),
                    ),
                  ],
                ),
                ReportCardDownloadStatus(
                  downloadable: report.downloadable,
                  downloadExpiresAt: report.downloadExpiresAt,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _SummaryStat(label: 'Average', value: '${report.average.toStringAsFixed(0)}%'),
                    _SummaryStat(
                      label: 'Position',
                      value: report.rank != null
                          ? '${report.rank}${_ordinalSuffix(report.rank!)} of ${report.totalStudents}'
                          : '—',
                    ),
                    _SummaryStat(label: 'GPA', value: report.gpa.toStringAsFixed(2)),
                  ],
                ),
              ],
            ),
          ),
        );
      },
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

class _ExamResultTile extends ConsumerStatefulWidget {
  final ChildExamResult result;
  final String studentId;
  const _ExamResultTile({required this.result, required this.studentId});

  @override
  ConsumerState<_ExamResultTile> createState() => _ExamResultTileState();
}

class _ExamResultTileState extends ConsumerState<_ExamResultTile> {
  bool _downloading = false;

  Color _gradeColor(BuildContext context, String grade) {
    if (grade.startsWith('A')) return kSuccessColor;
    if (grade.startsWith('B')) return Theme.of(context).colorScheme.primary;
    if (grade.startsWith('C')) return kWarningColor;
    return kErrorColor;
  }

  Future<void> _downloadPdf() async {
    setState(() => _downloading = true);
    try {
      final bytes = await ref
          .read(parentAcademicsRepositoryProvider)
          .downloadExamResultPdf(widget.result.examId, studentId: widget.studentId);
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/exam-result-${widget.result.examId}.pdf');
      await file.writeAsBytes(bytes);
      await OpenFilex.open(file.path);
    } catch (e) {
      if (mounted) {
        final message = e is ApiException ? e.message : 'Could not download this result.';
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
      }
    } finally {
      if (mounted) setState(() => _downloading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.result;
    final color = _gradeColor(context, r.grade);
    return InkWell(
      onTap: _downloading ? null : _downloadPdf,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                r.grade,
                style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 18),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(r.examName, style: const TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 3),
                  Text(
                    '${r.teacherName} · ${DateFormat('MMM d, yyyy').format(r.date)}',
                    style: const TextStyle(color: kGreyColor, fontSize: 12),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Text(
                        '${r.score}/${r.totalMarks} — ${r.percent}%',
                        style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text(
                          'PDF',
                          style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: kGreyColor),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            _downloading
                ? const SizedBox(
                    height: 16,
                    width: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.chevron_right, color: kGreyColor),
          ],
        ),
      ),
    );
  }
}
