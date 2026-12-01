import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';

class ClassPrepInfo {
  final List<String> objectives;
  final String? lessonPlan;
  final List<Map<String, dynamic>> materials;
  final String? notes;
  final String status;

  const ClassPrepInfo({
    required this.objectives,
    required this.lessonPlan,
    required this.materials,
    required this.notes,
    required this.status,
  });

  factory ClassPrepInfo.fromJson(Map<String, dynamic> json) {
    return ClassPrepInfo(
      objectives: (json['objectives'] as List<dynamic>).cast<String>(),
      lessonPlan: json['lessonPlan'] as String?,
      materials: (json['materials'] as List<dynamic>).cast<Map<String, dynamic>>(),
      notes: json['notes'] as String?,
      status: json['status'] as String,
    );
  }
}

class ClassPrepRepository {
  final ApiClient _client;
  ClassPrepRepository(this._client);

  Future<ClassPrepInfo> get(String classId, String subjectId) async {
    final json = await _client.get<Map<String, dynamic>>(
      '/teachers/me/class-prep',
      query: {'classId': classId, 'subjectId': subjectId},
    );
    return ClassPrepInfo.fromJson(json);
  }
}

final classPrepRepositoryProvider = Provider<ClassPrepRepository>((ref) {
  return ClassPrepRepository(ref.watch(apiClientProvider));
});

final classPrepProvider = FutureProvider.autoDispose.family<ClassPrepInfo, ({String classId, String subjectId})>((ref, args) {
  return ref.watch(classPrepRepositoryProvider).get(args.classId, args.subjectId);
});
