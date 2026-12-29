import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_review/core/config/app_config.dart';
import 'package:local_review/core/errors/app_exception.dart';
import 'package:local_review/core/network/auth_interceptor.dart';
import 'package:local_review/core/storage/token_store.dart';

Dio _createDio(Ref ref) {
  // Dio resolves relative paths only against a base URL ending in a slash.
  final baseUrl = ref.watch(appConfigProvider).apiBaseUrl.toString();
  final dio = Dio(
    BaseOptions(
      baseUrl: baseUrl.endsWith('/') ? baseUrl : '$baseUrl/',
      connectTimeout: const Duration(seconds: 10),
      sendTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
    ),
  );
  ref.onDispose(dio.close);
  return dio;
}

/// Client for the public `auth/` endpoints. It never sends an access token.
final authDioProvider = Provider<Dio>(_createDio);

/// Client for everything else. It signs requests and refreshes the session.
final dioProvider = Provider<Dio>((ref) {
  final dio = _createDio(ref);
  dio.interceptors.add(
    AuthInterceptor(
      store: ref.watch(tokenStoreProvider),
      authDio: ref.watch(authDioProvider),
      dio: dio,
    ),
  );
  return dio;
});

/// Client for signed storage URLs. It must never send an access token.
final uploadDioProvider = Provider<Dio>((ref) {
  final dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 10),
      sendTimeout: const Duration(minutes: 2),
      receiveTimeout: const Duration(seconds: 30),
    ),
  );
  ref.onDispose(dio.close);
  return dio;
});

/// Runs an API call and converts Dio failures to [AppException].
Future<T> guardApiCall<T>(Future<T> Function() call) async {
  try {
    return await call();
  } on DioException catch (error, stackTrace) {
    Error.throwWithStackTrace(AppException.fromDio(error), stackTrace);
  }
}
