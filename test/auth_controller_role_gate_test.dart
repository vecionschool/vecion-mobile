import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vecion_mobile/core/api/api_exception.dart';
import 'package:vecion_mobile/core/models/stored_user.dart';
import 'package:vecion_mobile/core/storage/token_storage.dart';
import 'package:vecion_mobile/features/auth/data/auth_controller.dart';
import 'package:vecion_mobile/features/auth/data/auth_repository.dart';

class _FakeTokenStorage implements TokenStorage {
  StoredUser? savedUser;

  @override
  Future<void> saveSession({
    required String accessToken,
    required String refreshToken,
    required StoredUser user,
    required bool rememberMe,
  }) async {
    savedUser = user;
  }

  @override
  Future<void> saveTokens({required String accessToken, required String refreshToken}) async {}

  @override
  Future<void> updateStoredUser(StoredUser user) async {
    savedUser = user;
  }

  @override
  Future<String?> readAccessToken() async => null;

  @override
  Future<String?> readRefreshToken() async => null;

  @override
  Future<StoredUser?> readUser() async => savedUser;

  @override
  Future<void> clearSession() async {
    savedUser = null;
  }
}

class _FakeAuthRepository implements AuthRepository {
  _FakeAuthRepository(this._user);
  final StoredUser _user;

  @override
  Future<LoginResult> login(String email, String password) async {
    return LoginResult(accessToken: 'access', refreshToken: 'refresh', user: _user);
  }

  @override
  Future<void> forgotPassword(String email) async {}

  @override
  Future<String> verifyResetCode(String email, String code) async => 'token';

  @override
  Future<void> resetPassword(String token, String newPassword) async {}

  @override
  Future<void> changePassword(String newPassword) async {}
}

StoredUser _userWithRole(String role) => StoredUser(
      id: 'u1',
      email: 'user@sunrisetest.edu.ng',
      firstName: 'Test',
      lastName: 'User',
      role: role,
      isHod: false,
      mustChangePassword: false,
    );

void main() {
  test('blocks a proprietor login instead of persisting a session', () async {
    final fakeTokenStorage = _FakeTokenStorage();
    final container = ProviderContainer(overrides: [
      tokenStorageProvider.overrideWithValue(fakeTokenStorage),
      authRepositoryProvider.overrideWithValue(_FakeAuthRepository(_userWithRole('proprietor'))),
    ]);
    addTearDown(container.dispose);

    await expectLater(
      container.read(authControllerProvider.notifier).login('proprietor@sunrisetest.edu.ng', 'pw'),
      throwsA(isA<ApiException>()),
    );

    expect(fakeTokenStorage.savedUser, isNull, reason: 'a blocked login must never persist a session');
    expect(container.read(authControllerProvider).value, isNull);
  });

  for (final role in ['teacher', 'parent', 'student']) {
    test('allows a $role login through as before', () async {
      final fakeTokenStorage = _FakeTokenStorage();
      final container = ProviderContainer(overrides: [
        tokenStorageProvider.overrideWithValue(fakeTokenStorage),
        authRepositoryProvider.overrideWithValue(_FakeAuthRepository(_userWithRole(role))),
      ]);
      addTearDown(container.dispose);

      await container.read(authControllerProvider.notifier).login('user@sunrisetest.edu.ng', 'pw');

      expect(fakeTokenStorage.savedUser?.role, role);
      expect(container.read(authControllerProvider).value?.role, role);
    });
  }
}
