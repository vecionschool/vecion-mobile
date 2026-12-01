/// The backend's base URL. Defaults to the live production API — override
/// per-run for local backend testing, e.g.
/// `flutter run --dart-define=API_BASE_URL=http://10.0.2.2:4000/api/v1`
/// (Android emulator) or `http://localhost:4000/api/v1` (iOS simulator /
/// desktop, backend running on the same machine).
class AppConfig {
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://api.vecions.com/api/v1',
  );

  /// The bare server origin (no `/api/v1`) — static files like uploaded
  /// assignment attachments are served from here, not under the API prefix.
  static String get apiOrigin {
    const suffix = '/api/v1';
    return apiBaseUrl.endsWith(suffix)
        ? apiBaseUrl.substring(0, apiBaseUrl.length - suffix.length)
        : apiBaseUrl;
  }
}
