import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../models/stored_user.dart';

const _kAccessTokenKey = 'vecion.access_token';
const _kRefreshTokenKey = 'vecion.refresh_token';
const _kUserKey = 'vecion.user';

/// Access/refresh tokens and the logged-in user, kept in the platform secure
/// store (Keychain on iOS, Keystore-backed EncryptedSharedPreferences on
/// Android) rather than plain prefs, since these are credentials.
///
/// "Remember me" controls whether the session survives a cold start: when
/// off, tokens still live in memory for the running app (so API calls keep
/// working this session) but are never written to secure storage, so the
/// next launch finds nothing and the user has to log in again.
class TokenStorage {
  final FlutterSecureStorage _storage;
  TokenStorage(this._storage);

  String? _sessionAccessToken;
  String? _sessionRefreshToken;
  bool _remember = true;

  Future<void> saveSession({
    required String accessToken,
    required String refreshToken,
    required StoredUser user,
    required bool rememberMe,
  }) async {
    _sessionAccessToken = accessToken;
    _sessionRefreshToken = refreshToken;
    _remember = rememberMe;
    if (rememberMe) {
      await Future.wait([
        _storage.write(key: _kAccessTokenKey, value: accessToken),
        _storage.write(key: _kRefreshTokenKey, value: refreshToken),
        _storage.write(key: _kUserKey, value: jsonEncode(user.toJson())),
      ]);
    } else {
      await Future.wait([
        _storage.delete(key: _kAccessTokenKey),
        _storage.delete(key: _kRefreshTokenKey),
        _storage.delete(key: _kUserKey),
      ]);
    }
  }

  Future<void> saveTokens({required String accessToken, required String refreshToken}) async {
    _sessionAccessToken = accessToken;
    _sessionRefreshToken = refreshToken;
    if (_remember) {
      await Future.wait([
        _storage.write(key: _kAccessTokenKey, value: accessToken),
        _storage.write(key: _kRefreshTokenKey, value: refreshToken),
      ]);
    }
  }

  /// Patches the stored user (e.g. after clearing mustChangePassword)
  /// without touching tokens — mirrors saveTokens' remember-me gating.
  Future<void> updateStoredUser(StoredUser user) async {
    if (_remember) {
      await _storage.write(key: _kUserKey, value: jsonEncode(user.toJson()));
    }
  }

  Future<String?> readAccessToken() async => _sessionAccessToken ?? _storage.read(key: _kAccessTokenKey);
  Future<String?> readRefreshToken() async => _sessionRefreshToken ?? _storage.read(key: _kRefreshTokenKey);

  Future<StoredUser?> readUser() async {
    final raw = await _storage.read(key: _kUserKey);
    if (raw == null) return null;
    try {
      return StoredUser.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  /// Clears the session only — the selected school is untouched, per the
  /// requirement that school choice survives logout (it only clears on
  /// uninstall).
  Future<void> clearSession() async {
    _sessionAccessToken = null;
    _sessionRefreshToken = null;
    _remember = true;
    await Future.wait([
      _storage.delete(key: _kAccessTokenKey),
      _storage.delete(key: _kRefreshTokenKey),
      _storage.delete(key: _kUserKey),
    ]);
  }
}

final secureStorageProvider = Provider<FlutterSecureStorage>((ref) {
  return const FlutterSecureStorage();
});

final tokenStorageProvider = Provider<TokenStorage>((ref) {
  return TokenStorage(ref.watch(secureStorageProvider));
});
