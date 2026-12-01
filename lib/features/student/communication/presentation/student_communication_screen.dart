import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../app/routes.dart';
import '../../../../app/theme.dart';
import '../../../../shared/widgets/error_state_view.dart';
import '../../../../shared/widgets/student_bottom_nav.dart';
import '../../../communication/data/communication_models.dart';
import '../../../communication/data/communication_repository.dart';

class StudentCommunicationScreen extends StatefulWidget {
  const StudentCommunicationScreen({super.key});

  @override
  State<StudentCommunicationScreen> createState() => _StudentCommunicationScreenState();
}

class _StudentCommunicationScreenState extends State<StudentCommunicationScreen> with SingleTickerProviderStateMixin {
  late final _tabController = TabController(length: 2, vsync: this);

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: const StudentBottomNav(current: StudentTab.communication),
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Communication'),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: const [Tab(text: 'Announcements'), Tab(text: 'Notifications')],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: const [_AnnouncementsTab(), _NotificationPrefsTab()],
      ),
    );
  }
}

class _AnnouncementsTab extends ConsumerWidget {
  const _AnnouncementsTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final announcements = ref.watch(announcementsListProvider);

    return announcements.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => Center(
        child: ErrorStateView(
          error: error,
          onRetry: () => ref.invalidate(announcementsListProvider),
          fallbackMessage: 'Could not load announcements right now.',
        ),
      ),
      data: (list) {
        if (list.isEmpty) {
          return const Center(child: Text('No announcements yet.', style: TextStyle(color: kGreyColor)));
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: list.length,
          itemBuilder: (context, index) {
            final a = list[index];
            return _AnnouncementTile(announcement: a);
          },
        );
      },
    );
  }
}

class _AnnouncementTile extends StatelessWidget {
  final AnnouncementSummary announcement;
  const _AnnouncementTile({required this.announcement});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFE2E8F0))),
      child: ListTile(
        leading: CircleAvatar(backgroundColor: const Color(0xFFEAF2FB), child: Icon(Icons.campaign_outlined, color: Theme.of(context).colorScheme.primary)),
        title: Text(announcement.title, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text('${announcement.posterName} · ${DateFormat('MMM d').format(announcement.createdAt)}', style: const TextStyle(color: kGreyColor, fontSize: 12)),
        onTap: () => context.push(Routes.announcementDetail, extra: {'announcementId': announcement.id}),
      ),
    );
  }
}

class _NotificationPrefsTab extends StatefulWidget {
  const _NotificationPrefsTab();

  @override
  State<_NotificationPrefsTab> createState() => _NotificationPrefsTabState();
}

const _kPrefsKeys = [
  ('new_announcements', 'New Announcements', 'School-wide and class notices'),
  ('direct_messages', 'Direct Messages', 'Messages from teachers'),
  ('assignment_reminders', 'Assignment Reminders', '24-hour due date reminders'),
  ('exam_alerts', 'Exam Alerts', 'Upcoming exam countdowns'),
  ('result_published', 'Result Published', 'When a teacher releases grades'),
];

class _NotificationPrefsTabState extends State<_NotificationPrefsTab> {
  final Map<String, bool> _values = {for (final k in _kPrefsKeys) k.$1: true};
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      for (final k in _kPrefsKeys) {
        _values[k.$1] = prefs.getBool('notif_pref_${k.$1}') ?? true;
      }
      _loaded = true;
    });
  }

  Future<void> _toggle(String key, bool value) async {
    setState(() => _values[key] = value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('notif_pref_$key', value);
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) return const Center(child: CircularProgressIndicator());
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFFE2E8F0))),
          child: Column(
            children: [
              for (var i = 0; i < _kPrefsKeys.length; i++) ...[
                SwitchListTile(
                  title: Text(_kPrefsKeys[i].$2, style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text(_kPrefsKeys[i].$3, style: const TextStyle(color: kGreyColor, fontSize: 12)),
                  value: _values[_kPrefsKeys[i].$1] ?? true,
                  onChanged: (v) => _toggle(_kPrefsKeys[i].$1, v),
                ),
                if (i != _kPrefsKeys.length - 1) const Divider(height: 1),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: const Color(0xFFEAF2FB), borderRadius: BorderRadius.circular(12)),
          child: Row(
            children: [
              Icon(Icons.info_outline, color: Theme.of(context).colorScheme.primary, size: 18),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Notifications are sent by your school. Your device notification settings must also allow this app to send alerts.',
                  style: TextStyle(color: Theme.of(context).colorScheme.primary, fontSize: 12),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
