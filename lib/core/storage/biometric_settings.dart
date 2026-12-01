import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'school_storage.dart' show sharedPreferencesProvider;

const _kBiometricEnabledKey = 'vecion.biometric_unlock_enabled';

/// Whether biometric app-unlock is turned on — a device-level preference
/// (not tied to any one account), same storage pattern as [SchoolStorage].
class BiometricSettings {
  final SharedPreferences _prefs;
  BiometricSettings(this._prefs);

  bool get isEnabled => _prefs.getBool(_kBiometricEnabledKey) ?? false;

  Future<void> setEnabled(bool value) =>
      _prefs.setBool(_kBiometricEnabledKey, value);
}

final biometricSettingsProvider = Provider<BiometricSettings>((ref) {
  return BiometricSettings(ref.watch(sharedPreferencesProvider));
});

/// Read once at provider creation (same cold-start-snapshot pattern as
/// [selectedSchoolProvider]); the Settings toggle updates this directly via
/// its notifier so the router's redirect logic sees the change immediately.
final biometricEnabledProvider = StateProvider<bool>((ref) {
  return ref.watch(biometricSettingsProvider).isEnabled;
});

/// Whether this app session has passed the biometric gate yet — always
/// starts false on a fresh cold start (it's a plain in-memory provider), and
/// is flipped true once the user unlocks successfully or biometric isn't
/// enabled at all.
final appUnlockedProvider = StateProvider<bool>((ref) => false);
