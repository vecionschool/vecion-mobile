import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../app/routes.dart';
import '../../../app/theme.dart';
import '../../../shared/widgets/app_bottom_nav.dart';
import '../../../shared/widgets/error_state_view.dart';
import '../../../shared/widgets/initials_avatar.dart';
import '../../notifications/data/notifications_models.dart';
import '../../notifications/data/notifications_repository.dart';
import '../data/communication_models.dart';
import '../data/communication_repository.dart';

enum _Filter { all, unread, read }

class CommunicationScreen extends StatefulWidget {
  final int initialTabIndex;
  const CommunicationScreen({super.key, this.initialTabIndex = 0});

  @override
  State<CommunicationScreen> createState() => _CommunicationScreenState();
}

class _CommunicationScreenState extends State<CommunicationScreen>
    with SingleTickerProviderStateMixin {
  late final _tabController = TabController(
    length: 2,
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
    return Scaffold(
      bottomNavigationBar: const AppBottomNav(current: AppTab.communication),
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Communication'),
        actions: [
          IconButton(
            onPressed: () => context.push(Routes.notificationSettings),
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: const [
            Tab(text: 'Messages'),
            Tab(text: 'Announcements'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: const [_MessagesTab(), _AnnouncementsTab()],
      ),
      floatingActionButton: AnimatedBuilder(
        animation: _tabController,
        builder: (context, _) {
          final isMessages = _tabController.index == 0;
          return FloatingActionButton(
            onPressed: () => context.push(isMessages ? Routes.newMessage : Routes.newAnnouncement),
            backgroundColor: Color(0xff1663B8), // Sets the background to blue
            foregroundColor: Colors.white, // Sets the icon color to white
            shape: const CircleBorder(),
            child: const Icon(
              Icons.add,
            ), // Forces the FAB to be a perfect circle
          );
        },
      ),
    );
  }
}

class _SegmentedFilterBar extends StatelessWidget {
  final _Filter value;
  final ValueChanged<_Filter> onChanged;
  const _SegmentedFilterBar({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        children: [
          _chip('All', _Filter.all),
          _chip('Unread', _Filter.unread),
          _chip('Read', _Filter.read),
        ],
      ),
    );
  }

  Widget _chip(String label, _Filter filter) {
    final selected = value == filter;
    return Expanded(
      child: InkWell(
        onTap: () => onChanged(filter),
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: selected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.06),
                      blurRadius: 4,
                    ),
                  ]
                : null,
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 13,
              color: selected ? Colors.black : kGreyColor,
            ),
          ),
        ),
      ),
    );
  }
}

class _MessagesTab extends ConsumerStatefulWidget {
  const _MessagesTab();

  @override
  ConsumerState<_MessagesTab> createState() => _MessagesTabState();
}

class _MessagesTabState extends ConsumerState<_MessagesTab> {
  _Filter _filter = _Filter.all;

  @override
  Widget build(BuildContext context) {
    final conversations = ref.watch(conversationsProvider);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: _SegmentedFilterBar(
            value: _filter,
            onChanged: (f) => setState(() => _filter = f),
          ),
        ),
        Expanded(
          child: RefreshIndicator(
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
                final filtered = switch (_filter) {
                  _Filter.all => list,
                  _Filter.unread =>
                    list.where((c) => c.unreadCount > 0).toList(),
                  _Filter.read =>
                    list.where((c) => c.unreadCount == 0).toList(),
                };
                if (filtered.isEmpty) {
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
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        'Inbox',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    ...filtered.map((c) => _ConversationTile(conversation: c)),
                    const SizedBox(height: 16),
                  ],
                );
              },
            ),
          ),
        ),
      ],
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
      borderRadius: BorderRadius.circular(14),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: unread ? const Color(0xFFEAF2FB) : Colors.white,
          borderRadius: BorderRadius.circular(14),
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
                  const SizedBox(height: 2),
                  Text(
                    conversation.fullName,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.primary,
                      fontWeight: unread ? FontWeight.w700 : FontWeight.w500,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    conversation.lastMessageBody,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: kGreyColor, fontSize: 12),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  _formatTimestamp(conversation.lastMessageAt),
                  style: const TextStyle(color: kGreyColor, fontSize: 11),
                ),
                if (unread) ...[
                  const SizedBox(height: 6),
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primary,
                      shape: BoxShape.circle,
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _AnnouncementsTab extends ConsumerStatefulWidget {
  const _AnnouncementsTab();

  @override
  ConsumerState<_AnnouncementsTab> createState() => _AnnouncementsTabState();
}

class _AnnouncementsTabState extends ConsumerState<_AnnouncementsTab> {
  _Filter _filter = _Filter.all;

  @override
  Widget build(BuildContext context) {
    final announcements = ref.watch(announcementsListProvider);
    final notifications = ref.watch(notificationsListProvider);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: _SegmentedFilterBar(
            value: _filter,
            onChanged: (f) => setState(() => _filter = f),
          ),
        ),
        Expanded(
          child: RefreshIndicator(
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
                final notifByAnnouncementId = <String, AppNotification>{
                  for (final n
                      in notifications.value ?? const <AppNotification>[])
                    if (n.type == 'announcement' && n.relatedEntityId != null)
                      n.relatedEntityId!: n,
                };
                bool isUnread(AnnouncementSummary a) =>
                    notifByAnnouncementId[a.id]?.isRead == false;

                final filtered = switch (_filter) {
                  _Filter.all => list,
                  _Filter.unread => list.where(isUnread).toList(),
                  _Filter.read => list.where((a) => !isUnread(a)).toList(),
                };
                if (filtered.isEmpty) {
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
                return ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        'Received Announcements',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    ...filtered.map(
                      (a) => _AnnouncementTile(
                        announcement: a,
                        unread: isUnread(a),
                        notificationId: notifByAnnouncementId[a.id]?.id,
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                );
              },
            ),
          ),
        ),
      ],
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
      borderRadius: BorderRadius.circular(14),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: unread ? const Color(0xFFEAF2FB) : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: unread
                ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.3)
                : const Color(0xFFE2E8F0),
          ),
        ),
        child: Row(
          children: [
            InitialsAvatar(name: announcement.posterName, size: 42),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${announcement.posterLabel} - ${announcement.posterName}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    announcement.title,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.primary,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    announcement.body,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: kGreyColor, fontSize: 12),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  _formatTimestamp(announcement.createdAt),
                  style: const TextStyle(color: kGreyColor, fontSize: 11),
                ),
                if (unread) ...[
                  const SizedBox(height: 6),
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primary,
                      shape: BoxShape.circle,
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

String _formatTimestamp(DateTime dateTime) {
  final now = DateTime.now();
  final isToday =
      dateTime.year == now.year &&
      dateTime.month == now.month &&
      dateTime.day == now.day;
  final yesterday = now.subtract(const Duration(days: 1));
  final isYesterday =
      dateTime.year == yesterday.year &&
      dateTime.month == yesterday.month &&
      dateTime.day == yesterday.day;
  if (isToday) return 'Today · ${DateFormat('h:mm a').format(dateTime)}';
  if (isYesterday)
    return 'Yesterday · ${DateFormat('h:mm a').format(dateTime)}';
  return DateFormat('MMM d').format(dateTime);
}
