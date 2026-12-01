import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/models/school.dart';

class SchoolRepository {
  final ApiClient _client;
  SchoolRepository(this._client);

  /// No query lists every active school — used to populate the picker on
  /// first launch rather than gating it behind a search.
  Future<List<School>> search([String query = '']) async {
    final json = await _client.get<List<dynamic>>('/public/schools/search', query: {'q': query});
    return json.map((e) => School.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<School> findBySlug(String slug) async {
    final json = await _client.get<Map<String, dynamic>>('/public/schools/$slug');
    return School.fromJson(json);
  }
}

final schoolRepositoryProvider = Provider<SchoolRepository>((ref) {
  return SchoolRepository(ref.watch(apiClientProvider));
});

/// The full real-school list, fetched once — the picker shows this
/// (merged with the dummy entries) immediately, filtering client-side as
/// the user types rather than re-querying the backend per keystroke.
final allRealSchoolsProvider = FutureProvider.autoDispose<List<School>>((ref) {
  return ref.watch(schoolRepositoryProvider).search();
});
