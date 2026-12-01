import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'online_class_models.dart';
import 'online_class_repository.dart';

/// For a set of classIds, the most relevant non-ended ClassroomSession per
/// class+subject — used to tell a schedule period apart as "Physical" or
/// "Online" (and whether it's actually live right now), since
/// SchedulePeriod/TimetableEntry itself carries no such field. A period
/// counts as Online when a session exists for its class+subject; "Live"
/// only when that session's status is actually 'live'.
///
/// Keyed by a sorted, comma-joined classId string rather than a List, since
/// Dart Lists don't have value equality and would defeat Riverpod's family
/// caching.
final sessionLookupProvider =
    FutureProvider.autoDispose.family<Map<String, ClassroomSessionInfo>, String>((ref, classIdsKey) async {
  if (classIdsKey.isEmpty) return {};
  final classIds = classIdsKey.split(',');
  final repo = ref.watch(onlineClassRepositoryProvider);
  final results = await Future.wait(classIds.map(repo.listSessionsForClass));

  final lookup = <String, ClassroomSessionInfo>{};
  for (final sessions in results) {
    for (final s in sessions) {
      if (s.status == 'ended') continue;
      final key = '${s.classId}|${s.subjectId}';
      final existing = lookup[key];
      if (existing == null || (s.status == 'live' && existing.status != 'live')) {
        lookup[key] = s;
      }
    }
  }
  return lookup;
});

/// Builds the family key for [sessionLookupProvider] from a set of classIds.
String sessionLookupKey(Iterable<String?> classIds) {
  final distinct = classIds.whereType<String>().toSet().toList()..sort();
  return distinct.join(',');
}
