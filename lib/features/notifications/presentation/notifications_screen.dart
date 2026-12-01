import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../app/routes.dart';
import '../../../app/theme.dart';
import '../../../shared/widgets/app_header_bar.dart';
import '../../../shared/widgets/error_state_view.dart';
import '../../online_class/data/online_class_repository.dart';
import '../data/notifications_models.dart';
import '../data/notifications_repository.dart';

enum _Tab { all, unread, read }

class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  _Tab _tab = _Tab.all;

  IconData _iconFor(String type) {
    switch (type) {
      case 'assignment_submitted':
        return Icons.description_outlined;
      case 'calendar_event':
      case 'exam_scheduled':
        return Icons.calendar_today_outlined;
      case 'leave_reviewed':
        return Icons.check_circle_outline;
      case 'class_session_live':
        return Icons.videocam_outlined;
      default:
        return Icons.notifications_outlined;
    }
  }

  Color _colorFor(BuildContext context, String type) {
    switch (type) {
      case 'calendar_event':
      case 'exam_scheduled':
        return const Color(0xFF059669);
      case 'class_session_live':
        return Colors.red;
      default:
        return Theme.of(context).colorScheme.primary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final notifications = ref.watch(notificationsListProvider);

    return Scaffold(
      appBar: const AppHeaderBar(title: 'Notifications', subtitle: 'View all important notifications here'),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 25, vertical: 16),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(999)),
              child: Row(
                children: [
                  _segmentChip('All', _tab == _Tab.all, () => setState(() => _tab = _Tab.all)),
                  _segmentChip('Unread', _tab == _Tab.unread, () => setState(() => _tab = _Tab.unread)),
                  _segmentChip('Read', _tab == _Tab.read, () => setState(() => _tab = _Tab.read)),
                ],
              ),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => ref.refresh(notificationsListProvider.future),
              child: notifications.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, _) => ListView(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(32),
                      child: ErrorStateView(
                        error: error,
                        onRetry: () => ref.invalidate(notificationsListProvider),
                        fallbackMessage: 'Could not load notifications right now.',
                      ),
                    ),
                  ],
                ),
                data: (list) {
                  final filtered = switch (_tab) {
                    _Tab.all => list,
                    _Tab.unread => list.where((n) => !n.isRead).toList(),
                    _Tab.read => list.where((n) => n.isRead).toList(),
                  };
                  if (filtered.isEmpty) {
                    return ListView(
                      children: const [
                        Padding(
                          padding: EdgeInsets.all(32),
                          child: Center(child: Text('Nothing here yet.', style: TextStyle(color: kGreyColor))),
                        ),
                      ],
                    );
                  }
                  final grouped = _groupByDay(filtered);
                  return ListView(
                    padding: const EdgeInsets.symmetric(horizontal: 25),
                    children: [
                      for (final entry in grouped.entries) ...[
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Text(entry.key, style: const TextStyle(fontWeight: FontWeight.w700, color: kGreyColor)),
                        ),
                        ...entry.value.map((n) => _NotificationTile(
                              notification: n,
                              icon: _iconFor(n.type),
                              color: _colorFor(context, n.type),
                            )),
                      ],
                      const SizedBox(height: 16),
                    ],
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _segmentChip(String label, bool selected, VoidCallback onTap) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: selected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
            boxShadow: selected ? [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 4)] : null,
          ),
          alignment: Alignment.center,
          child: Text(label, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: selected ? Colors.black : kGreyColor)),
        ),
      ),
    );
  }

  Map<String, List<AppNotification>> _groupByDay(List<AppNotification> list) {
    final now = DateTime.now();
    final grouped = <String, List<AppNotification>>{};
    for (final n in list) {
      final d = n.createdAt;
      final isToday = d.year == now.year && d.month == now.month && d.day == now.day;
      final yesterday = now.subtract(const Duration(days: 1));
      final isYesterday = d.year == yesterday.year && d.month == yesterday.month && d.day == yesterday.day;
      final key = isToday ? 'Today' : (isYesterday ? 'Yesterday' : DateFormat('MMM d, yyyy').format(d));
      grouped.putIfAbsent(key, () => []).add(n);
    }
    return grouped;
  }
}

class _NotificationTile extends ConsumerWidget {
  final AppNotification notification;
  final IconData icon;
  final Color color;
  const _NotificationTile({required this.notification, required this.icon, required this.color});

  String _timeOfDay() => DateFormat('h:mm a').format(notification.createdAt);

  Future<void> _handleTap(BuildContext context, WidgetRef ref) async {
    if (!notification.isRead) {
      ref.read(notificationsListProvider.notifier).markAsRead(notification.id);
    }
    if (notification.type == 'class_session_live' && notification.relatedEntityId != null) {
      try {
        final session = await ref.read(onlineClassRepositoryProvider).getSession(notification.relatedEntityId!);
        if (context.mounted) {
          context.push(Routes.preJoinLobby, extra: {
            'session': session,
            'title': session.title,
            'className': '',
          });
        }
      } catch (_) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Could not open this class right now.')),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return InkWell(
      onTap: () => _handleTap(context, ref),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(color: color.withValues(alpha: 0.12), shape: BoxShape.circle),
              child: Icon(icon, color: color, size: 18),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text(notification.title, style: const TextStyle(fontWeight: FontWeight.w700))),
                      Text(_timeOfDay(), style: const TextStyle(color: kGreyColor, fontSize: 11)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(notification.message, style: const TextStyle(color: kGreyColor, fontSize: 13)),
                ],
              ),
            ),
            if (!notification.isRead) ...[
              const SizedBox(width: 8),
              Container(width: 8, height: 8, margin: const EdgeInsets.only(top: 4), decoration: BoxDecoration(color: Theme.of(context).colorScheme.primary, shape: BoxShape.circle)),
            ],
          ],
        ),
      ),
    );
  }
}
