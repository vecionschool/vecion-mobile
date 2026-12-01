import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../../../../core/api/api_client.dart';
import 'parent_home_models.dart';

class ParentHomeRepository {
  final ApiClient _client;
  ParentHomeRepository(this._client);

  Future<List<ParentChild>> getMyChildren() async {
    final json = await _client.get<List<dynamic>>('/parents/me/children');
    return json
        .map((e) => ParentChild.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<AttentionItems> getAttentionItems() async {
    final json = await _client.get<Map<String, dynamic>>('/parents/me/attention');
    return AttentionItems.fromJson(json);
  }
}

final parentHomeRepositoryProvider = Provider<ParentHomeRepository>((ref) {
  return ParentHomeRepository(ref.watch(apiClientProvider));
});

final myChildrenProvider = FutureProvider.autoDispose<List<ParentChild>>((ref) {
  return ref.watch(parentHomeRepositoryProvider).getMyChildren();
});

final attentionItemsProvider = FutureProvider.autoDispose<AttentionItems>((ref) {
  return ref.watch(parentHomeRepositoryProvider).getAttentionItems();
});

/// The child every Parent screen is currently scoped to. Seeded from the
/// first child once [myChildrenProvider] resolves (see the child switcher
/// widget), and updated when the parent taps a different child pill.
final selectedChildProvider = StateProvider<ParentChild?>((ref) => null);
