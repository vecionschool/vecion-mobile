import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import 'profile_models.dart';

class ProfileRepository {
  final ApiClient _client;
  ProfileRepository(this._client);

  Future<MyStaffProfile> getMyProfile() async {
    final json = await _client.get<Map<String, dynamic>>('/staff/me');
    return MyStaffProfile.fromJson(json);
  }

  Future<List<ProfileEditRequestItem>> getMyEditRequests() async {
    final json = await _client.get<List<dynamic>>('/staff/profile-edit-requests');
    return json.map((e) => ProfileEditRequestItem.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<void> requestProfileEdit(String phone) {
    return _client.post('/staff/profile-edit-requests', body: {'phone': phone});
  }

  /// Direct self-service update — personal/emergency-contact info only.
  /// Phone still goes through [requestProfileEdit]'s approval flow.
  Future<MyStaffProfile> updateMyProfile({
    String? gender,
    String? dateOfBirth,
    String? homeAddress,
    String? emergencyContactName,
    String? emergencyContactPhone,
    String? emergencyContactRelationship,
  }) async {
    final json = await _client.patch<Map<String, dynamic>>('/staff/me', body: {
      if (gender != null) 'gender': gender,
      if (dateOfBirth != null) 'dateOfBirth': dateOfBirth,
      if (homeAddress != null) 'homeAddress': homeAddress,
      if (emergencyContactName != null) 'emergencyContactName': emergencyContactName,
      if (emergencyContactPhone != null) 'emergencyContactPhone': emergencyContactPhone,
      if (emergencyContactRelationship != null) 'emergencyContactRelationship': emergencyContactRelationship,
    });
    return MyStaffProfile.fromJson(json);
  }

  Future<List<LeaveRequestItem>> getLeaveRequests() async {
    final json = await _client.get<List<dynamic>>('/staff/leave');
    return json.map((e) => LeaveRequestItem.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<void> submitLeaveRequest({
    required String? leaveType,
    required String startDate,
    required String endDate,
    required String? reason,
  }) {
    return _client.post('/staff/leave', body: {
      if (leaveType != null) 'leaveType': leaveType,
      'startDate': startDate,
      'endDate': endDate,
      if (reason != null && reason.isNotEmpty) 'reason': reason,
    });
  }

  Future<List<int>> downloadReport({
    required String reportType,
    required String format,
    String? classId,
    String? subjectId,
    String? academicSession,
    String? term,
    String? startDate,
    String? endDate,
  }) {
    return _client.getBytes('/reports/download', query: {
      'reportType': reportType,
      'format': format,
      if (classId != null) 'classId': classId,
      if (subjectId != null) 'subjectId': subjectId,
      if (academicSession != null) 'academicSession': academicSession,
      if (term != null) 'term': term,
      if (startDate != null) 'startDate': startDate,
      if (endDate != null) 'endDate': endDate,
    });
  }
}

final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  return ProfileRepository(ref.watch(apiClientProvider));
});

final myProfileProvider = FutureProvider.autoDispose<MyStaffProfile>((ref) {
  return ref.watch(profileRepositoryProvider).getMyProfile();
});

final myEditRequestsProvider = FutureProvider.autoDispose<List<ProfileEditRequestItem>>((ref) {
  return ref.watch(profileRepositoryProvider).getMyEditRequests();
});

final leaveRequestsProvider = FutureProvider.autoDispose<List<LeaveRequestItem>>((ref) {
  return ref.watch(profileRepositoryProvider).getLeaveRequests();
});
