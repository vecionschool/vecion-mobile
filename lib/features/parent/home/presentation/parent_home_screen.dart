import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../app/routes.dart';
import '../../../../app/theme.dart';
import '../../../../core/plan_access/plan_features.dart';
import '../../../../core/sessions/sessions_repository.dart';
import '../../../../core/storage/school_storage.dart';
import '../../../../shared/widgets/error_state_view.dart';
import '../../../../shared/widgets/parent_bottom_nav.dart';
import '../../../../shared/widgets/student_avatar.dart';
import '../../../auth/data/auth_controller.dart';
import '../../../auth/presentation/set_password_prompt.dart';
import '../../../communication/data/communication_models.dart';
import '../../../communication/data/communication_repository.dart';
import '../../../shared/student_recognition/presentation/student_of_the_week_screen.dart';
import '../../../student/home/data/student_home_models.dart';
import '../../../student/learning/data/learning_repository.dart';
import '../../../student/learning/presentation/widgets/school_top_students.dart';
import '../../academics/data/parent_academics_repository.dart';
import '../../fees/data/parent_fees_repository.dart';
import '../../school_life/data/parent_school_life_repository.dart';
import '../../shared/child_switcher.dart';
import '../../shared/parent_top_bar.dart';
import '../data/parent_home_repository.dart';

class ParentHomeScreen extends ConsumerWidget {
  const ParentHomeScreen({super.key});

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider).value;

    if (user?.mustChangePassword == true &&
        !ref.read(passwordPromptShownProvider)) {
      ref.read(passwordPromptShownProvider.notifier).state = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) showSetPasswordPrompt(context);
      });
    }

    return Scaffold(
      bottomNavigationBar: const ParentBottomNav(current: ParentTab.home),
      body: SafeArea(
        child: Column(
          children: [
            const ParentTopBar(),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () async {
                  ref.invalidate(myChildrenProvider);
                  ref.invalidate(quizSubjectsProvider);
                  ref.invalidate(childSchoolTopStudentsProvider);
                },
                child: ListView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 16,
                  ),
                  children: [
                    Text(
                      '${_greeting()}, ${user?.firstName ?? 'there'}',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      DateFormat('EEEE, d MMMM yyyy').format(DateTime.now()),
                      style: const TextStyle(color: kGreyColor, fontSize: 13),
                    ),
                    const SizedBox(height: 16),
                    const _NeedsAttentionSection(),
                    const ChildSwitcher(),
                    const SizedBox(height: 16),
                    const _SelectedChildBody(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SelectedChildBody extends ConsumerWidget {
  const _SelectedChildBody();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final child = ref.watch(selectedChildProvider);
    if (child == null) return const SizedBox.shrink();

    final timetable = ref.watch(childTimetableProvider(child.studentId));
    final fees = ref.watch(childFeesProvider(child.studentId));
    final attendance = ref.watch(childAttendanceProvider(child.studentId));
    final term = ref.watch(currentTermProvider);
    final announcements = ref.watch(announcementsListProvider);
    final schoolName = ref.watch(selectedSchoolProvider)?.name;

    final attendanceStats = attendance.maybeWhen(
      data: (list) {
        if (list.isEmpty) return null;
        final present = list.where((a) => a.status == 'present').length;
        final absent = list.where((a) => a.status == 'absent').length;
        final late = list.where((a) => a.status == 'late').length;
        return (
          percent: ((present / list.length) * 100).round(),
          absent: absent,
          late: late,
        );
      },
      orElse: () => null,
    );

    final outstandingTotal = fees.maybeWhen(
      data: (list) => list.fold<double>(0, (sum, i) => sum + i.outstanding),
      orElse: () => 0.0,
    );
    // While fees haven't loaded yet, keep showing the tile rather than
    // guessing it's zero — only hide it once we actually know the balance is 0.
    final showFeeTile = !fees.hasValue || outstandingTotal > 0;
    final nearestDueInvoice = fees.maybeWhen(
      data: (list) {
        final due = list.where((i) => i.outstanding > 0).toList()
          ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
        return due.isEmpty ? null : due.first;
      },
      orElse: () => null,
    );
    final nearestDueDate = nearestDueInvoice != null
        ? DateTime.tryParse(nearestDueInvoice.dueDate)
        : null;

    // The most recent exam result — an actual assessment (not homework), so
    // "type of assessment" (the exam's name) is always known, unlike an
    // assignment which has no such concept.
    final examResults = ref.watch(childExamResultsProvider(child.studentId));
    final latestAssessment = examResults.maybeWhen(
      data: (list) {
        if (list.isEmpty) return null;
        final sorted = [...list]..sort((a, b) => b.date.compareTo(a.date));
        return sorted.first;
      },
      orElse: () => null,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (child.classId != null)
          StudentOfTheMonthBanner(
            classId: child.classId!,
            className: child.className ?? '',
            viewerStudentId: child.studentId,
            onTap: () => context.push(
              Routes.studentOfTheMonth,
              extra: {
                'classId': child.classId!,
                'className': child.className ?? '',
              },
            ),
          ),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.primary,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  StudentAvatar(
                    photoUrl: child.photoUrl,
                    name: child.fullName,
                    size: 44,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          child.fullName,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        Text(
                          [
                            if (child.className != null) child.className!,
                            if (schoolName != null) schoolName,
                          ].join(' · '),
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () =>
                            context.go(Routes.parentAcademics, extra: 3),
                        child: _AttendanceStatCard(
                          stats: attendanceStats,
                          periodLabel: term.maybeWhen(
                            data: (t) => t.termName,
                            orElse: () => null,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: GestureDetector(
                        onTap: () =>
                            context.go(Routes.parentAcademics, extra: 1),
                        child: _GradeStatCard(assessment: latestAssessment),
                      ),
                    ),
                    if (showFeeTile) ...[
                      const SizedBox(width: 10),
                      Expanded(
                        child: _FeeBalanceStatCard(
                          outstanding: outstandingTotal,
                          dueDate: nearestDueDate,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        if (nearestDueInvoice != null) ...[
          const SizedBox(height: 12),
          InkWell(
            onTap: () => context.push(
              Routes.parentPayInvoice,
              extra: {
                'invoice': nearestDueInvoice,
                'studentId': child.studentId,
              },
            ),
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF2F2),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFFCA5A5)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.warning_amber_rounded, color: kErrorColor),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Fee balance outstanding: ₦${outstandingTotal.toStringAsFixed(0)}',
                      style: const TextStyle(
                        color: kErrorColor,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'View & Pay',
                    style: TextStyle(
                      color: kErrorColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: 20),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              "Today's Timetable",
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            TextButton(
              onPressed: () => context.go(Routes.parentAcademics),
              child: const Text('View all'),
            ),
          ],
        ),
        timetable.when(
          loading: () => const Padding(
            padding: EdgeInsets.symmetric(vertical: 20),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (error, _) => ErrorStateView(
            error: error,
            onRetry: () =>
                ref.invalidate(childTimetableProvider(child.studentId)),
            fallbackMessage: 'Could not load the timetable.',
          ),
          data: (periods) {
            final today = todayDayOfWeek();
            final todays = periods.where((p) => p.dayOfWeek == today).toList()
              ..sort((a, b) => a.startTime.compareTo(b.startTime));
            if (todays.isEmpty) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  'No classes scheduled today.',
                  style: TextStyle(color: kGreyColor),
                ),
              );
            }
            return Column(
              children: [
                for (var i = 0; i < todays.length; i++)
                  _TimetableTimelineTile(
                    entry: todays[i],
                    isLast: i == todays.length - 1,
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: 20),
        term.maybeWhen(
          data: (t) {
            if (t.sessionLabel == null || t.termName == null) {
              return const SizedBox.shrink();
            }
            return _RecentGrades(
              studentId: child.studentId,
              academicSession: t.sessionLabel!,
              term: t.termName!,
            );
          },
          orElse: () => const SizedBox.shrink(),
        ),
        _ChildTopStudentsCard(
          key: ValueKey(child.studentId),
          studentId: child.studentId,
          firstName: child.firstName,
        ),
        const SizedBox(height: 20),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Updates',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            TextButton(
              onPressed: () => context.go(Routes.parentCommunication, extra: 1),
              child: const Text('View all'),
            ),
          ],
        ),
        announcements.when(
          loading: () => const SizedBox.shrink(),
          error: (_, __) => const SizedBox.shrink(),
          data: (list) => Column(
            children: list
                .take(2)
                .map((a) => _AnnouncementPreview(announcement: a))
                .toList(),
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}

/// A scannable "what needs you to act" digest across every linked child —
/// not scoped to whichever child is currently selected, since a fee or
/// attendance issue on child #2 shouldn't hide behind child #1 being
/// selected. Hides itself entirely once nothing needs attention.
class _NeedsAttentionSection extends ConsumerWidget {
  const _NeedsAttentionSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final attention = ref.watch(attentionItemsProvider);
    return attention.when(
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
      data: (a) {
        if (a.total == 0) return const SizedBox.shrink();

        final items = <_AttentionItemData>[
          if (a.overdueFeesCount > 0)
            _AttentionItemData(
              icon: Icons.payments_outlined,
              color: kErrorColor,
              label: a.overdueFeesCount == 1
                  ? '1 fee overdue — ₦${a.outstandingFeesAmount.toStringAsFixed(0)} outstanding'
                  : '${a.overdueFeesCount} fees overdue — ₦${a.outstandingFeesAmount.toStringAsFixed(0)} outstanding',
              onTap: () => context.go(Routes.parentFees),
            ),
          if (a.newResults > 0)
            _AttentionItemData(
              icon: Icons.grade_outlined,
              color: const Color(0xFF2563EB),
              label: a.newResults == 1
                  ? '1 new result published'
                  : '${a.newResults} new results published',
              onTap: () => context.go(Routes.parentAcademics, extra: 1),
            ),
          if (a.attendanceIssues > 0)
            _AttentionItemData(
              icon: Icons.event_busy_outlined,
              color: const Color(0xFFD97706),
              label: a.attendanceIssues == 1
                  ? '1 child has a recent attendance issue'
                  : '${a.attendanceIssues} children have a recent attendance issue',
              onTap: () => context.go(Routes.parentAcademics, extra: 3),
            ),
          if (a.announcements > 0)
            _AttentionItemData(
              icon: Icons.campaign_outlined,
              color: const Color(0xFF7C3AED),
              label: a.announcements == 1
                  ? '1 new announcement'
                  : '${a.announcements} new announcements',
              onTap: () => context.go(Routes.parentCommunication, extra: 1),
            ),
          if (a.achievements > 0)
            _AttentionItemData(
              icon: Icons.emoji_events_outlined,
              color: const Color(0xFF059669),
              label: a.achievements == 1
                  ? 'New achievement to celebrate'
                  : '${a.achievements} new achievements to celebrate',
              onTap: () => context.go(Routes.parentAcademics),
            ),
        ];

        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Needs Your Attention',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              for (final item in items)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _AttentionRow(item: item),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _AttentionItemData {
  final IconData icon;
  final Color color;
  final String label;
  final VoidCallback onTap;
  const _AttentionItemData({
    required this.icon,
    required this.color,
    required this.label,
    required this.onTap,
  });
}

class _AttentionRow extends StatelessWidget {
  final _AttentionItemData item;
  const _AttentionRow({required this.item});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: item.onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: item.color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: item.color.withValues(alpha: 0.25)),
        ),
        child: Row(
          children: [
            Icon(item.icon, color: item.color, size: 18),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                item.label,
                style: TextStyle(
                  color: item.color,
                  fontWeight: FontWeight.w600,
                  fontSize: 12.5,
                ),
              ),
            ),
            Icon(Icons.chevron_right, color: item.color, size: 18),
          ],
        ),
      ),
    );
  }
}

class _RecentGrades extends ConsumerWidget {
  final String studentId;
  final String academicSession;
  final String term;
  const _RecentGrades({
    required this.studentId,
    required this.academicSession,
    required this.term,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final report = ref.watch(
      childReportCardProvider((
        studentId: studentId,
        academicSession: academicSession,
        term: term,
      )),
    );
    return report.when(
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
      data: (r) {
        if (r.subjects.isEmpty) return const SizedBox.shrink();
        final top = r.subjects.take(3).toList();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Recent Grades',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                TextButton(
                  onPressed: () => context.go(Routes.parentAcademics),
                  child: const Text('View all'),
                ),
              ],
            ),
            ...top.map(
              (s) => Container(
                margin: const EdgeInsets.only(top: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        s.subjectName,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    Text(
                      '${s.totalScore.toStringAsFixed(0)}%  ${s.grade ?? ''}',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// The translucent sub-card each stat sits in inside the blue child-summary
/// card on Parent Home.
class _StatCard extends StatelessWidget {
  final Widget child;
  const _StatCard({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(12),
      ),
      child: child,
    );
  }
}

class _AttendanceStatCard extends StatelessWidget {
  final ({int percent, int absent, int late})? stats;
  final String? periodLabel;
  const _AttendanceStatCard({required this.stats, required this.periodLabel});

  @override
  Widget build(BuildContext context) {
    final s = stats;
    return _StatCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            s != null ? '${s.percent}%' : '—',
            style: const TextStyle(
              color: Color(0xFF4ADE80),
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
          ),
          if (s != null) ...[
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: s.percent / 100,
                minHeight: 4,
                backgroundColor: Colors.white24,
                color: const Color(0xFF4ADE80),
              ),
            ),
            const SizedBox(height: 6),
          ] else
            const SizedBox(height: 10),
          Text(
            periodLabel != null ? 'Attendance – $periodLabel' : 'Attendance',
            style: const TextStyle(color: Colors.white70, fontSize: 11),
          ),
          if (s != null && (s.absent > 0 || s.late > 0)) ...[
            const SizedBox(height: 2),
            Text(
              [
                if (s.absent > 0) '${s.absent} absent',
                if (s.late > 0) '${s.late} late',
              ].join(' · '),
              style: const TextStyle(
                color: Color(0xFFFCA5A5),
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _GradeStatCard extends StatelessWidget {
  final ChildExamResult? assessment;
  const _GradeStatCard({required this.assessment});

  @override
  Widget build(BuildContext context) {
    final a = assessment;
    return _StatCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            a?.subjectName ?? '—',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          if (a != null)
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  '${a.score.toStringAsFixed(0)}/${a.totalMarks.toStringAsFixed(0)}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  'Grade ${a.grade}',
                  style: const TextStyle(
                    color: Color(0xFF4ADE80),
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ],
            )
          else
            const Text(
              '—',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 15,
              ),
            ),
          const SizedBox(height: 6),
          Text(
            a != null
                ? 'Latest Assessment · ${a.examName}'
                : 'Latest Assessment',
            style: const TextStyle(color: Colors.white70, fontSize: 10),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _FeeBalanceStatCard extends StatelessWidget {
  final double outstanding;
  final DateTime? dueDate;
  const _FeeBalanceStatCard({required this.outstanding, required this.dueDate});

  @override
  Widget build(BuildContext context) {
    return _StatCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '₦${_abbreviate(outstanding)}',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Fee Balance',
            style: TextStyle(color: Colors.white70, fontSize: 11),
          ),
          if (dueDate != null)
            Text(
              'Due ${DateFormat('d MMM yyyy').format(dueDate!)}',
              style: const TextStyle(color: Colors.white70, fontSize: 11),
            ),
        ],
      ),
    );
  }

  String _abbreviate(double amount) {
    if (amount >= 1000000) return '${(amount / 1000000).toStringAsFixed(1)}m';
    if (amount >= 1000) return '${(amount / 1000).toStringAsFixed(1)}k';
    return amount.toStringAsFixed(0);
  }
}

class _TimetableTimelineTile extends StatelessWidget {
  final StudentTimetableEntry entry;
  final bool isLast;
  const _TimetableTimelineTile({required this.entry, required this.isLast});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final isNow = entry.isNow(now);
    final isPast = entry.isPast(now);
    final dotColor = isNow
        ? kErrorColor
        : (isPast
              ? const Color(0xFF94A3B8)
              : Theme.of(context).colorScheme.primary);
    final statusLabel = isNow ? 'Now' : (isPast ? 'Done' : 'Upcoming');

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Container(
                width: 12,
                height: 12,
                margin: const EdgeInsets.only(top: 4),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: dotColor,
                  border: isNow
                      ? Border.all(
                          color: dotColor.withValues(alpha: 0.3),
                          width: 4,
                        )
                      : null,
                ),
              ),
              if (!isLast)
                Expanded(
                  child: Container(width: 2, color: const Color(0xFFE2E8F0)),
                ),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 16),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            entry.subjectName,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${entry.startTime.substring(0, 5)}–${entry.endTime.substring(0, 5)}',
                            style: const TextStyle(
                              color: kGreyColor,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      statusLabel,
                      style: TextStyle(
                        color: dotColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AnnouncementPreview extends StatelessWidget {
  final AnnouncementSummary announcement;
  const _AnnouncementPreview({required this.announcement});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          Icon(
            Icons.campaign_outlined,
            color: Theme.of(context).colorScheme.primary,
            size: 18,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  announcement.title,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  _timeAgo(announcement.createdAt),
                  style: const TextStyle(color: kGreyColor, fontSize: 11),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _timeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inHours < 1) return '${diff.inMinutes}m ago';
    if (diff.inDays < 1) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }
}

/// "Top students in [child]'s school" for one quiz subject, with the child's
/// own rank highlighted. Hidden when the plan has no quizzes or there are no
/// quiz subjects yet.
class _ChildTopStudentsCard extends ConsumerStatefulWidget {
  final String studentId;
  final String firstName;
  const _ChildTopStudentsCard({
    super.key,
    required this.studentId,
    required this.firstName,
  });

  @override
  ConsumerState<_ChildTopStudentsCard> createState() =>
      _ChildTopStudentsCardState();
}

class _ChildTopStudentsCardState extends ConsumerState<_ChildTopStudentsCard> {
  String? _subject;

  @override
  Widget build(BuildContext context) {
    final hasQuizzes = ref
        .watch(planFeaturesProvider)
        .maybeWhen(
          data: (f) => f.contains(kFeatureQuizzes),
          orElse: () => false,
        );
    if (!hasQuizzes) return const SizedBox.shrink();

    final subjects = ref.watch(quizSubjectsProvider).asData?.value ?? const [];
    if (subjects.isEmpty) return const SizedBox.shrink();

    final tags = subjects.map((s) => s.subjectTag).toList();
    final selected = tags.contains(_subject) ? _subject! : tags.first;

    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: SchoolTopStudentsPanel(
          subjects: tags,
          selected: selected,
          onSelect: (tag) => setState(() => _subject = tag),
          limit: 5,
          childStudentId: widget.studentId,
          childName: widget.firstName,
        ),
      ),
    );
  }
}
