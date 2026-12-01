import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/models/stored_user.dart';
import '../../../core/storage/biometric_settings.dart';
import '../../../core/storage/token_storage.dart';
import 'auth_repository.dart';

/// Roles the mobile app has a persona built for — Proprietor (and any other
/// role, e.g. non-teaching Staff) manages the school from the web dashboard
/// instead, which has screens this app doesn't.
const _kSupportedMobileRoles = {'teacher', 'parent', 'student'};

/// The logged-in user, if any — null means "not authenticated." Read once
/// from secure storage at startup; login/logout mutate it directly.
class AuthController extends AsyncNotifier<StoredUser?> {
  @override
  Future<StoredUser?> build() async {
    final storage = ref.watch(tokenStorageProvider);
    final user = await storage.readUser();
    if (user != null && !_kSupportedMobileRoles.contains(user.role)) {
      // A session saved before this restriction existed (or one restored
      // from an old backup) — clear it rather than routing to a persona
      // this app doesn't have, which is what used to hang on Home.
      await storage.clearSession();
      return null;
    }
    return user;
  }

  Future<void> login(
    String email,
    String password, {
    bool rememberMe = true,
  }) async {
    final result = await ref
        .read(authRepositoryProvider)
        .login(email, password);

    if (!_kSupportedMobileRoles.contains(result.user.role)) {
      // Reject before persisting anything — a Proprietor login must never
      // leave a session behind for the router to try (and fail) to route,
      // which is what used to hang on an endless loading state.
      throw const ApiException(
        403,
        'The Vecion mobile app is only available for Teachers, Students and '
        'Parents. Please use the Vecion web dashboard to manage your school.',
      );
    }

    await ref
        .read(tokenStorageProvider)
        .saveSession(
          accessToken: result.accessToken,
          refreshToken: result.refreshToken,
          user: result.user,
          rememberMe: rememberMe,
        );
    state = AsyncData(result.user);
    // A password just proved identity — no need to also demand biometrics
    // right away. The gate only re-arms on the next cold start or when the
    // app is backgrounded (see BiometricGateScreen's lifecycle observer).
    ref.read(appUnlockedProvider.notifier).state = true;
  }

  Future<void> logout() async {
    await ref.read(tokenStorageProvider).clearSession();
    state = const AsyncData(null);
    ref.read(appUnlockedProvider.notifier).state = false;
  }

  /// Called once the user has actually set a real password — matches the
  /// backend's changePassword, which already clears this server-side.
  Future<void> clearMustChangePassword() async {
    final current = state.value;
    if (current == null) return;
    final updated = current.copyWith(mustChangePassword: false);
    await ref.read(tokenStorageProvider).updateStoredUser(updated);
    state = AsyncData(updated);
  }
}

final authControllerProvider =
    AsyncNotifierProvider<AuthController, StoredUser?>(AuthController.new);

/// Whether the first-login "Welcome! Set Your Password" prompt has already
/// been shown this app session — reset on cold start, not persisted, so it
/// only interrupts the user once per session even if they revisit Home.
final passwordPromptShownProvider = StateProvider<bool>((ref) => false);
