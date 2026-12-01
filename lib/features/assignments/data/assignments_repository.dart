import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import 'assignments_models.dart';

class AssignmentsRepository {
  final ApiClient _client;
  AssignmentsRepository(this._client);

  Future<List<AssignmentSummary>> getMyAssignments() async {
    final json = await _client.get<List<dynamic>>('/assignments/me');
    return json.map((e) => AssignmentSummary.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<AssignmentRoster> getRoster(String assignmentId) async {
    final json = await _client.get<Map<String, dynamic>>('/assignments/$assignmentId/roster');
    return AssignmentRoster.fromJson(json);
  }

  Future<void> create({
    required String title,
    required String classId,
    required String subjectId,
    required DateTime deadline,
    required String academicSession,
    required String term,
    String? description,
    int maxScore = 100,
    bool allowLateSubmission = true,
    List<String>? targetStudentIds,
  }) {
    final form = FormData.fromMap({
      'title': title,
      'classId': classId,
      'subjectId': subjectId,
      'deadline': deadline.toUtc().toIso8601String(),
      'academicSession': academicSession,
      'term': term,
      if (description != null && description.isNotEmpty) 'description': description,
      'maxScore': maxScore.toString(),
      'allowLateSubmission': allowLateSubmission.toString(),
      if (targetStudentIds != null && targetStudentIds.isNotEmpty)
        'targetStudentIds': jsonEncode(targetStudentIds),
    });
    return _client.post('/assignments', body: form);
  }

  Future<void> update(
    String id, {
    String? title,
    String? description,
    DateTime? deadline,
    int? maxScore,
    bool? allowLateSubmission,
    List<String>? targetStudentIds,
  }) {
    return _client.patch(
      '/assignments/$id',
      body: {
        if (title != null) 'title': title,
        if (description != null) 'description': description,
        if (deadline != null) 'deadline': deadline.toUtc().toIso8601String(),
        if (maxScore != null) 'maxScore': maxScore,
        if (allowLateSubmission != null) 'allowLateSubmission': allowLateSubmission,
        if (targetStudentIds != null) 'targetStudentIds': targetStudentIds,
      },
    );
  }

  Future<void> delete(String id) {
    return _client.delete('/assignments/$id');
  }

  Future<void> gradeSubmission(String submissionId, {required double score, String? feedback}) {
    return _client.patch(
      '/assignments/submissions/$submissionId/grade',
      body: {'score': score, if (feedback != null && feedback.isNotEmpty) 'feedback': feedback},
    );
  }
}

final assignmentsRepositoryProvider = Provider<AssignmentsRepository>((ref) {
  return AssignmentsRepository(ref.watch(apiClientProvider));
});

final myAssignmentsListProvider = FutureProvider.autoDispose<List<AssignmentSummary>>((ref) {
  return ref.watch(assignmentsRepositoryProvider).getMyAssignments();
});

final assignmentRosterProvider = FutureProvider.autoDispose.family<AssignmentRoster, String>((ref, assignmentId) {
  return ref.watch(assignmentsRepositoryProvider).getRoster(assignmentId);
});
