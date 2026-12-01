import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/router.dart';
import 'app/theme.dart';
import 'core/storage/biometric_settings.dart';
import 'core/storage/school_storage.dart';
import 'features/school_select/data/school_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();

  runApp(
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      child: const VecionApp(),
    ),
  );
}

class VecionApp extends ConsumerStatefulWidget {
  const VecionApp({super.key});

  @override
  ConsumerState<VecionApp> createState() => _VecionAppState();
}

class _VecionAppState extends ConsumerState<VecionApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refreshSchoolBranding();
  }

  /// A school's Proprietor can update branding (logo/colors) at any time via
  /// the web dashboard — already-installed devices only ever stored whatever
  /// was live at school-selection time, so re-fetch it once per app launch
  /// and update both the live provider and the persisted copy. Best-effort:
  /// a stale/offline device just keeps showing its last-known branding.
  Future<void> _refreshSchoolBranding() async {
    final current = ref.read(selectedSchoolProvider);
    if (current == null) return;
    try {
      final fresh = await ref.read(schoolRepositoryProvider).findBySlug(current.slug);
      if (!mounted) return;
      ref.read(selectedSchoolProvider.notifier).state = fresh;
      await ref.read(schoolStorageProvider).save(fresh);
    } catch (_) {
      // Offline or the school was removed — keep the last-known branding.
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Re-lock behind the biometric gate whenever the app leaves the
    // foreground, from anywhere in the app — not just while the gate itself
    // happens to be on screen — so returning to it always re-checks.
    if (state == AppLifecycleState.paused &&
        ref.read(biometricEnabledProvider)) {
      ref.read(appUnlockedProvider.notifier).state = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(routerProvider);
    final school = ref.watch(selectedSchoolProvider);

    return MaterialApp.router(
      title: 'Vecion',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(school),
      routerConfig: router,
    );
  }
}
