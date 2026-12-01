import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../app/routes.dart';
import '../../../app/theme.dart';
import '../../../core/storage/school_storage.dart';
import '../../../shared/widgets/app_bottom_nav.dart';
import '../../../shared/widgets/error_state_view.dart';
import '../../../shared/widgets/initials_avatar.dart';
import '../../../shared/widgets/schedule_card.dart';
import '../../../shared/widgets/schedule_tile.dart';
import '../../../shared/widgets/school_badge.dart';
import '../../../core/models/stored_user.dart';
import '../../auth/data/auth_controller.dart';
import '../../auth/presentation/set_password_prompt.dart';
import '../../attendance/presentation/select_class_sheet.dart';
import '../../online_class/data/join_live_class.dart';
import '../../online_class/data/online_class_models.dart';
import '../../online_class/data/session_lookup.dart';
import '../../student/home/data/student_home_models.dart' show kWeekdayOrder;
import '../data/home_models.dart';
import '../data/home_repository.dart';
import '../../../core/location/current_position.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dashboard = ref.watch(homeDashboardProvider);
    final user = ref.watch(authControllerProvider).value;
    final school = ref.watch(selectedSchoolProvider);

    if (user?.mustChangePassword == true && !ref.read(passwordPromptShownProvider)) {
      ref.read(passwordPromptShownProvider.notifier).state = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) showSetPasswordPrompt(context);
      });
    }

    return Scaffold(
      bottomNavigationBar: const AppBottomNav(current: AppTab.home),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () => ref.refresh(homeDashboardProvider.future),
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 25, vertical: 16),
            children: [
              Row(
                children: [
                  SchoolBadge(school: school, borderRadius: 12),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      school?.name ?? 'Vecion',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0A2D53),
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  InkWell(
                    onTap: () => context.push(Routes.notifications),
                    child: Container(
                      decoration: const BoxDecoration(
                        color: Color(0xFFE8E8E8),
                        shape: BoxShape.circle,
                      ),
                      child: const Padding(
                        padding: EdgeInsets.all(6.0),
                        child: Icon(Icons.notifications_outlined, color: kGreyColor, size: 18),
                      ),
                    ),
                  ),
                  SizedBox(width: 5),
                  InkWell(
                    onTap: () => context.go(Routes.profile),
                    borderRadius: BorderRadius.circular(999),
                    child: InitialsAvatar(
                      name: user?.fullName ?? '?',
                      size: 36,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              dashboard.when(
                loading: () => const Padding(
                  padding: EdgeInsets.symmetric(vertical: 80),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (error, _) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 40),
                  child: ErrorStateView(
                    error: error,
                    onRetry: () => ref.invalidate(homeDashboardProvider),
                    fallbackMessage: 'Could not load your dashboard right now.',
                  ),
                ),
                data: (data) =>
                    _HomeBody(data: data, user: user, greeting: _greeting()),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HomeBody extends ConsumerWidget {
  final HomeDashboard data;
  final StoredUser? user;
  final String greeting;

  const _HomeBody({
    required this.data,
    required this.user,
    required this.greeting,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final term = data.currentTerm;
    final dateLine = DateFormat('EEEE, d MMMM yyyy').format(DateTime.now());
    final termLine = (term.termName != null && term.sessionLabel != null)
        ? ' · ${term.termName} ${term.sessionLabel}'
        : '';
    final classIdsKey = sessionLookupKey(data.todaySchedule.map((p) => p.classId));
    final sessionLookup = ref.watch(sessionLookupProvider(classIdsKey)).value ?? {};
    final showingToday = ref.watch(homeShowingTodayProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$greeting, ${user?.firstName ?? 'there'}',
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        Text(
          '$dateLine$termLine',
          style: const TextStyle(color: Color(0xff808080), fontSize: 13),
        ),
        const SizedBox(height: 18),
        _NextClassCard(schedule: data.todaySchedule, sessionLookup: sessionLookup),
        const SizedBox(height: 16),
        _ClockCard(status: data.clockStatus),
        const SizedBox(height: 16),
        _StatsRow(stats: data.stats),
        const SizedBox(height: 16),
        ScheduleCard(
          title: 'Quick Actions',
          child: _QuickActions(schedule: data.todaySchedule),
        ),
        const SizedBox(height: 16),
        ScheduleCard(
          title: showingToday ? "Today's Classes" : 'This Week',
          subtitle: data.homeroomClassName != null
              ? '$dateLine · ${data.homeroomClassName}'
              : dateLine,
          trailing: const _TodayWeekToggle(),
          child: showingToday
              ? Column(
                  children: data.todaySchedule.map((p) {
                    final session = sessionLookup['${p.classId}|${p.subjectId}'];
                    return ScheduleTile(
                      period: p,
                      liveButtonLabel: 'Begin Class Now',
                      onLiveButtonTap: () => joinLiveClassForPeriod(context, ref, p),
                      isOnline: session != null,
                      isLive: session?.status == 'live',
                    );
                  }).toList(),
                )
              : _WeekSchedule(sessionLookup: sessionLookup),
        ),
        const SizedBox(height: 16),
        ScheduleCard(
          title: 'Announcements',
          trailing: TextButton(
            onPressed: () => context.go(Routes.communication, extra: 1),
            child: const Text('View all'),
          ),
          child: data.announcements.isEmpty
              ? const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    'No announcements yet.',
                    style: TextStyle(color: kGreyColor),
                  ),
                )
              : Column(
                  children: data.announcements.map((a) => _AnnouncementTile(announcement: a)).toList(),
                ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}

class _TodayWeekToggle extends ConsumerWidget {
  const _TodayWeekToggle();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final showingToday = ref.watch(homeShowingTodayProvider);

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _toggleChip(context, 'Today', showingToday, () => ref.read(homeShowingTodayProvider.notifier).state = true),
          _toggleChip(context, 'Week', !showingToday, () => ref.read(homeShowingTodayProvider.notifier).state = false),
        ],
      ),
    );
  }

  Widget _toggleChip(BuildContext context, String label, bool selected, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? Theme.of(context).colorScheme.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : kGreyColor,
          ),
        ),
      ),
    );
  }
}

const _kDayLabels = {
  'monday': 'Monday',
  'tuesday': 'Tuesday',
  'wednesday': 'Wednesday',
  'thursday': 'Thursday',
  'friday': 'Friday',
  'saturday': 'Saturday',
};

class _WeekSchedule extends ConsumerWidget {
  final Map<String, ClassroomSessionInfo> sessionLookup;
  const _WeekSchedule({required this.sessionLookup});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final week = ref.watch(weekScheduleProvider);

    return week.when(
      loading: () => const Padding(
        padding: EdgeInsets.symmetric(vertical: 20),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (error, _) => ErrorStateView(
        error: error,
        onRetry: () => ref.invalidate(weekScheduleProvider),
        fallbackMessage: 'Could not load the week schedule.',
      ),
      data: (byDay) {
        final today = kWeekdayOrder[(DateTime.now().weekday - 1).clamp(0, 5)];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final day in kWeekdayOrder) ...[
              Padding(
                padding: const EdgeInsets.only(top: 8, bottom: 8),
                child: Text(
                  _kDayLabels[day] ?? day,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: day == today ? Theme.of(context).colorScheme.primary : Colors.black87,
                  ),
                ),
              ),
              if ((byDay[day] ?? const []).where((p) => p.isClass).isEmpty)
                const Padding(
                  padding: EdgeInsets.only(bottom: 8),
                  child: Text('No classes scheduled.', style: TextStyle(color: kGreyColor, fontSize: 12)),
                )
              else
                ...(byDay[day] ?? const []).map((p) {
                  final session = sessionLookup['${p.classId}|${p.subjectId}'];
                  return ScheduleTile(
                    period: p,
                    liveButtonLabel: 'Begin Class Now',
                    onLiveButtonTap: () => joinLiveClassForPeriod(context, ref, p),
                    isOnline: session != null,
                    isLive: session?.status == 'live',
                  );
                }),
            ],
          ],
        );
      },
    );
  }
}

class _NextClassCard extends StatelessWidget {
  final List<SchedulePeriod> schedule;
  final Map<String, ClassroomSessionInfo> sessionLookup;
  const _NextClassCard({required this.schedule, required this.sessionLookup});

  String _countdown(SchedulePeriod target, DateTime now) {
    if (target.isNow(now)) return 'Live now';
    final parts = target.startTime.split(':');
    final start = DateTime(
      now.year,
      now.month,
      now.day,
      int.parse(parts[0]),
      int.parse(parts[1]),
    );
    final diff = start.difference(now);
    if (diff.inMinutes < 60) return 'Starts in ${diff.inMinutes} mins';
    return 'Starts at ${target.startTime.substring(0, 5)}';
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final classPeriods = schedule.where((p) => p.isClass).toList();
    final current = classPeriods.where((p) => p.isNow(now)).toList();
    final upcoming = classPeriods.where((p) => !p.isPast(now)).toList();
    final target = current.isNotEmpty
        ? current.first
        : (upcoming.isNotEmpty ? upcoming.first : null);

    final session = target != null ? sessionLookup['${target.classId}|${target.subjectId}'] : null;
    final isOnline = session != null;

    if (target == null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(18),
        ),
        child: const Text(
          'No more classes scheduled for today.',
          style: TextStyle(color: kGreyColor),
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: kCtaBlue,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Your Next Class',
            style: TextStyle(
              color: Colors.white70,
              fontWeight: FontWeight.w500,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            target.subjectName ?? '',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${target.startTime.substring(0, 5)}–${target.endTime.substring(0, 5)} | ${_countdown(target, now)}',
            style: const TextStyle(color: Colors.white70, fontSize: 13),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFF4291E8),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              isOnline ? 'Online' : 'Physical',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ClockCard extends ConsumerStatefulWidget {
  final ClockStatus status;
  const _ClockCard({required this.status});

  @override
  ConsumerState<_ClockCard> createState() => _ClockCardState();
}

class _ClockCardState extends ConsumerState<_ClockCard> {
  bool _busy = false;

  Future<void> _handleTap() async {
    setState(() => _busy = true);
    final repo = ref.read(homeRepositoryProvider);
    try {
      if (widget.status.clockedIn) {
        await repo.clockOut();
      } else {
        final position = await getCurrentPosition();
        await repo.clockIn(latitude: position.latitude, longitude: position.longitude);
      }
      ref.invalidate(homeDashboardProvider);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e is Exception ? e.toString().replaceFirst('Exception: ', '') : 'Something went wrong.')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final clockedIn = widget.status.clockedIn;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Attendance', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                const SizedBox(height: 2),
                Text(
                  clockedIn && widget.status.clockInTime != null
                      ? 'Clocked in at ${DateFormat('h:mm a').format(DateTime.parse(widget.status.clockInTime!).toLocal())}'
                      : widget.status.clockOutTime != null
                          ? 'Clocked out today'
                          : "You haven't clocked in today",
                  style: const TextStyle(color: kGreyColor, fontSize: 12),
                ),
              ],
            ),
          ),
          ElevatedButton(
            onPressed: _busy ? null : _handleTap,
            child: Text(_busy ? 'Please wait…' : (clockedIn ? 'Clock Out' : 'Clock In')),
          ),
        ],
      ),
    );
  }
}

class _StatsRow extends StatelessWidget {
  final DashboardStats stats;
  const _StatsRow({required this.stats});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _StatCard(
            label: "Today's classes",
            value: '${stats.totalClasses}',
            accent: Theme.of(context).colorScheme.primary,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _StatCard(
            label: 'Pending grades',
            value: '${stats.pendingGradesCount}',
            accent: const Color(0xFF059669),
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final Color accent;
  const _StatCard({
    required this.label,
    required this.value,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border(left: BorderSide(color: accent, width: 4)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: Color(0xff808080),
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickActions extends StatelessWidget {
  final List<SchedulePeriod> schedule;
  const _QuickActions({required this.schedule});

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 1.7,
      children: [
        _ActionCard(
          icon: Icons.create_new_folder,
          label: 'Create assignment',
          onTap: () => context.push(Routes.assignmentCreate),
        ),
        _ActionCard(
          icon: Icons.description,
          label: 'Grade assignments',
          onTap: () => context.go(Routes.academics),
        ),
        _ActionCard(
          icon: Icons.groups,
          label: 'Mark attendance',
          onTap: () => showSelectClassSheet(context, schedule),
        ),
        _ActionCard(
          icon: Icons.layers_outlined,
          label: 'Question Bank',
          onTap: () => context.push(Routes.questionBank),
        ),
      ],
    );
  }
}

class _ActionCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _ActionCard({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFFF0F0F0),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: const Color(0xFF13549C), size: 26),
            const SizedBox(height: 8),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}

class _AnnouncementTile extends StatelessWidget {
  final Announcement announcement;
  const _AnnouncementTile({required this.announcement});

  String _relativeTime(String? iso) {
    if (iso == null) return '';
    final date = DateTime.tryParse(iso);
    if (date == null) return '';
    final diff = DateTime.now().difference(date);
    if (diff.inHours < 1) return '${diff.inMinutes} mins ago';
    if (diff.inHours < 24) return '${diff.inHours} hours ago';
    if (diff.inDays == 1) return 'Yesterday';
    return DateFormat('MMM d').format(date);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: const Color(0xFF4F46E5).withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(
              Icons.campaign_outlined,
              color: Color(0xFF4F46E5),
              size: 16,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  announcement.title,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  _relativeTime(announcement.createdAt),
                  style: const TextStyle(color: kGreyColor, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
