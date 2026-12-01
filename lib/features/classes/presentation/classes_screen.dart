import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../app/routes.dart';
import '../../../app/theme.dart';
import '../../../shared/widgets/app_bottom_nav.dart';
import '../../../shared/widgets/error_state_view.dart';
import '../../../shared/widgets/schedule_card.dart';
import '../../../shared/widgets/schedule_tile.dart';
import '../../attendance/presentation/select_class_sheet.dart';
import '../../home/data/home_repository.dart';
import '../../online_class/data/join_live_class.dart';
import '../../online_class/data/session_lookup.dart';
import '../data/classes_repository.dart';

/// The Classes tab — today's schedule (same shape as Home's) plus quick
/// entry points into lesson prep and the JSS/SSS class-list picker.
class ClassesScreen extends ConsumerWidget {
  const ClassesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final schedule = ref.watch(todayScheduleProvider);

    return Scaffold(
      bottomNavigationBar: const AppBottomNav(current: AppTab.classes),
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Classes'),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(24),
          child: Padding(
            padding: EdgeInsets.only(left: 16, right: 16, bottom: 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Manage your classes, schedules, and students.',
                style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(todayScheduleProvider.future),
        child: schedule.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => ListView(
            children: [
              Padding(
                padding: const EdgeInsets.all(32),
                child: ErrorStateView(
                  error: error,
                  onRetry: () => ref.invalidate(todayScheduleProvider),
                  fallbackMessage: 'Could not load your schedule right now.',
                ),
              ),
            ],
          ),
          data: (periods) {
            final dateLine = DateFormat('EEEE, d MMMM yyyy').format(DateTime.now());
            final homeroom = ref.watch(homeroomClassNameProvider);
            final classIdsKey = sessionLookupKey(periods.map((p) => p.classId));
            final sessionLookup = ref.watch(sessionLookupProvider(classIdsKey)).value ?? {};

            return ListView(
              padding: const EdgeInsets.symmetric(horizontal: 25, vertical: 16),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _QuickActionCard(
                        icon: Icons.edit,
                        label: 'Prepare Lesson',
                        onTap: () => showSelectClassSheet(
                          context,
                          periods,
                          subtitle: 'Choose a class to prepare a lesson for',
                          sessionLookup: sessionLookup,
                          onSelect: (ctx, p) => ctx.push(
                            Routes.classOverview,
                            extra: {
                              'classId': p.classId,
                              'className': p.className,
                              'subjectId': p.subjectId,
                              'subjectName': p.subjectName,
                              'room': p.room,
                            },
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _QuickActionCard(
                        icon: Icons.list_alt,
                        label: 'Class list',
                        onTap: () => context.push(Routes.classList),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                ScheduleCard(
                  title: "Today's Classes",
                  subtitle: homeroom.value != null ? '$dateLine · ${homeroom.value}' : dateLine,
                  child: periods.where((p) => p.isClass).isEmpty
                      ? const Padding(
                          padding: EdgeInsets.symmetric(vertical: 16),
                          child: Text('No classes scheduled today.', style: TextStyle(color: kGreyColor)),
                        )
                      : Column(
                          children: periods.map((p) {
                            final session = sessionLookup['${p.classId}|${p.subjectId}'];
                            return ScheduleTile(
                              period: p,
                              liveButtonLabel: 'Join',
                              onLiveButtonTap: () => joinLiveClassForPeriod(context, ref, p),
                              isOnline: session != null,
                              isLive: session?.status == 'live',
                            );
                          }).toList(),
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _QuickActionCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _QuickActionCard({required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 22),
        decoration: BoxDecoration(
          color: const Color(0xFFF0F0F0),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          children: [
            Icon(icon, color: const Color(0xFF13549C), size: 26),
            const SizedBox(height: 8),
            Text(label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
          ],
        ),
      ),
    );
  }
}
