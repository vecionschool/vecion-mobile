import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/api/api_client.dart';
import 'student_home_models.dart';

class StudentHomeRepository {
  final ApiClient _client;
  StudentHomeRepository(this._client);

  Future<List<StudentTimetableEntry>> getMyTimetable() async {
    final json = await _client.get<List<dynamic>>('/timetable/me');
    return json.map((e) => StudentTimetableEntry.fromJson(e as Map<String, dynamic>)).toList();
  }
}

final studentHomeRepositoryProvider = Provider<StudentHomeRepository>((ref) {
  return StudentHomeRepository(ref.watch(apiClientProvider));
});

final myTimetableProvider = FutureProvider.autoDispose<List<StudentTimetableEntry>>((ref) {
  return ref.watch(studentHomeRepositoryProvider).getMyTimetable();
});
