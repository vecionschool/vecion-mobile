import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../auth/data/auth_controller.dart';
import 'communication_models.dart';

class CommunicationRepository {
  final ApiClient _client;
  CommunicationRepository(this._client);

  Future<List<Conversation>> getConversations() async {
    final json = await _client.get<List<dynamic>>('/communication/messages/conversations');
    return json.map((e) => Conversation.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<List<ThreadMessage>> getThread(String otherUserId) async {
    final json = await _client.get<List<dynamic>>('/communication/messages/thread/$otherUserId');
    return json.map((e) => ThreadMessage.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<void> sendMessage(String recipientId, String body) {
    return _client.post('/communication/messages', body: {'recipientId': recipientId, 'body': body});
  }

  Future<void> markMessageAsRead(String messageId) {
    return _client.patch('/communication/messages/$messageId/read');
  }

  Future<List<Contact>> getContacts() async {
    final json = await _client.get<List<dynamic>>('/communication/contacts');
    return json.map((e) => Contact.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<List<AnnouncementSummary>> getAnnouncements() async {
    final json = await _client.get<List<dynamic>>('/communication/announcements');
    return json.map((e) => AnnouncementSummary.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<AnnouncementDetail> getAnnouncement(String id) async {
    final json = await _client.get<Map<String, dynamic>>('/communication/announcements/$id');
    return AnnouncementDetail.fromJson(json);
  }

  /// Posts one class-specific announcement. Callers targeting several
  /// classes at once call this once per class (the backend takes a single
  /// `classId` per announcement, not a list).
  Future<void> createAnnouncement({
    required String classId,
    required String title,
    required String body,
    List<String>? targetRoles,
    List<String> filePaths = const [],
    String priority = 'normal',
  }) async {
    final form = FormData.fromMap({
      'title': title,
      'body': body,
      'scope': 'class_specific',
      'classId': classId,
      'priority': priority,
      if (targetRoles != null) 'targetRoles': targetRoles,
      'files': [
        for (final path in filePaths) await MultipartFile.fromFile(path, filename: path.split('/').last),
      ],
    });
    await _client.post('/communication/announcements', body: form);
  }
}

final communicationRepositoryProvider = Provider<CommunicationRepository>((ref) {
  return CommunicationRepository(ref.watch(apiClientProvider));
});

final conversationsProvider = FutureProvider.autoDispose<List<Conversation>>((ref) {
  return ref.watch(communicationRepositoryProvider).getConversations();
});

final threadProvider = FutureProvider.autoDispose.family<List<ThreadMessage>, String>((ref, otherUserId) {
  return ref.watch(communicationRepositoryProvider).getThread(otherUserId);
});

final contactsProvider = FutureProvider.autoDispose<List<Contact>>((ref) {
  return ref.watch(communicationRepositoryProvider).getContacts();
});

final announcementsListProvider = FutureProvider.autoDispose<List<AnnouncementSummary>>((ref) {
  return ref.watch(communicationRepositoryProvider).getAnnouncements();
});

final announcementDetailProvider = FutureProvider.autoDispose.family<AnnouncementDetail, String>((ref, id) {
  return ref.watch(communicationRepositoryProvider).getAnnouncement(id);
});

/// The logged-in user's own id — used to tell "sent by me" apart in a thread.
final currentUserIdProvider = Provider.autoDispose<String?>((ref) {
  return ref.watch(authControllerProvider).value?.id;
});
