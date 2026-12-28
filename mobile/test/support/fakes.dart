import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_review_map/core/config/app_config.dart';
import 'package:local_review_map/core/network/api_client.dart';
import 'package:local_review_map/core/storage/token_store.dart';

class FakeSecureStorage implements SecureStorage {
  final values = <String, String>{};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async => values[key] = value;

  @override
  Future<void> delete(String key) async => values.remove(key);
}

/// Behaves like the auth endpoints of the API, for a single account.
class FakeApi implements HttpClientAdapter {
  static const email = 'lan@example.com';

  String password = 'password-1';
  String resetCode = 'code-1';
  bool offline = false;
  int refreshCount = 0;
  final requests = <String>[];
  Map<String, dynamic> user = {
    'id': 'user-1',
    'email': email,
    'username': 'lan',
    'displayName': 'Lan',
    'bio': null,
  };

  int _issued = 0;
  String? _access;
  String? _refresh;

  Map<String, dynamic> issueTokens() {
    _issued++;
    return {
      'accessToken': _access = 'access-$_issued',
      'refreshToken': _refresh = 'refresh-$_issued',
    };
  }

  void expireAccessToken() => _access = null;

  void endSession() => _access = _refresh = null;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final route = '${options.method} ${options.uri.path}';
    requests.add(route);
    if (offline) {
      throw DioException.connectionError(
        requestOptions: options,
        reason: 'offline',
      );
    }
    final (status, body) = _answer(route, options);
    return ResponseBody.fromString(
      body == null ? '' : jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  (int, Object?) _answer(String route, RequestOptions options) {
    final data = options.data as Map<String, dynamic>? ?? const {};
    switch (route) {
      case 'POST /api/v1/auth/login':
        return data['email'] == email && data['password'] == password
            ? (200, {...issueTokens(), 'user': user})
            : _error(401, 'INVALID_CREDENTIALS');
      case 'POST /api/v1/auth/register':
        if (data['email'] == email) return _error(409, 'EMAIL_ALREADY_USED');
        user = {...user, ...data}..remove('password');
        return (201, {...issueTokens(), 'user': user});
      case 'POST /api/v1/auth/refresh':
        refreshCount++;
        return data['refreshToken'] == _refresh
            ? (200, issueTokens())
            : _error(401, 'REFRESH_TOKEN_INVALID');
      case 'POST /api/v1/auth/logout':
        endSession();
        return (204, null);
      case 'POST /api/v1/auth/forgot-password':
        return (202, {'status': 'accepted'});
      case 'POST /api/v1/auth/reset-password':
        if (data['token'] != resetCode) {
          return _error(422, 'RESET_TOKEN_INVALID');
        }
        password = data['newPassword'] as String;
        return (204, null);
    }
    if (_access == null ||
        options.headers['Authorization'] != 'Bearer $_access') {
      return _error(401, 'TOKEN_EXPIRED');
    }
    if (route == 'PATCH /api/v1/users/me') user = {...user, ...data};
    return (200, user);
  }

  (int, Object?) _error(int status, String code) => (
    status,
    {'statusCode': status, 'code': code, 'message': code, 'requestId': 'r'},
  );

  @override
  void close({bool force = false}) {}
}

ProviderContainer createContainer(FakeApi api, FakeSecureStorage storage) {
  final container = ProviderContainer(
    overrides: [
      appConfigProvider.overrideWithValue(
        AppConfig(apiBaseUrl: 'http://api.test/api/v1'),
      ),
      secureStorageProvider.overrideWithValue(storage),
    ],
  );
  container.read(authDioProvider).httpClientAdapter = api;
  container.read(dioProvider).httpClientAdapter = api;
  return container;
}

/// Saves tokens as an earlier run of the app would have.
void saveSession(FakeApi api, FakeSecureStorage storage) =>
    storage.values['auth_tokens'] = jsonEncode(api.issueTokens());
