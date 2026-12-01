import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/models/stored_user.dart';

class LoginResult {
  final String accessToken;
  final String refreshToken;
  final StoredUser user;

  LoginResult({required this.accessToken, required this.refreshToken, required this.user});

  factory LoginResult.fromJson(Map<String, dynamic> json) {
    return LoginResult(
      accessToken: json['accessToken'] as String,
      refreshToken: json['refreshToken'] as String,
      user: StoredUser.fromJson(json['user'] as Map<String, dynamic>),
    );
  }
}

class AuthRepository {
  final ApiClient _client;
  AuthRepository(this._client);

  Future<LoginResult> login(String email, String password) async {
    final json = await _client.post<Map<String, dynamic>>(
      '/auth/login',
      body: {'email': email, 'password': password},
    );
    return LoginResult.fromJson(json);
  }

  Future<void> forgotPassword(String email) {
    return _client.post('/auth/forgot-password', body: {'email': email});
  }

  Future<String> verifyResetCode(String email, String code) async {
    final json = await _client.post<Map<String, dynamic>>(
      '/auth/verify-reset-code',
      body: {'email': email, 'code': code},
    );
    return json['resetToken'] as String;
  }

  Future<void> resetPassword(String token, String newPassword) {
    return _client.post(
      '/auth/reset-password',
      body: {'token': token, 'newPassword': newPassword},
    );
  }

  Future<void> changePassword(String newPassword) {
    return _client.post('/auth/change-password', body: {'newPassword': newPassword});
  }
}

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(ref.watch(apiClientProvider));
});
