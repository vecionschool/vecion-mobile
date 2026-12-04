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
import '../../../../shared/widgets/school_badge.dart';
import '../../../../shared/widgets/student_bottom_nav.dart';
import '../../../auth/data/auth_controller.dart';
import '../../../auth/presentation/set_password_prompt.dart';
import '../../../communication/data/communication_models.dart';
import '../../../communication/data/communication_repository.dart';
import '../../../home/data/home_models.dart' show SchedulePeriod;
import '../../../online_class/data/join_live_class.dart' show joinLiveClassForPeriod;
import '../../academics/data/student_academics_models.dart';
import '../../academics/data/student_academics_repository.dart';
import '../../learning/data/learning_repository.dart';
import '../../learning/presentation/widgets/school_top_students.dart';
import '../../profile/data/student_profile_repository.dart';
import '../data/student_home_models.dart';
import '../data/student_home_repository.dart';

class StudentHomeScreen extends ConsumerWidget {
  const StudentHomeScreen({super.key});

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider).value;
    final school = ref.watch(selectedSchoolProvider);

    if (user?.mustChangePassword == true && !ref.read(passwordPromptShownProvider)) {
      ref.read(passwordPromptShownProvider.notifier).state = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) showSetPasswordPrompt(context);
      });
    }

    return Scaffold(
      bottomNavigationBar: const StudentBottomNav(current: StudentTab.home),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(myTimetableProvider);
            ref.invalidate(myAssignmentsAsStudentProvider);
            ref.invalidate(myExamsProvider);
            ref.invalidate(myStudentProfileProvider);
            ref.invalidate(quizSubjectsProvider);
            ref.invalidate(schoolTopStudentsProvider);
          },
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 25, vertical: 16),
            children: [
              Row(
                children: [
                  SchoolBadge(school: school),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      school?.name ?? 'Vecion',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  InkWell(
                    onTap: () => context.push(Routes.notifications),
                    child: Container(
                      decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(999)),
                      child: const Padding(
                        padding: EdgeInsets.all(5),
                        child: Icon(Icons.notifications_outlined),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Text('${_greeting()}, ${user?.firstName ?? 'there'}', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              const SizedBox(height: 18),
              _StudentHomeBody(),
            ],
          ),
        ),
      ),
    );
  }
}

class _StudentHomeBody extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(myStudentProfileProvider);
    final timetable = ref.watch(myTimetableProvider);
    final assignments = ref.watch(myAssignmentsAsStudentProvider);
    final exams = ref.watch(myExamsProvider);
    final term = ref.watch(currentTermProvider);
    final announcements = ref.watch(announcementsListProvider);
    final attendance = ref.watch(myAttendanceHistoryProvider);

    final dateLine = DateFormat('EEEE, d MMMM yyyy').format(DateTime.now());

    return profile.when(
      loading: () => const Padding(padding: EdgeInsets.symmetric(vertical: 80), child: Center(child: CircularProgressIndicator())),
      error: (error, _) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 40),
        child: Center(
          child: ErrorStateView(
            error: error,
            onRetry: () => ref.invalidate(myStudentProfileProvider),
            fallbackMessage: 'Could not load your dashboard right now.',
          ),
        ),
      ),
      data: (p) {
        final termLine = term.maybeWhen(
          data: (t) => (t.termName != null && t.sessionLabel != null) ? ' · ${t.termName} ${t.sessionLabel}' : '',
          orElse: () => '',
        );
        final attendancePercent = attendance.maybeWhen(
          data: (list) {
            if (list.isEmpty) return null;
            final present = list.where((a) => a.status == 'present').length;
            return ((present / list.length) * 100).round();
          },
          orElse: () => null,
        );

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('$dateLine$termLine${p.className != null ? ' · ${p.className}' : ''}', style: const TextStyle(color: kGreyColor, fontSize: 13)),
            if (attendancePercent != null) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(color: const Color(0xFFECFDF5), borderRadius: BorderRadius.circular(999)),
                child: Text('$attendancePercent% attendance', style: const TextStyle(color: Color(0xFF059669), fontWeight: FontWeight.w600, fontSize: 12)),
              ),
            ],
            const SizedBox(height: 16),
            timetable.when(
              loading: () => const SizedBox(height: 140, child: Center(child: CircularProgressIndicator())),
              error: (_, __) => const SizedBox.shrink(),
              data: (periods) => _NextClassCard(periods: periods),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _StatCard(
                    count: assignments.maybeWhen(
                      data: (list) => list.where((a) => !a.isSubmitted && !a.isOverdue).length,
                      orElse: () => 0,
                    ),
                    label: 'Due Assignment',
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _StatCard(
                    count: exams.maybeWhen(data: (list) => list.where((e) => !e.isTaken).length, orElse: () => 0),
                    label: 'Upcoming Test',
                    color: const Color(0xFF059669),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _StatCard(
                    count: exams.maybeWhen(data: (list) => list.where((e) => e.isTaken).length, orElse: () => 0),
                    label: 'Results Available',
                    color: const Color(0xFFDC2626),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("Today's Timetable", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    Text('$dateLine${p.className != null ? ' · ${p.className}' : ''}', style: const TextStyle(color: kGreyColor, fontSize: 12)),
                  ],
                ),
                TextButton(onPressed: () => context.go(Routes.studentAcademics), child: const Text('View all')),
              ],
            ),
            const SizedBox(height: 12),
            timetable.when(
              loading: () => const SizedBox.shrink(),
              error: (error, _) => ErrorStateView(
                error: error,
                onRetry: () => ref.invalidate(myTimetableProvider),
                fallbackMessage: 'Could not load your timetable.',
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
              data: (periods) {
                final today = todayDayOfWeek();
                final todays = periods.where((p) => p.dayOfWeek == today).toList()
                  ..sort((a, b) => a.startTime.compareTo(b.startTime));
                if (todays.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Text('No classes scheduled today.', style: TextStyle(color: kGreyColor)),
                  );
                }
                return Column(children: todays.map((e) => _TimetableTile(entry: e)).toList());
              },
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Due Assignments & Test', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                TextButton(onPressed: () => context.go(Routes.studentAcademics), child: const Text('View all')),
              ],
            ),
            assignments.when(
              loading: () => const SizedBox.shrink(),
              error: (_, __) => const SizedBox.shrink(),
              data: (list) {
                final due = list.where((a) => !a.isSubmitted).take(3).toList();
                if (due.isEmpty) {
                  return const Padding(padding: EdgeInsets.symmetric(vertical: 8), child: Text('No due assignments.', style: TextStyle(color: kGreyColor)));
                }
                return Column(children: due.map((a) => _DueAssignmentTile(assignment: a)).toList());
              },
            ),
            const _TopStudentsCard(),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Announcements', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                TextButton(onPressed: () => context.go(Routes.studentCommunication), child: const Text('View all')),
              ],
            ),
            announcements.when(
              loading: () => const SizedBox.shrink(),
              error: (_, __) => const SizedBox.shrink(),
              data: (list) => Column(children: list.take(2).map((a) => _AnnouncementPreview(announcement: a)).toList()),
            ),
            const SizedBox(height: 24),
          ],
        );
      },
    );
  }
}

class _NextClassCard extends ConsumerWidget {
  final List<StudentTimetableEntry> periods;
  const _NextClassCard({required this.periods});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = DateTime.now();
    final today = todayDayOfWeek();
    final todays = periods.where((p) => p.dayOfWeek == today).toList()..sort((a, b) => a.startTime.compareTo(b.startTime));
    final current = todays.where((p) => p.isNow(now)).toList();
    final upcoming = todays.where((p) => !p.isPast(now)).toList();
    final target = current.isNotEmpty ? current.first : (upcoming.isNotEmpty ? upcoming.first : null);

    if (target == null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(color: const Color(0xFFF8FAFC), borderRadius: BorderRadius.circular(18)),
        child: const Text('No more classes scheduled for today.', style: TextStyle(color: kGreyColor)),
      );
    }

    final teachers = ref.watch(mySubjectTeachersProvider);
    final teacherName = teachers.maybeWhen(
      data: (list) {
        final match = list.where((t) => t.subjectId == target.subjectId);
        return match.isNotEmpty ? match.first.teacherName : null;
      },
      orElse: () => null,
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(color: Theme.of(context).colorScheme.primary, borderRadius: BorderRadius.circular(18)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(current.isNotEmpty ? 'Live now' : 'Next Class', style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Text(target.subjectName, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text(
            '${teacherName ?? ''}${teacherName != null ? ' · ' : ''}${target.startTime.substring(0, 5)}–${target.endTime.substring(0, 5)}',
            style: const TextStyle(color: Colors.white70, fontSize: 13),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.white, foregroundColor: Theme.of(context).colorScheme.primary),
              onPressed: current.isNotEmpty
                  ? () => joinLiveClassForPeriod(
                        context,
                        ref,
                        SchedulePeriod(
                          periodNumber: 0,
                          startTime: target.startTime,
                          endTime: target.endTime,
                          type: 'class',
                          subjectId: target.subjectId,
                          subjectName: target.subjectName,
                          classId: target.classId,
                          className: target.className,
                          room: target.room,
                        ),
                      )
                  : null,
              icon: const Icon(Icons.videocam, size: 18),
              label: Text(current.isNotEmpty ? 'Join Class Now' : 'Starts at ${target.startTime.substring(0, 5)}'),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final int count;
  final String label;
  final Color color;
  const _StatCard({required this.count, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border(left: BorderSide(color: color, width: 4)),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 6, offset: const Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$count', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text(label, style: const TextStyle(color: kGreyColor, fontSize: 11)),
        ],
      ),
    );
  }
}

class _TimetableTile extends StatelessWidget {
  final StudentTimetableEntry entry;
  const _TimetableTile({required this.entry});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final isNow = entry.isNow(now);
    final isPast = entry.isPast(now);
    final accent = isNow ? const Color(0xFFDC2626) : (isPast ? const Color(0xFFCBD5E1) : Theme.of(context).colorScheme.primary);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border(left: BorderSide(color: accent, width: 4)),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 6, offset: const Offset(0, 2))],
      ),
      child: Row(
        children: [
          Text('${entry.startTime.substring(0, 5)}–${entry.endTime.substring(0, 5)}', style: const TextStyle(color: kGreyColor, fontSize: 12)),
          const SizedBox(width: 12),
          Expanded(child: Text(entry.subjectName, style: const TextStyle(fontWeight: FontWeight.w600))),
          if (isNow) const Icon(Icons.circle, color: Color(0xFFDC2626), size: 8),
        ],
      ),
    );
  }
}

class _DueAssignmentTile extends StatelessWidget {
  final StudentAssignment assignment;
  const _DueAssignmentTile({required this.assignment});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFE2E8F0))),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(assignment.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                Text('${assignment.subjectName} · Due ${DateFormat('MMM d').format(assignment.deadline)}', style: const TextStyle(color: kGreyColor, fontSize: 12)),
              ],
            ),
          ),
          ElevatedButton(
            onPressed: () => context.push(Routes.studentAssignmentSubmit, extra: {'assignment': assignment}),
            child: const Text('Submit'),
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
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFE2E8F0))),
      child: Row(
        children: [
          Icon(Icons.campaign_outlined, color: Theme.of(context).colorScheme.primary, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(announcement.title, style: const TextStyle(fontWeight: FontWeight.w600), maxLines: 1, overflow: TextOverflow.ellipsis),
                Text(_timeAgo(announcement.createdAt), style: const TextStyle(color: kGreyColor, fontSize: 11)),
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

/// "Top students in your school" on the dashboard: a short list (top 3 plus
/// the student's own position) for one quiz subject at a time. Hidden when
/// the school's plan has no quizzes or there are no quiz subjects yet.
class _TopStudentsCard extends ConsumerStatefulWidget {
  const _TopStudentsCard();

  @override
  ConsumerState<_TopStudentsCard> createState() => _TopStudentsCardState();
}

class _TopStudentsCardState extends ConsumerState<_TopStudentsCard> {
  String? _subject;

  @override
  Widget build(BuildContext context) {
    final hasQuizzes = ref.watch(planFeaturesProvider).maybeWhen(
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
          limit: 3,
          onSeeAll: () => context.go('${Routes.studentLearning}?tab=quiz'),
        ),
      ),
    );
  }
}

