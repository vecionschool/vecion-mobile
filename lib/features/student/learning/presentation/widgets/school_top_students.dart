import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../app/theme.dart';
import '../../../../../shared/widgets/error_state_view.dart';
import '../../data/learning_repository.dart';
import '../../data/quiz_models.dart';

/// "Top students in your school" for one quiz subject — shown on the Quiz
/// tab and on the quiz result screen. On the parent home, [childName] makes
/// the wording about the child rather than "you".
class SchoolTopStudentsSection extends StatelessWidget {
  final SchoolTopStudents data;
  final String subjectTag;

  /// The Quiz tab draws its own heading (with subject chips), so it hides this one.
  final bool showTitle;

  /// How many of the top students to list (the dashboard shows a short list).
  final int limit;

  /// Set on the parent home: the child whose row is highlighted.
  final String? childName;
  const SchoolTopStudentsSection({
    super.key,
    required this.data,
    required this.subjectTag,
    this.showTitle = true,
    this.limit = 10,
    this.childName,
  });

  @override
  Widget build(BuildContext context) {
    final me = data.me;
    final shown = data.top.take(limit).toList();
    final meOutsideTop = me != null && !shown.any((s) => s.isMe);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showTitle) ...[
          Text(
            'Top Students in ${data.schoolName}',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
          ),
          const SizedBox(height: 4),
        ],
        Text(
          me != null
              ? childName != null
                    ? '$childName is #${me.rank} of ${data.studentCount} in their school for $subjectTag.'
                    : "You're #${me.rank} of ${data.studentCount} in your school for $subjectTag."
              : '$subjectTag · best score per student',
          style: const TextStyle(color: kGreyColor, fontSize: 12),
        ),
        const SizedBox(height: 10),
        if (data.top.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Text(
              childName != null
                  ? "No one in $childName's school has taken a $subjectTag quiz yet."
                  : 'No one in your school has taken a $subjectTag quiz yet. Be the first!',
              textAlign: TextAlign.center,
              style: const TextStyle(color: kGreyColor),
            ),
          ),
        ...shown.map(
          (s) => _TopStudentTile(student: s, isChildView: childName != null),
        ),
        if (meOutsideTop) ...[
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 2),
            child: Center(
              child: Text('⋯', style: TextStyle(color: kGreyColor)),
            ),
          ),
          _TopStudentTile(student: me, isChildView: childName != null),
        ],
      ],
    );
  }
}

class _TopStudentTile extends StatelessWidget {
  final SchoolTopStudent student;

  /// Parent view: the highlighted row is "(Your child)" instead of "(You)".
  final bool isChildView;
  const _TopStudentTile({required this.student, this.isChildView = false});

  static const _medals = {1: '🥇', 2: '🥈', 3: '🥉'};

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final medal = _medals[student.rank];
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: student.isMe ? primary.withValues(alpha: 0.08) : Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: student.isMe ? primary : const Color(0xFFE2E8F0),
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 32,
            child: Text(
              medal ?? '#${student.rank}',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: primary,
                fontSize: medal != null ? 18 : 14,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              student.isMe
                  ? '${student.studentName} (${isChildView ? 'Your child' : 'You'})'
                  : student.studentName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontWeight: student.isMe ? FontWeight.bold : FontWeight.w600,
              ),
            ),
          ),
          Text(
            '${student.bestScore}/${student.totalQuestions}',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

final schoolTopStudentsProvider = FutureProvider.autoDispose
    .family<SchoolTopStudents, String>((ref, subjectTag) {
      return ref
          .watch(learningRepositoryProvider)
          .getSchoolTopStudents(subjectTag);
    });

/// The parent home's version: [studentId] is the linked child.
final childSchoolTopStudentsProvider = FutureProvider.autoDispose
    .family<SchoolTopStudents, ({String subjectTag, String studentId})>((
      ref,
      key,
    ) {
      return ref
          .watch(learningRepositoryProvider)
          .getSchoolTopStudents(key.subjectTag, studentId: key.studentId);
    });

/// Heading + subject chips + list. Used on the Quiz tab (full list) and the
/// student dashboard (short list with a "See all" link).
class SchoolTopStudentsPanel extends ConsumerWidget {
  final List<String> subjects;
  final String selected;
  final ValueChanged<String> onSelect;
  final int limit;
  final VoidCallback? onSeeAll;

  /// Parent home: the linked child's Student id and first name. The list is
  /// for that child's school, with their row highlighted.
  final String? childStudentId;
  final String? childName;
  const SchoolTopStudentsPanel({
    super.key,
    required this.subjects,
    required this.selected,
    required this.onSelect,
    this.limit = 10,
    this.onSeeAll,
    this.childStudentId,
    this.childName,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final childId = childStudentId;
    final provider = childId == null
        ? schoolTopStudentsProvider(selected)
        : childSchoolTopStudentsProvider((
            subjectTag: selected,
            studentId: childId,
          ));
    final top = ref.watch(provider);
    final schoolName = top.asData?.value.schoolName;
    final primary = Theme.of(context).colorScheme.primary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.emoji_events, color: primary, size: 20),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                schoolName == null || schoolName.isEmpty
                    ? childName != null
                          ? "Top Students in $childName's School"
                          : 'Top Students in Your School'
                    : 'Top Students in $schoolName',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
            ),
            if (onSeeAll != null)
              TextButton(onPressed: onSeeAll, child: const Text('See all')),
          ],
        ),
        if (subjects.length > 1) ...[
          const SizedBox(height: 10),
          SizedBox(
            height: 36,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: subjects.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, i) {
                final tag = subjects[i];
                final isSelected = tag == selected;
                return ChoiceChip(
                  label: Text(tag),
                  selected: isSelected,
                  onSelected: (_) => onSelect(tag),
                  selectedColor: primary,
                  labelStyle: TextStyle(
                    color: isSelected ? Colors.white : Colors.black87,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                  backgroundColor: Colors.white,
                  shape: StadiumBorder(
                    side: BorderSide(
                      color: isSelected ? primary : const Color(0xFFE2E8F0),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
        const SizedBox(height: 10),
        top.when(
          loading: () => const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (error, _) => ErrorStateView(
            error: error,
            onRetry: () => ref.invalidate(provider),
            fallbackMessage: childName != null
                ? "Could not load the top students in $childName's school."
                : 'Could not load the top students in your school.',
          ),
          data: (data) => SchoolTopStudentsSection(
            data: data,
            subjectTag: selected,
            showTitle: false,
            limit: limit,
            childName: childName,
          ),
        ),
      ],
    );
  }
}
