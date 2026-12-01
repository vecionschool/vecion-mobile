import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../home/data/home_models.dart';
import 'classes_models.dart';

class ClassesRepository {
  final ApiClient _client;
  ClassesRepository(this._client);

  Future<List<TeacherAssignment>> getMyAssignments() async {
    final json = await _client.get<List<dynamic>>('/teachers/me/assignments');
    return json.map((e) => TeacherAssignment.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<List<SchedulePeriod>> getTodaySchedule() async {
    final json = await _client.get<List<dynamic>>('/teachers/me/schedule');
    return json.map((e) => SchedulePeriod.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<List<RosterStudent>> getRoster(String classId) async {
    final json = await _client.get<List<dynamic>>('/students', query: {'classId': classId});
    return json.map((e) => RosterStudent.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<StudentDetail> getStudentDetail(String studentId) async {
    final json = await _client.get<Map<String, dynamic>>('/students/$studentId');
    return StudentDetail.fromJson(json);
  }
}

final classesRepositoryProvider = Provider<ClassesRepository>((ref) {
  return ClassesRepository(ref.watch(apiClientProvider));
});

final myAssignmentsProvider = FutureProvider.autoDispose<List<TeacherAssignment>>((ref) {
  return ref.watch(classesRepositoryProvider).getMyAssignments();
});

final todayScheduleProvider = FutureProvider.autoDispose<List<SchedulePeriod>>((ref) {
  return ref.watch(classesRepositoryProvider).getTodaySchedule();
});

final rosterProvider = FutureProvider.autoDispose.family<List<RosterStudent>, String>((ref, classId) {
  return ref.watch(classesRepositoryProvider).getRoster(classId);
});

final studentDetailProvider = FutureProvider.autoDispose.family<StudentDetail, String>((ref, studentId) {
  return ref.watch(classesRepositoryProvider).getStudentDetail(studentId);
});
