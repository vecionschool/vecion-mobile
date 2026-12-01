import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/api_client.dart';

/// Mirrors `SessionsService.getCurrent`'s `{ session, term }` response —
/// used to auto-fill academicSession/term on the Create Assignment/Exam
/// forms, matching how the web app already resolves these values.
class CurrentTerm {
  final String? sessionLabel;
  final String? termName;

  const CurrentTerm({required this.sessionLabel, required this.termName});

  factory CurrentTerm.fromJson(Map<String, dynamic> json) {
    final session = json['session'] as Map<String, dynamic>?;
    final term = json['term'] as Map<String, dynamic>?;
    return CurrentTerm(
      sessionLabel: session?['label'] as String?,
      termName: term?['name'] as String?,
    );
  }
}

class SessionsRepository {
  final ApiClient _client;
  SessionsRepository(this._client);

  Future<CurrentTerm> getCurrentTerm() async {
    final json = await _client.get<Map<String, dynamic>>('/sessions/current');
    return CurrentTerm.fromJson(json);
  }
}

final sessionsRepositoryProvider = Provider<SessionsRepository>((ref) {
  return SessionsRepository(ref.watch(apiClientProvider));
});

final currentTermProvider = FutureProvider.autoDispose<CurrentTerm>((ref) {
  return ref.watch(sessionsRepositoryProvider).getCurrentTerm();
});
