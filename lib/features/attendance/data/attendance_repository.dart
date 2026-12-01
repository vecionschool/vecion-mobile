import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import 'attendance_models.dart';

class AttendanceRepository {
  final ApiClient _client;
  AttendanceRepository(this._client);

  Future<List<AttendanceRow>> getClassAttendance(String classId, String date, {String? subjectId}) async {
    final json = await _client.get<List<dynamic>>(
      '/attendance/class/$classId',
      query: {'date': date, if (subjectId != null) 'subjectId': subjectId},
    );
    return json.map((e) => AttendanceRow.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<void> markAttendance({
    required String classId,
    required String subjectId,
    required String date,
    required List<AttendanceRow> entries,
  }) {
    return _client.post(
      '/attendance/mark',
      body: {
        'classId': classId,
        'subjectId': subjectId,
        'date': date,
        'entries': entries
            .where((e) => e.status != AttendanceStatus.unmarked)
            .map((e) => {'studentId': e.studentId, 'status': statusToApiString(e.status)})
            .toList(),
      },
    );
  }
}

final attendanceRepositoryProvider = Provider<AttendanceRepository>((ref) {
  return AttendanceRepository(ref.watch(apiClientProvider));
});
