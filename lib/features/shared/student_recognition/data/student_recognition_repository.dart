import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/api/api_client.dart';
import 'student_recognition_models.dart';

class StudentRecognitionRepository {
  final ApiClient _client;
  StudentRecognitionRepository(this._client);

  Future<ClassLeaderboard> getClassLeaderboard(
    String classId, {
    String? weekStart,
  }) async {
    final json = await _client.get<Map<String, dynamic>>(
      '/student-recognition/class/$classId/leaderboard',
      query: weekStart != null ? {'weekStart': weekStart} : null,
    );
    return ClassLeaderboard.fromJson(json);
  }

  Future<ClassMonthlyLeaderboard> getClassLeaderboardMonthly(
    String classId, {
    String? month,
  }) async {
    final json = await _client.get<Map<String, dynamic>>(
      '/student-recognition/class/$classId/leaderboard/monthly',
      query: month != null ? {'month': month} : null,
    );
    return ClassMonthlyLeaderboard.fromJson(json);
  }

  Future<void> rateBehavior({
    required String studentId,
    required String classId,
    required String behaviorRating,
    String? weekStartDate,
  }) {
    return _client.post(
      '/student-recognition/ratings',
      body: {
        'studentId': studentId,
        'classId': classId,
        'behaviorRating': behaviorRating,
        if (weekStartDate != null) 'weekStartDate': weekStartDate,
      },
    );
  }
}

final studentRecognitionRepositoryProvider =
    Provider<StudentRecognitionRepository>((ref) {
      return StudentRecognitionRepository(ref.watch(apiClientProvider));
    });

final classLeaderboardProvider = FutureProvider.autoDispose
    .family<ClassLeaderboard, String>((ref, classId) {
      return ref
          .watch(studentRecognitionRepositoryProvider)
          .getClassLeaderboard(classId);
    });

final classMonthlyLeaderboardProvider = FutureProvider.autoDispose
    .family<ClassMonthlyLeaderboard, String>((ref, classId) {
      return ref
          .watch(studentRecognitionRepositoryProvider)
          .getClassLeaderboardMonthly(classId);
    });
