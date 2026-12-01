import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../../app/theme.dart';
import '../../../../../shared/widgets/error_state_view.dart';
import '../../../../student/academics/data/student_academics_models.dart';
import '../../../home/data/parent_home_repository.dart';
import '../../data/parent_academics_repository.dart';

enum _Filter { all, missing, late, pending }

class ParentAssignmentsTab extends ConsumerStatefulWidget {
  const ParentAssignmentsTab({super.key});

  @override
  ConsumerState<ParentAssignmentsTab> createState() =>
      _ParentAssignmentsTabState();
}

class _ParentAssignmentsTabState extends ConsumerState<ParentAssignmentsTab> {
  _Filter _filter = _Filter.all;

  bool _isMissing(StudentAssignment a) => !a.isSubmitted && a.isOverdue;
  bool _isPending(StudentAssignment a) => !a.isSubmitted && !a.isOverdue;
  bool _isLate(StudentAssignment a) => a.isSubmitted && a.submission!.isLate;

  @override
  Widget build(BuildContext context) {
    final child = ref.watch(selectedChildProvider);
    if (child == null) return const SizedBox.shrink();
    final assignments = ref.watch(childAssignmentsProvider(child.studentId));

    return assignments.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => Center(
        child: ErrorStateView(
          error: error,
          onRetry: () => ref.invalidate(childAssignmentsProvider(child.studentId)),
          fallbackMessage: 'Could not load assignments.',
        ),
      ),
      data: (list) {
        if (list.isEmpty) {
          return const Center(
            child: Text(
              'No assignments yet.',
              style: TextStyle(color: kGreyColor),
            ),
          );
        }

        final missingCount = list.where(_isMissing).length;
        final lateCount = list.where(_isLate).length;
        final pendingCount = list.where(_isPending).length;

        final visible = switch (_filter) {
          _Filter.all => list,
          _Filter.missing => list.where(_isMissing).toList(),
          _Filter.late => list.where(_isLate).toList(),
          _Filter.pending => list.where(_isPending).toList(),
        };

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: SizedBox(
                height: 36,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    _FilterChip(
                      label: 'All (${list.length})',
                      selected: _filter == _Filter.all,
                      onTap: () => setState(() => _filter = _Filter.all),
                    ),
                    const SizedBox(width: 8),
                    _FilterChip(
                      label: 'Missing ($missingCount)',
                      selected: _filter == _Filter.missing,
                      color: kErrorColor,
                      onTap: () => setState(() => _filter = _Filter.missing),
                    ),
                    const SizedBox(width: 8),
                    _FilterChip(
                      label: 'Late ($lateCount)',
                      selected: _filter == _Filter.late,
                      color: kWarningColor,
                      onTap: () => setState(() => _filter = _Filter.late),
                    ),
                    const SizedBox(width: 8),
                    _FilterChip(
                      label: 'Pending ($pendingCount)',
                      selected: _filter == _Filter.pending,
                      onTap: () => setState(() => _filter = _Filter.pending),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: visible.isEmpty
                  ? const Center(
                      child: Text(
                        'No assignments in this category.',
                        style: TextStyle(color: kGreyColor),
                      ),
                    )
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      children: visible.map((a) {
                        final (label, color) = switch (a) {
                          _ when _isMissing(a) => ('Missing', kErrorColor),
                          _ when _isLate(a) => (
                            'Late Submission',
                            kWarningColor,
                          ),
                          _ when a.isSubmitted && a.submission!.isGraded => (
                            'Graded',
                            kSuccessColor,
                          ),
                          _ when a.isSubmitted => ('Submitted', kSuccessColor),
                          _ => ('Not Yet Due', Theme.of(context).colorScheme.primary),
                        };
                        return _AssignmentTile(
                          assignment: a,
                          statusLabel: label,
                          statusColor: color,
                        );
                      }).toList(),
                    ),
            ),
          ],
        );
      },
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final Color? color;
  final VoidCallback onTap;
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final accent = color ?? kDarkCardColor;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: accent,
      backgroundColor: Colors.white,
      labelStyle: TextStyle(
        color: selected ? Colors.white : accent,
        fontWeight: FontWeight.w600,
        fontSize: 12,
      ),
      shape: StadiumBorder(
        side: BorderSide(color: selected ? accent : const Color(0xFFE2E8F0)),
      ),
    );
  }
}

class _AssignmentTile extends StatelessWidget {
  final StudentAssignment assignment;
  final String statusLabel;
  final Color statusColor;
  const _AssignmentTile({
    required this.assignment,
    required this.statusLabel,
    required this.statusColor,
  });

  @override
  Widget build(BuildContext context) {
    final isMissing = statusLabel == 'Missing';
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isMissing ? const Color(0xFFFEF2F2) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isMissing ? kErrorColor : const Color(0xFFE2E8F0),
          width: isMissing ? 1.5 : 1,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  assignment.title,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                Text(
                  assignment.subjectName,
                  style: const TextStyle(color: kGreyColor, fontSize: 12),
                ),
                Text(
                  'Due ${DateFormat('MMM d').format(assignment.deadline)}',
                  style: const TextStyle(color: kGreyColor, fontSize: 12),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              statusLabel,
              style: TextStyle(
                color: statusColor,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
