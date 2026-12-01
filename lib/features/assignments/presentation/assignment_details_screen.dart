import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../app/routes.dart';
import '../../../app/theme.dart';
import '../../../core/api/app_config.dart';
import '../../../shared/widgets/app_header_bar.dart';
import '../../../shared/widgets/error_state_view.dart';
import '../../../shared/widgets/initials_avatar.dart';
import '../../../shared/widgets/status_badge.dart';
import '../data/assignments_models.dart';
import '../data/assignments_repository.dart';

enum _Filter { all, submitted, pending, late }

(String, Color, Color) _dueChip(DateTime deadline) {
  final now = DateTime.now();
  final days = DateTime(deadline.year, deadline.month, deadline.day)
      .difference(DateTime(now.year, now.month, now.day))
      .inDays;
  if (days < 0) return ('Overdue', const Color(0xFFFEF2F2), const Color(0xFFDC2626));
  if (days == 0) return ('Due today', const Color(0xFFFEF2F2), const Color(0xFFDC2626));
  if (days == 1) return ('Due tomorrow', const Color(0xFFFEF2F2), const Color(0xFFDC2626));
  if (days <= 3) return ('Due in $days days', const Color(0xFFFFFBEB), const Color(0xFFD97706));
  return ('Due in $days days', const Color(0xFFEFF6FF), const Color(0xFF2563EB));
}

class AssignmentDetailsScreen extends ConsumerStatefulWidget {
  final String assignmentId;
  const AssignmentDetailsScreen({super.key, required this.assignmentId});

  @override
  ConsumerState<AssignmentDetailsScreen> createState() => _AssignmentDetailsScreenState();
}

class _AssignmentDetailsScreenState extends ConsumerState<AssignmentDetailsScreen> {
  _Filter _filter = _Filter.all;

  List<AssignmentRosterEntry> _apply(List<AssignmentRosterEntry> roster) {
    switch (_filter) {
      case _Filter.all:
        return roster;
      case _Filter.submitted:
        return roster.where((r) => r.status != SubmissionStatus.missing).toList();
      case _Filter.pending:
        return roster.where((r) => r.status == SubmissionStatus.missing).toList();
      case _Filter.late:
        return roster.where((r) => r.isLate).toList();
    }
  }

  @override
  Widget build(BuildContext context) {
    final rosterAsync = ref.watch(assignmentRosterProvider(widget.assignmentId));

    return Scaffold(
      appBar: const AppHeaderBar(title: 'Assignment Details'),
      body: rosterAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => ErrorStateView(
          error: error,
          onRetry: () => ref.invalidate(assignmentRosterProvider(widget.assignmentId)),
          fallbackMessage: 'Could not load this assignment.',
        ),
        data: (data) {
          final assignment = data.assignment;
          final roster = data.roster;
          final submitted = roster.where((r) => r.status != SubmissionStatus.missing).length;
          final pending = roster.length - submitted;
          final visible = _apply(roster);
          final (dueLabel, dueBg, dueFg) = _dueChip(assignment.deadline);

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFFE2E8F0))),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: dueBg,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: dueFg.withValues(alpha: 0.3)),
                          ),
                          child: Text(dueLabel, style: TextStyle(color: dueFg, fontSize: 11, fontWeight: FontWeight.w600)),
                        ),
                        const Spacer(),
                        Text('Due: ${DateFormat('MMM d, h:mm a').format(assignment.deadline)}', style: const TextStyle(color: kGreyColor, fontSize: 12)),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(assignment.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                    const SizedBox(height: 2),
                    Text('${assignment.subjectName} · ${assignment.className}', style: const TextStyle(color: kGreyColor, fontSize: 13)),
                    const Divider(height: 24),
                    if (assignment.description != null && assignment.description!.isNotEmpty) ...[
                      const Text('Instructions', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                      const SizedBox(height: 6),
                      Text(assignment.description!, style: const TextStyle(color: kGreyColor, fontSize: 13)),
                      const SizedBox(height: 12),
                    ],
                    if (assignment.attachmentUrls.isNotEmpty) ...[
                      const Text('Attachments', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                      const SizedBox(height: 6),
                      ...assignment.attachmentUrls.map((url) => _AttachmentTile(url: url)),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(child: _StatChip(label: 'Total Students', value: '${roster.length}', color: Theme.of(context).colorScheme.primary)),
                  const SizedBox(width: 8),
                  Expanded(child: _StatChip(label: 'Submitted', value: '$submitted', color: const Color(0xFF059669))),
                  const SizedBox(width: 8),
                  Expanded(child: _StatChip(label: 'Pending', value: '$pending', color: const Color(0xFFDC2626))),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(999)),
                child: Row(
                  children: [
                    _filterChip(context, 'All', _Filter.all),
                    _filterChip(context, 'Submitted', _Filter.submitted),
                    _filterChip(context, 'Pending', _Filter.pending),
                    _filterChip(context, 'Late', _Filter.late),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text('${roster.length} students total', style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              ...visible.map((entry) => _RosterTile(
                    entry: entry,
                    maxScore: assignment.maxScore,
                    onTap: () => context.push(
                      Routes.gradeAssignmentSubmission,
                      extra: {
                        'assignmentId': widget.assignmentId,
                        'submissionId': entry.submissionId,
                        'studentName': entry.name,
                        'admissionNumber': entry.admissionNumber,
                        'maxScore': assignment.maxScore,
                        'existingScore': entry.score,
                        'existingFeedback': entry.feedback,
                      },
                    ),
                  )),
            ],
          );
        },
      ),
    );
  }

  Widget _filterChip(BuildContext context, String label, _Filter value) {
    final selected = _filter == value;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _filter = value),
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: selected ? Theme.of(context).colorScheme.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: selected ? Colors.white : kGreyColor),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _StatChip({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border(left: BorderSide(color: color, width: 4)),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 6, offset: const Offset(0, 2))],
      ),
      child: Column(
        children: [
          Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 2),
          Text(label, textAlign: TextAlign.center, style: const TextStyle(color: kGreyColor, fontSize: 11)),
        ],
      ),
    );
  }
}

class _AttachmentTile extends StatelessWidget {
  final String url;
  const _AttachmentTile({required this.url});

  @override
  Widget build(BuildContext context) {
    final fileName = url.split('/').last;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: InkWell(
        onTap: () => launchUrl(Uri.parse('${AppConfig.apiOrigin}$url')),
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: const Color(0xFFF8FAFC), borderRadius: BorderRadius.circular(10)),
          child: Row(
            children: [
              Icon(Icons.description_outlined, size: 18, color: Theme.of(context).colorScheme.primary),
              const SizedBox(width: 8),
              Expanded(child: Text(fileName, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12))),
              const Icon(Icons.download_outlined, size: 16, color: kGreyColor),
            ],
          ),
        ),
      ),
    );
  }
}

class _RosterTile extends StatelessWidget {
  final AssignmentRosterEntry entry;
  final int maxScore;
  final VoidCallback onTap;
  const _RosterTile({required this.entry, required this.maxScore, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: entry.status == SubmissionStatus.missing ? null : onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFE2E8F0))),
        child: Row(
          children: [
            InitialsAvatar(name: entry.name, size: 36),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(entry.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  StatusBadge(
                    label: switch (entry.status) {
                      SubmissionStatus.missing => 'Missing',
                      SubmissionStatus.submitted => 'Submitted',
                      SubmissionStatus.graded => 'Graded',
                    },
                    tone: switch (entry.status) {
                      SubmissionStatus.missing => BadgeTone.neutral,
                      SubmissionStatus.submitted => BadgeTone.success,
                      SubmissionStatus.graded => BadgeTone.info,
                    },
                  ),
                ],
              ),
            ),
            if (entry.status == SubmissionStatus.graded)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Text('${entry.score?.toStringAsFixed(0)}/$maxScore', style: const TextStyle(fontWeight: FontWeight.w600)),
              ),
            if (entry.status != SubmissionStatus.missing) const Icon(Icons.chevron_right, color: kGreyColor),
          ],
        ),
      ),
    );
  }
}
