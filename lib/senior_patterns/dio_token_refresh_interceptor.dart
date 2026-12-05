// dio_token_refresh_interceptor.dart
//
// Production-grade Dio interceptor that:
//   1. Serialises concurrent 401 responses — only one token refresh runs at a
//      time; every other failing request queues behind it.
//   2. Retries all queued requests with the new access token automatically.
//   3. Applies exponential back-off (1 s → 2 s → 4 s) on network errors.
//   4. Throws [AuthException] and clears stored tokens when refresh itself
//      fails, forcing the caller (e.g. a BLoC) to redirect to login.
//
// Dependencies (pubspec.yaml):
//   dio: ^5.4.0
//   (optional) flutter_secure_storage or shared_preferences for token storage

import 'dart:async';

import 'package:dio/dio.dart';

// ---------------------------------------------------------------------------
// Custom exceptions
// ---------------------------------------------------------------------------

/// Thrown when a token refresh fails and the user must re-authenticate.
class AuthException implements Exception {
  final String message;
  const AuthException([this.message = 'Session expired. Please log in again.']);

  @override
  String toString() => 'AuthException: $message';
}

/// Thrown after exhausting all retry attempts on a network error.
class MaxRetriesExceededException implements Exception {
  final int attempts;
  const MaxRetriesExceededException(this.attempts);

  @override
  String toString() =>
      'MaxRetriesExceededException: failed after $attempts attempts';
}

// ---------------------------------------------------------------------------
// Token storage abstraction
// ---------------------------------------------------------------------------
//
// Decouple token persistence from the interceptor so it works with any storage
// backend (flutter_secure_storage, shared_preferences, in-memory for tests).

abstract class TokenStorage {
  Future<String?> getAccessToken();
  Future<String?> getRefreshToken();
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  });
  Future<void> clearTokens();
}

/// In-memory implementation — useful for unit tests and demos.
class InMemoryTokenStorage implements TokenStorage {
  String? _accessToken;
  String? _refreshToken;

  @override
  Future<String?> getAccessToken() async => _accessToken;

  @override
  Future<String?> getRefreshToken() async => _refreshToken;

  @override
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    _accessToken = accessToken;
    _refreshToken = refreshToken;
  }

  @override
  Future<void> clearTokens() async {
    _accessToken = null;
    _refreshToken = null;
  }
}

// ---------------------------------------------------------------------------
// Token refresh service
// ---------------------------------------------------------------------------

/// Calls the auth endpoint and returns a fresh token pair.
///
/// Replace [_refreshEndpoint] and the response-body key names to match your
/// backend.  Using a *separate* Dio instance (without this interceptor) avoids
/// an infinite 401 loop on the refresh call itself.
class TokenRefreshService {
  static const String _refreshEndpoint = '/auth/refresh';

  final Dio _dio;

  TokenRefreshService({Dio? dio})
      : _dio = dio ??
            Dio(BaseOptions(
              baseUrl: 'https://api.example.com',
              connectTimeout: const Duration(seconds: 10),
              receiveTimeout: const Duration(seconds: 10),
            ));

  /// Returns a map with keys `accessToken` and `refreshToken`.
  Future<Map<String, String>> refresh(String refreshToken) async {
    final response = await _dio.post<Map<String, dynamic>>(
      _refreshEndpoint,
      data: {'refresh_token': refreshToken},
    );

    final body = response.data;
    if (body == null ||
        body['access_token'] == null ||
        body['refresh_token'] == null) {
      throw AuthException('Invalid token refresh response from server.');
    }

    return {
      'accessToken': body['access_token'] as String,
      'refreshToken': body['refresh_token'] as String,
    };
  }
}

// ---------------------------------------------------------------------------
// TokenRefreshInterceptor
// ---------------------------------------------------------------------------

class TokenRefreshInterceptor extends Interceptor {
  // ---- Configuration ----
  static const int _maxRetries = 3;
  // Exponential back-off delays: attempt 1 → 1 s, 2 → 2 s, 3 → 4 s
  static const List<Duration> _backoffDelays = [
    Duration(seconds: 1),
    Duration(seconds: 2),
    Duration(seconds: 4),
  ];

  // ---- Dependencies ----
  final Dio _dio;
  final TokenStorage _tokenStorage;
  final TokenRefreshService _refreshService;

  // ---- Concurrency guard ----
  //
  // Only one refresh call should ever be in-flight.  Additional 401 responses
  // that arrive while a refresh is running must wait for it to complete and
  // then retry with the resulting token — not each trigger their own refresh.
  bool _isRefreshing = false;
  Completer<String>? _refreshCompleter;

  // Requests that arrived while a refresh was already running are stored here
  // so they can be retried after the single refresh resolves.
  final List<({RequestOptions options, ErrorInterceptorHandler handler})>
      _pendingRequests = [];

  TokenRefreshInterceptor({
    required Dio dio,
    required TokenStorage tokenStorage,
    TokenRefreshService? refreshService,
  })  : _dio = dio,
        _tokenStorage = tokenStorage,
        _refreshService = refreshService ?? TokenRefreshService();

  // -------------------------------------------------------------------------
  // onRequest — attach the current access token to every outgoing request
  // -------------------------------------------------------------------------

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final token = await _tokenStorage.getAccessToken();
    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  // -------------------------------------------------------------------------
  // onError — handle 401s and network errors
  // -------------------------------------------------------------------------

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    // ---- Network / timeout errors — apply exponential back-off and retry ----
    if (_isNetworkError(err)) {
      await _retryWithBackoff(err, handler);
      return;
    }

    // ---- 401 Unauthorised — refresh token then retry ----
    if (err.response?.statusCode == 401) {
      await _handle401(err, handler);
      return;
    }

    // All other errors pass through unchanged.
    handler.next(err);
  }

  // -------------------------------------------------------------------------
  // 401 handling — serialised refresh + queued retry
  // -------------------------------------------------------------------------

  Future<void> _handle401(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    if (_isRefreshing) {
      // Another coroutine is already refreshing.  Queue this request and wait
      // for the shared Completer to resolve with the new access token.
      _pendingRequests.add((options: err.requestOptions, handler: handler));

      try {
        // _refreshCompleter is guaranteed non-null here because _isRefreshing
        // can only be true after we set _refreshCompleter below.
        final newToken = await _refreshCompleter!.future;
        await _retryRequest(err.requestOptions, newToken, handler);
      } catch (_) {
        // The refresh that another coroutine initiated has failed.  Propagate
        // the original 401 error; _clearAndThrow already cleared storage.
        handler.next(err);
      }
      return;
    }

    // This coroutine is the first to see a 401 — it owns the refresh.
    _isRefreshing = true;
    _refreshCompleter = Completer<String>();

    try {
      final refreshToken = await _tokenStorage.getRefreshToken();
      if (refreshToken == null || refreshToken.isEmpty) {
        throw AuthException('No refresh token available.');
      }

      final tokens = await _refreshService.refresh(refreshToken);
      final newAccessToken = tokens['accessToken']!;
      final newRefreshToken = tokens['refreshToken']!;

      await _tokenStorage.saveTokens(
        accessToken: newAccessToken,
        refreshToken: newRefreshToken,
      );

      // Signal all waiting coroutines that the new token is ready.
      _refreshCompleter!.complete(newAccessToken);

      // Retry the request that originally triggered the 401.
      await _retryRequest(err.requestOptions, newAccessToken, handler);

      // Retry every request that was queued while we were refreshing.
      //
      // We iterate over a snapshot because _retryRequest is async and
      // _pendingRequests could theoretically be modified on re-entry
      // (though that is not possible here since _isRefreshing is still true).
      final snapshot = List.of(_pendingRequests);
      _pendingRequests.clear();
      for (final pending in snapshot) {
        await _retryRequest(
          pending.options,
          newAccessToken,
          pending.handler,
        );
      }
    } catch (e) {
      // Refresh failed — clear all tokens and reject everything.
      await _tokenStorage.clearTokens();

      final authError = e is AuthException ? e : AuthException(e.toString());

      // Notify all waiting coroutines that the refresh failed.
      if (!_refreshCompleter!.isCompleted) {
        _refreshCompleter!.completeError(authError);
      }

      // Reject queued requests.
      final snapshot = List.of(_pendingRequests);
      _pendingRequests.clear();
      for (final pending in snapshot) {
        pending.handler.reject(
          DioException(
            requestOptions: pending.options,
            error: authError,
            type: DioExceptionType.unknown,
          ),
        );
      }

      // Reject the original request.
      handler.reject(
        DioException(
          requestOptions: err.requestOptions,
          error: authError,
          type: DioExceptionType.unknown,
        ),
      );
    } finally {
      _isRefreshing = false;
      _refreshCompleter = null;
    }
  }

  // -------------------------------------------------------------------------
  // Exponential back-off retry for network errors
  // -------------------------------------------------------------------------

  Future<void> _retryWithBackoff(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final attempt = _retryCount(err.requestOptions);

    if (attempt >= _maxRetries) {
      handler.reject(
        DioException(
          requestOptions: err.requestOptions,
          error: MaxRetriesExceededException(_maxRetries),
          type: DioExceptionType.unknown,
        ),
      );
      return;
    }

    // Store the attempt count in the request's extra map so it survives
    // the retry cycle.
    final options = err.requestOptions;
    options.extra['_retryCount'] = attempt + 1;

    final delay = _backoffDelays[attempt];
    await Future<void>.delayed(delay);

    try {
      final response = await _dio.fetch<dynamic>(options);
      handler.resolve(response);
    } on DioException catch (retryErr) {
      // The retry itself may fail — let onError handle it again (recursively
      // up to _maxRetries).
      handler.next(retryErr);
    }
  }

  // -------------------------------------------------------------------------
  // Helpers
  // -------------------------------------------------------------------------

  /// Clones [options] with the new [token] and re-executes the request.
  Future<void> _retryRequest(
    RequestOptions options,
    String token,
    ErrorInterceptorHandler handler,
  ) async {
    options.headers['Authorization'] = 'Bearer $token';
    try {
      final response = await _dio.fetch<dynamic>(options);
      handler.resolve(response);
    } on DioException catch (e) {
      handler.next(e);
    }
  }

  /// Reads the retry counter embedded in [options.extra].
  int _retryCount(RequestOptions options) {
    return (options.extra['_retryCount'] as int?) ?? 0;
  }

  /// Returns true for errors that represent transient network failures (no
  /// response received) rather than server-side errors (which have a response).
  bool _isNetworkError(DioException err) {
    return err.response == null &&
        (err.type == DioExceptionType.connectionTimeout ||
            err.type == DioExceptionType.receiveTimeout ||
            err.type == DioExceptionType.sendTimeout ||
            err.type == DioExceptionType.connectionError ||
            err.type == DioExceptionType.unknown);
  }
}

// ---------------------------------------------------------------------------
// Factory helper — wire everything together
// ---------------------------------------------------------------------------

/// Creates a [Dio] instance pre-configured with [TokenRefreshInterceptor].
///
/// Usage:
/// ```dart
/// final tokenStorage = InMemoryTokenStorage();
/// final dio = buildAuthenticatedDio(
///   baseUrl: 'https://api.example.com',
///   tokenStorage: tokenStorage,
/// );
/// ```
Dio buildAuthenticatedDio({
  required String baseUrl,
  required TokenStorage tokenStorage,
  List<Interceptor> additionalInterceptors = const [],
}) {
  final dio = Dio(
    BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
      headers: {'Accept': 'application/json'},
    ),
  );

  dio.interceptors.addAll([
    TokenRefreshInterceptor(
      dio: dio,
      tokenStorage: tokenStorage,
    ),
    ...additionalInterceptors,
  ]);

  // Log in debug mode only — never log tokens in production builds.
  assert(() {
    dio.interceptors.add(LogInterceptor(
      requestBody: false, // avoid logging sensitive payloads
      responseBody: false,
    ));
    return true;
  }());

  return dio;
}
