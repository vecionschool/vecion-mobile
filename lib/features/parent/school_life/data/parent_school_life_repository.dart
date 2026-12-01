import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/api/api_client.dart';
import '../../../student/profile/data/student_profile_models.dart'
    show AttendanceRecord;
import 'parent_school_life_models.dart';

class ParentSchoolLifeRepository {
  final ApiClient _client;
  ParentSchoolLifeRepository(this._client);

  Future<List<AttendanceRecord>> getChildAttendance(String studentId) async {
    final json = await _client.get<List<dynamic>>(
      '/parents/me/children/$studentId/attendance',
    );
    return json
        .map((e) => AttendanceRecord.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<LibraryFinesSummary> getChildLibraryFines(String studentId) async {
    final json = await _client.get<Map<String, dynamic>>(
      '/library/students/$studentId/fines',
    );
    return LibraryFinesSummary.fromJson(json);
  }

  Future<void> submitFinePaymentProof({
    required String borrowId,
    required double amount,
    required String method,
    String? reference,
    required String filePath,
  }) async {
    final form = FormData.fromMap({
      'amount': amount,
      'method': method,
      if (reference != null && reference.isNotEmpty) 'reference': reference,
      'file': await MultipartFile.fromFile(
        filePath,
        filename: filePath.split('/').last,
      ),
    });
    await _client.post(
      '/library/borrow/$borrowId/submit-fine-payment-proof',
      body: form,
    );
  }
}

final parentSchoolLifeRepositoryProvider = Provider<ParentSchoolLifeRepository>(
  (ref) {
    return ParentSchoolLifeRepository(ref.watch(apiClientProvider));
  },
);

final childAttendanceProvider = FutureProvider.autoDispose
    .family<List<AttendanceRecord>, String>((ref, studentId) {
      return ref
          .watch(parentSchoolLifeRepositoryProvider)
          .getChildAttendance(studentId);
    });

final childLibraryFinesProvider = FutureProvider.autoDispose
    .family<LibraryFinesSummary, String>((ref, studentId) {
      return ref
          .watch(parentSchoolLifeRepositoryProvider)
          .getChildLibraryFines(studentId);
    });
