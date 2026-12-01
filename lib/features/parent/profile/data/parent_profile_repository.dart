import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/api/api_client.dart';
import 'parent_profile_models.dart';

class ParentProfileRepository {
  final ApiClient _client;
  ParentProfileRepository(this._client);

  Future<ParentProfile> getMe() async {
    final json = await _client.get<Map<String, dynamic>>('/parents/me');
    return ParentProfile.fromJson(json);
  }

  Future<void> updateMyContactInfo({
    required String firstName,
    required String lastName,
    String? phone,
  }) {
    return _client.patch(
      '/auth/me',
      body: {
        'firstName': firstName,
        'lastName': lastName,
        if (phone != null) 'phone': phone,
      },
    );
  }

  Future<ParentProfile> updateMyProfile({
    String? gender,
    String? occupation,
    String? homeAddress,
    String? emergencyContactName,
    String? emergencyContactPhone,
    String? emergencyContactRelationship,
    String? notificationPreference,
  }) async {
    final json = await _client.patch<Map<String, dynamic>>('/parents/me', body: {
      if (gender != null) 'gender': gender,
      if (occupation != null) 'occupation': occupation,
      if (homeAddress != null) 'homeAddress': homeAddress,
      if (emergencyContactName != null) 'emergencyContactName': emergencyContactName,
      if (emergencyContactPhone != null) 'emergencyContactPhone': emergencyContactPhone,
      if (emergencyContactRelationship != null) 'emergencyContactRelationship': emergencyContactRelationship,
      if (notificationPreference != null) 'notificationPreference': notificationPreference,
    });
    return ParentProfile.fromJson(json);
  }
}

final parentProfileRepositoryProvider = Provider<ParentProfileRepository>((
  ref,
) {
  return ParentProfileRepository(ref.watch(apiClientProvider));
});

final myParentProfileProvider = FutureProvider.autoDispose<ParentProfile>((
  ref,
) {
  return ref.watch(parentProfileRepositoryProvider).getMe();
});
