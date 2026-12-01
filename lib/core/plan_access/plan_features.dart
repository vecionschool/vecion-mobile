import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/api_client.dart';

/// Keep in sync with the backend's PlanFeature enum
/// (backend/src/modules/plan-access/plan-features.ts).
const String kFeatureCbt = 'cbt';
const String kFeatureQuizzes = 'quizzes';
const String kFeatureStudentRecognition = 'student_recognition';
const String kFeatureOnlineLearning = 'online_learning';
const String kFeatureLibrary = 'library';

class PlanFeaturesRepository {
  final ApiClient _client;
  PlanFeaturesRepository(this._client);

  Future<Set<String>> getMyPlanFeatures() async {
    final json = await _client.get<Map<String, dynamic>>(
      '/auth/me/plan-features',
    );
    return (json['features'] as List<dynamic>).cast<String>().toSet();
  }
}

final planFeaturesRepositoryProvider = Provider<PlanFeaturesRepository>((
  ref,
) {
  return PlanFeaturesRepository(ref.watch(apiClientProvider));
});

/// Not autoDispose — the school's plan doesn't change mid-session, so this
/// is fetched once and reused everywhere a screen needs to gate a feature.
final planFeaturesProvider = FutureProvider<Set<String>>((ref) {
  return ref.watch(planFeaturesRepositoryProvider).getMyPlanFeatures();
});
