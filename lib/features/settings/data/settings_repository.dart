import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';

class AccountDeletionRequestItem {
  final String id;
  final String status;

  const AccountDeletionRequestItem({required this.id, required this.status});

  factory AccountDeletionRequestItem.fromJson(Map<String, dynamic> json) {
    return AccountDeletionRequestItem(
      id: json['id'] as String,
      status: json['status'] as String,
    );
  }
}

class SettingsRepository {
  final ApiClient _client;
  SettingsRepository(this._client);

  Future<List<AccountDeletionRequestItem>> getMyAccountDeletionRequests() async {
    final json = await _client.get<List<dynamic>>('/staff/account-deletion-requests');
    return json.map((e) => AccountDeletionRequestItem.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<void> requestAccountDeletion(String? reason) {
    return _client.post('/staff/account-deletion-requests', body: {
      if (reason != null && reason.isNotEmpty) 'reason': reason,
    });
  }
}

final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  return SettingsRepository(ref.watch(apiClientProvider));
});

final myAccountDeletionRequestsProvider = FutureProvider.autoDispose<List<AccountDeletionRequestItem>>((ref) {
  return ref.watch(settingsRepositoryProvider).getMyAccountDeletionRequests();
});
