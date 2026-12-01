import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api/api_client.dart';
import '../core/storage/biometric_settings.dart';
import '../core/storage/school_storage.dart';
import '../features/auth/data/auth_controller.dart';

/// Bridges Riverpod state changes into a [Listenable] go_router can watch via
/// `refresh:` — go_router itself has no notion of providers.
class RouterRefreshNotifier extends ChangeNotifier {
  RouterRefreshNotifier(Ref ref) {
    ref.listen(authControllerProvider, (_, __) => notifyListeners());
    ref.listen(selectedSchoolProvider, (_, __) => notifyListeners());
    ref.listen(appUnlockedProvider, (_, __) => notifyListeners());
    ref.listen(accountSuspendedProvider, (_, __) => notifyListeners());
  }
}

final routerRefreshProvider = Provider<RouterRefreshNotifier>((ref) {
  final notifier = RouterRefreshNotifier(ref);
  ref.onDispose(notifier.dispose);
  return notifier;
});
