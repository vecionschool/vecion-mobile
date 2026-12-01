import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../storage/school_storage.dart';
import '../storage/token_storage.dart';
import 'api_exception.dart';
import 'app_config.dart';

/// Flips true the moment any request comes back with the backend's
/// TENANT_SUSPENDED code, and false again on the next successful response —
/// mirrors the web app's apiFetch redirect, but as state the router can
/// react to instead of a one-shot navigation call.
final accountSuspendedProvider = StateProvider<bool>((ref) => false);

/// Thin wrapper around Dio: attaches the auth + tenant headers every request
/// needs, converts failures into [ApiException] (mirroring the web app's
/// ApiError), and transparently refreshes an expired access token once
/// before giving up.
class ApiClient {
  final Dio _dio;
  final TokenStorage _tokenStorage;
  final SchoolStorage _schoolStorage;
  final Ref _ref;

  /// When a token refresh is in flight, concurrent requests that also hit a
  /// 401 (e.g. several providers firing at once when a screen loads) await
  /// this same future instead of each independently deciding "someone else
  /// is already refreshing" and failing outright — a screen with several
  /// concurrent API calls would otherwise show a real error on every request
  /// except the first, even though the token genuinely got refreshed.
  Future<bool>? _refreshFuture;

  ApiClient(this._tokenStorage, this._schoolStorage, this._ref)
      : _dio = Dio(
          BaseOptions(
            baseUrl: AppConfig.apiBaseUrl,
            connectTimeout: const Duration(seconds: 15),
            receiveTimeout: const Duration(seconds: 20),
            sendTimeout: const Duration(seconds: 20),
          ),
        ) {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await _tokenStorage.readAccessToken();
          if (token != null) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          final school = _schoolStorage.read();
          if (school != null) {
            options.headers['X-Tenant-Slug'] = school.slug;
          }
          handler.next(options);
        },
        onResponse: (response, handler) {
          // A successful call means the school isn't suspended (any longer,
          // if it once was) — clears the flag automatically on reactivation.
          if (_ref.read(accountSuspendedProvider)) {
            _ref.read(accountSuspendedProvider.notifier).state = false;
          }
          handler.next(response);
        },
        onError: (error, handler) async {
          final isUnauthorized = error.response?.statusCode == 401;
          final alreadyRetried = error.requestOptions.extra['retried'] == true;
          final isAuthRoute = error.requestOptions.path.contains('/auth/');

          if (isUnauthorized && !alreadyRetried && !isAuthRoute) {
            final refreshed = await _refreshToken();
            if (refreshed) {
              try {
                final retryOptions = error.requestOptions;
                retryOptions.extra['retried'] = true;
                final response = await _dio.fetch(retryOptions);
                return handler.resolve(response);
              } catch (_) {
                // fall through to the generic error below
              }
            }
          }

          final data = error.response?.data;
          if (data is Map && data['code'] == 'TENANT_SUSPENDED') {
            _ref.read(accountSuspendedProvider.notifier).state = true;
          }

          handler.reject(error);
        },
      ),
    );
  }

  Future<bool> _refreshToken() {
    // Share one in-flight refresh across every concurrent 401 instead of
    // letting each request race its own — see the field doc above.
    return _refreshFuture ??= _doRefreshToken().whenComplete(() => _refreshFuture = null);
  }

  Future<bool> _doRefreshToken() async {
    try {
      final refreshToken = await _tokenStorage.readRefreshToken();
      if (refreshToken == null) return false;
      final response = await _dio.post(
        '/auth/refresh',
        data: {'refreshToken': refreshToken},
      );
      final data = response.data as Map<String, dynamic>;
      await _tokenStorage.saveTokens(
        accessToken: data['accessToken'] as String,
        refreshToken: data['refreshToken'] as String,
      );
      return true;
    } catch (_) {
      await _tokenStorage.clearSession();
      return false;
    }
  }

  Future<T> _run<T>(Future<Response<dynamic>> Function() call) async {
    try {
      final response = await call();
      return response.data as T;
    } on DioException catch (e) {
      final data = e.response?.data;
      final message = (data is Map && data['message'] is String)
          ? data['message'] as String
          : (e.message ?? 'Something went wrong. Please try again.');
      throw ApiException(e.response?.statusCode, message);
    }
  }

  Future<T> get<T>(String path, {Map<String, dynamic>? query}) {
    return _run<T>(() => _dio.get(path, queryParameters: query));
  }

  Future<List<int>> getBytes(String path, {Map<String, dynamic>? query}) async {
    final bytes = await _run<List<int>>(
      () => _dio.get<List<int>>(
        path,
        queryParameters: query,
        options: Options(responseType: ResponseType.bytes),
      ),
    );
    return bytes;
  }

  Future<T> post<T>(String path, {Object? body}) {
    return _run<T>(() => _dio.post(path, data: body));
  }

  Future<T> patch<T>(String path, {Object? body}) {
    return _run<T>(() => _dio.patch(path, data: body));
  }

  Future<T> put<T>(String path, {Object? body}) {
    return _run<T>(() => _dio.put(path, data: body));
  }

  Future<T> delete<T>(String path) {
    return _run<T>(() => _dio.delete(path));
  }
}

final apiClientProvider = Provider<ApiClient>((ref) {
  return ApiClient(ref.watch(tokenStorageProvider), ref.watch(schoolStorageProvider), ref);
});
