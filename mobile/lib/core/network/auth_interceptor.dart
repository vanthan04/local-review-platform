import 'package:dio/dio.dart';
import 'package:local_review/core/storage/token_store.dart';

/// Adds the access token, and refreshes it once when the API answers 401.
class AuthInterceptor extends Interceptor {
  AuthInterceptor({
    required this._store,
    required this._authDio,
    required this._dio,
  });

  static const _retried = 'authRetried';

  final TokenStore _store;

  /// Client without this interceptor, used for the refresh call itself.
  final Dio _authDio;

  /// Client that owns this interceptor, used to repeat the request.
  final Dio _dio;

  Future<bool>? _refreshing;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final tokens = _store.current;
    if (tokens != null) {
      options.headers['Authorization'] = 'Bearer ${tokens.accessToken}';
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final request = err.requestOptions;
    final sent = request.headers['Authorization'];
    final current = _store.current;
    if (err.response?.statusCode != 401 ||
        sent == null ||
        current == null ||
        request.extra[_retried] == true) {
      return handler.next(err);
    }

    try {
      // Another request may already have refreshed the token.
      final hasNewToken = sent != 'Bearer ${current.accessToken}';
      if (!hasNewToken && !await _refreshOnce()) return handler.next(err);
      request.extra[_retried] = true;
      handler.resolve(await _dio.fetch<dynamic>(request));
    } on DioException catch (error) {
      handler.next(error);
    }
  }

  /// Concurrent callers share one refresh, because each token works only once.
  Future<bool> _refreshOnce() =>
      _refreshing ??= _refresh().whenComplete(() => _refreshing = null);

  /// Returns false when the session has ended. Throws when the server cannot
  /// be reached, so that being offline does not sign the user out.
  Future<bool> _refresh() async {
    final used = _store.current;
    if (used == null) return false;
    try {
      final response = await _authDio.post<Map<String, dynamic>>(
        'auth/refresh',
        data: {'refreshToken': used.refreshToken},
      );
      // The user signed out, or in again, while the request was running.
      if (!identical(_store.current, used)) return false;
      await _store.save(TokenPair.fromJson(response.data!));
      return true;
    } on DioException catch (error) {
      if (error.response?.statusCode != 401) rethrow;
      if (identical(_store.current, used)) await _store.clear();
      return false;
    }
  }
}
