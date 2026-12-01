import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import 'online_class_models.dart';

class OnlineClassRepository {
  final ApiClient _client;
  OnlineClassRepository(this._client);

  Future<ClassroomSessionInfo> createSession({
    required String title,
    required String subjectId,
    required String classId,
    required DateTime scheduledStart,
  }) async {
    final json = await _client.post<Map<String, dynamic>>('/online-learning/sessions', body: {
      'title': title,
      'subjectId': subjectId,
      'classId': classId,
      'scheduledStart': scheduledStart.toUtc().toIso8601String(),
    });
    return ClassroomSessionInfo.fromJson(json);
  }

  Future<ClassroomSessionInfo> getSession(String id) async {
    final json = await _client.get<Map<String, dynamic>>('/online-learning/sessions/$id');
    return ClassroomSessionInfo.fromJson(json);
  }

  Future<List<ClassroomSessionInfo>> listSessionsForClass(String classId) async {
    final json = await _client.get<List<dynamic>>('/online-learning/sessions', query: {'classId': classId});
    return json.map((e) => ClassroomSessionInfo.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// Marks the session live and attaches the Google Meet link the host is using.
  Future<ClassroomSessionInfo> startSession(String id, {required String meetingUrl}) async {
    final json = await _client.patch<Map<String, dynamic>>('/online-learning/sessions/$id/start', body: {
      'meetingUrl': meetingUrl,
    });
    return ClassroomSessionInfo.fromJson(json);
  }

  Future<void> endSession(String id) {
    return _client.patch('/online-learning/sessions/$id/end');
  }
}

final onlineClassRepositoryProvider = Provider<OnlineClassRepository>((ref) {
  return OnlineClassRepository(ref.watch(apiClientProvider));
});
