import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import 'notifications_models.dart';

class NotificationsRepository {
  final ApiClient _client;
  NotificationsRepository(this._client);

  Future<List<AppNotification>> list() async {
    final json = await _client.get<List<dynamic>>('/notifications');
    return json.map((e) => AppNotification.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<void> markAsRead(String id) {
    return _client.patch('/notifications/$id/read');
  }

  Future<void> markAllAsRead() {
    return _client.patch('/notifications/read-all');
  }
}

final notificationsRepositoryProvider = Provider<NotificationsRepository>((ref) {
  return NotificationsRepository(ref.watch(apiClientProvider));
});

final notificationsListProvider =
    AsyncNotifierProvider.autoDispose<NotificationsController, List<AppNotification>>(NotificationsController.new);

class NotificationsController extends AsyncNotifier<List<AppNotification>> {
  @override
  Future<List<AppNotification>> build() {
    return ref.watch(notificationsRepositoryProvider).list();
  }

  Future<void> markAsRead(String id) async {
    final current = state.value;
    if (current == null) return;
    state = AsyncData([for (final n in current) if (n.id == id) n.copyWith(isRead: true) else n]);
    try {
      await ref.read(notificationsRepositoryProvider).markAsRead(id);
    } catch (_) {
      state = AsyncData(current);
    }
  }

  Future<void> markAllAsRead() async {
    final current = state.value;
    if (current == null) return;
    state = AsyncData([for (final n in current) n.copyWith(isRead: true)]);
    try {
      await ref.read(notificationsRepositoryProvider).markAllAsRead();
    } catch (_) {
      state = AsyncData(current);
    }
  }
}
