import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/api/api_client.dart';
import 'student_profile_models.dart';

class StudentProfileRepository {
  final ApiClient _client;
  StudentProfileRepository(this._client);

  Future<MyStudentProfile> getMyProfile() async {
    final json = await _client.get<Map<String, dynamic>>('/students/me');
    return MyStudentProfile.fromJson(json);
  }

  Future<List<int>> downloadIdCardPdf() {
    return _client.getBytes('/students/me/id-card/pdf');
  }

  Future<MyStudentProfile> updateMyProfile({
    String? phone,
    String? homeAddress,
    String? stateOfOrigin,
    String? lga,
    String? genotype,
    String? medicalConditions,
    String? allergies,
    String? specialNeeds,
    String? emergencyContactName,
    String? emergencyContactPhone,
    String? emergencyContactRelationship,
  }) async {
    final json = await _client.patch<Map<String, dynamic>>('/students/me', body: {
      if (phone != null) 'phone': phone,
      if (homeAddress != null) 'homeAddress': homeAddress,
      if (stateOfOrigin != null) 'stateOfOrigin': stateOfOrigin,
      if (lga != null) 'lga': lga,
      if (genotype != null) 'genotype': genotype,
      if (medicalConditions != null) 'medicalConditions': medicalConditions,
      if (allergies != null) 'allergies': allergies,
      if (specialNeeds != null) 'specialNeeds': specialNeeds,
      if (emergencyContactName != null) 'emergencyContactName': emergencyContactName,
      if (emergencyContactPhone != null) 'emergencyContactPhone': emergencyContactPhone,
      if (emergencyContactRelationship != null) 'emergencyContactRelationship': emergencyContactRelationship,
    });
    return MyStudentProfile.fromJson(json);
  }

  /// One row per period marked (subjectId/subjectName included), so callers
  /// can group by subject for real per-subject attendance %.
  Future<List<AttendanceRecord>> getMyAttendanceHistory(String studentId) async {
    final json = await _client.get<List<dynamic>>('/attendance/student/$studentId');
    return json.map((e) => AttendanceRecord.fromJson(e as Map<String, dynamic>)).toList();
  }
}

final studentProfileRepositoryProvider = Provider<StudentProfileRepository>((ref) {
  return StudentProfileRepository(ref.watch(apiClientProvider));
});

final myStudentProfileProvider = FutureProvider.autoDispose<MyStudentProfile>((ref) {
  return ref.watch(studentProfileRepositoryProvider).getMyProfile();
});

final myAttendanceHistoryProvider = FutureProvider.autoDispose<List<AttendanceRecord>>((ref) async {
  final profile = await ref.watch(myStudentProfileProvider.future);
  return ref.watch(studentProfileRepositoryProvider).getMyAttendanceHistory(profile.id);
});
