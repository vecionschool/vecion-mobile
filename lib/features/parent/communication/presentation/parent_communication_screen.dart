import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../app/routes.dart';
import '../../../../app/theme.dart';
import '../../../../shared/widgets/error_state_view.dart';
import '../../../../shared/widgets/initials_avatar.dart';
import '../../../../shared/widgets/parent_bottom_nav.dart';
import '../../../communication/data/communication_models.dart';
import '../../../communication/data/communication_repository.dart';
import '../../../notifications/data/notifications_repository.dart';
import '../../shared/parent_section_header.dart';
import '../../shared/parent_top_bar.dart';

class ParentCommunicationScreen extends ConsumerStatefulWidget {
  final int initialTabIndex;
  const ParentCommunicationScreen({super.key, this.initialTabIndex = 0});

  @override
  ConsumerState<ParentCommunicationScreen> createState() =>
      _ParentCommunicationScreenState();
}

class _ParentCommunicationScreenState
    extends ConsumerState<ParentCommunicationScreen>
    with SingleTickerProviderStateMixin {
  late final _tabController = TabController(
    length: 3,
    vsync: this,
    initialIndex: widget.initialTabIndex,
  );

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final conversations = ref.watch(conversationsProvider);
    final unreadMessages = conversations.maybeWhen(
      data: (list) => list.where((c) => c.unreadCount > 0).length,
      orElse: () => 0,
    );
    final announcements = ref.watch(announcementsListProvider);
    final notifications = ref.watch(notificationsListProvider);
    final unreadAnnouncements = announcements.maybeWhen(
      data: (list) {
        final notifByAnnouncementId = {
          for (final n in notifications.value ?? const [])
            if (n.type == 'announcement' && n.relatedEntityId != null)
              n.relatedEntityId!: n,
        };
        return list
            .where((a) => notifByAnnouncementId[a.id]?.isRead == false)
            .length;
      },
      orElse: () => 0,
    );

    return Scaffold(
      bottomNavigationBar: const ParentBottomNav(
        current: ParentTab.communication,
      ),
      body: SafeArea(
        child: Column(
          children: [
            const ParentTopBar(),
            ParentSectionHeader(
              title: 'Communication',
              tabController: _tabController,
              tabs: [
                SectionTab('Messages', badgeCount: unreadMessages),
                SectionTab('Announcements', badgeCount: unreadAnnouncements),
                const SectionTab('Notifications'),
              ],
            ),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: const [
                  _MessagesTab(),
                  _AnnouncementsTab(),
                  _NotificationPrefsTab(),
                ],
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: AnimatedBuilder(
        animation: _tabController,
        builder: (context, _) {
          if (_tabController.index != 0) return const SizedBox.shrink();
          return FloatingActionButton(
            onPressed: () => context.push(Routes.newMessage),
            backgroundColor: Theme.of(context).colorScheme.primary,
            foregroundColor: Colors.white,
            shape: const CircleBorder(),
            child: const Icon(Icons.add),
          );
        },
      ),
    );
  }
}

class _MessagesTab extends ConsumerWidget {
  const _MessagesTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final conversations = ref.watch(conversationsProvider);

    return RefreshIndicator(
      onRefresh: () => ref.refresh(conversationsProvider.future),
      child: conversations.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => ListView(
          children: [
            Padding(
              padding: const EdgeInsets.all(32),
              child: ErrorStateView(
                error: error,
                onRetry: () => ref.invalidate(conversationsProvider),
                fallbackMessage: 'Could not load your messages right now.',
              ),
            ),
          ],
        ),
        data: (list) {
          if (list.isEmpty) {
            return ListView(
              children: const [
                Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(
                    child: Text(
                      'No messages yet. Tap + to start a conversation.',
                      style: TextStyle(color: kGreyColor),
                    ),
                  ),
                ),
              ],
            );
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: list
                .map((c) => _ConversationTile(conversation: c))
                .toList(),
          );
        },
      ),
    );
  }
}

class _ConversationTile extends StatelessWidget {
  final Conversation conversation;
  const _ConversationTile({required this.conversation});

  @override
  Widget build(BuildContext context) {
    final unread = conversation.unreadCount > 0;
    return InkWell(
      onTap: () => context.push(
        Routes.conversationThread,
        extra: {
          'userId': conversation.userId,
          'name': conversation.fullName,
          'roleLabel': conversation.roleLabel,
        },
      ),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: unread ? const Color(0xFFEAF2FB) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: unread
                ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.3)
                : const Color(0xFFE2E8F0),
          ),
        ),
        child: Row(
          children: [
            InitialsAvatar(name: conversation.fullName, size: 42),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    conversation.roleLabel,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  Text(
                    conversation.fullName,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.primary,
                      fontWeight: unread ? FontWeight.w700 : FontWeight.w500,
                      fontSize: 13,
                    ),
                  ),
                  Text(
                    conversation.lastMessageBody,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: kGreyColor, fontSize: 12),
                  ),
                ],
              ),
            ),
            if (unread)
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primary,
                  shape: BoxShape.circle,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _AnnouncementsTab extends ConsumerWidget {
  const _AnnouncementsTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final announcements = ref.watch(announcementsListProvider);
    final notifications = ref.watch(notificationsListProvider);

    return RefreshIndicator(
      onRefresh: () => ref.refresh(announcementsListProvider.future),
      child: announcements.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => ListView(
          children: [
            Padding(
              padding: const EdgeInsets.all(32),
              child: ErrorStateView(
                error: error,
                onRetry: () => ref.invalidate(announcementsListProvider),
                fallbackMessage: 'Could not load announcements right now.',
              ),
            ),
          ],
        ),
        data: (list) {
          if (list.isEmpty) {
            return ListView(
              children: const [
                Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(
                    child: Text(
                      'No announcements yet.',
                      style: TextStyle(color: kGreyColor),
                    ),
                  ),
                ),
              ],
            );
          }
          final notifByAnnouncementId = {
            for (final n in notifications.value ?? const [])
              if (n.type == 'announcement' && n.relatedEntityId != null)
                n.relatedEntityId!: n,
          };
          return ListView(
            padding: const EdgeInsets.all(16),
            children: list
                .map(
                  (a) => _AnnouncementTile(
                    announcement: a,
                    unread: notifByAnnouncementId[a.id]?.isRead == false,
                    notificationId: notifByAnnouncementId[a.id]?.id,
                  ),
                )
                .toList(),
          );
        },
      ),
    );
  }
}

class _AnnouncementTile extends ConsumerWidget {
  final AnnouncementSummary announcement;
  final bool unread;
  final String? notificationId;
  const _AnnouncementTile({
    required this.announcement,
    required this.unread,
    required this.notificationId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (categoryLabel, categoryColor) = announcement.isSchoolWide
        ? ('SCHOOL-WIDE', Theme.of(context).colorScheme.primary)
        : ('CLASS', const Color(0xFF7C3AED));
    final isUrgent = announcement.isUrgent;

    return InkWell(
      onTap: () {
        if (notificationId != null) {
          ref
              .read(notificationsListProvider.notifier)
              .markAsRead(notificationId!);
        }
        context.push(
          Routes.announcementDetail,
          extra: {'announcementId': announcement.id},
        );
      },
      borderRadius: BorderRadius.circular(16),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isUrgent
              ? const Color(0xFFFEF2F2)
              : (unread ? const Color(0xFFEAF2FB) : Colors.white),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isUrgent
                ? kErrorColor
                : (unread
                    ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.3)
                    : const Color(0xFFE2E8F0)),
            width: isUrgent ? 1.5 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (isUrgent) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: kErrorColor,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text(
                      'URGENT',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                ],
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: categoryColor.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    categoryLabel,
                    style: TextStyle(
                      color: categoryColor,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  DateFormat('d MMM yyyy').format(announcement.createdAt),
                  style: const TextStyle(color: kGreyColor, fontSize: 11),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              announcement.title,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            ),
            const SizedBox(height: 4),
            Text(
              announcement.body,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: kGreyColor, fontSize: 12),
            ),
          ],
        ),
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
  ('direct_messages', 'Direct Messages', 'Messages from teachers and staff'),
  ('fee_reminders', 'Fee Reminders', 'Outstanding or overdue invoices'),
  ('result_published', 'Result Published', 'When a teacher releases grades'),
  (
    'attendance_alerts',
    'Attendance Alerts',
    'When your child is marked absent',
  ),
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
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Column(
            children: [
              for (var i = 0; i < _kPrefsKeys.length; i++) ...[
                SwitchListTile(
                  title: Text(
                    _kPrefsKeys[i].$2,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    _kPrefsKeys[i].$3,
                    style: const TextStyle(color: kGreyColor, fontSize: 12),
                  ),
                  value: _values[_kPrefsKeys[i].$1] ?? true,
                  onChanged: (v) => _toggle(_kPrefsKeys[i].$1, v),
                ),
                if (i != _kPrefsKeys.length - 1) const Divider(height: 1),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
