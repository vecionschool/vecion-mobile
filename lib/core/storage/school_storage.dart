import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/school.dart';

const _kSchoolKey = 'vecion.selected_school';

/// Overridden in main() with the real, already-awaited instance so every
/// other provider can read prefs synchronously.
final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('sharedPreferencesProvider must be overridden in main()');
});

/// The school picked on first launch — persisted until the app is
/// uninstalled. There is deliberately no "change school" action anywhere in
/// the app; this is the one place that value ever gets written after the
/// initial pick.
class SchoolStorage {
  final SharedPreferences _prefs;
  SchoolStorage(this._prefs);

  School? read() {
    final raw = _prefs.getString(_kSchoolKey);
    if (raw == null) return null;
    try {
      return School.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<void> save(School school) async {
    await _prefs.setString(_kSchoolKey, jsonEncode(school.toJson()));
  }
}

final schoolStorageProvider = Provider<SchoolStorage>((ref) {
  return SchoolStorage(ref.watch(sharedPreferencesProvider));
});

/// The currently selected school, if any — read once at provider creation.
/// Screens that just picked a school update this via [selectedSchoolProvider.notifier].
final selectedSchoolProvider = StateProvider<School?>((ref) {
  return ref.watch(schoolStorageProvider).read();
});
