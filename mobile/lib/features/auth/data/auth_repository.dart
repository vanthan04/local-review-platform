import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_review/core/network/api_client.dart';
import 'package:local_review/core/storage/token_store.dart';
import 'package:local_review/features/auth/domain/app_user.dart';

/// A new avatar, or its removal when `mediaId` is null.
typedef AvatarChange = ({String? mediaId});

typedef AuthSession = ({TokenPair tokens, AppUser user});

class AuthRepository {
  const AuthRepository({required this._authDio, required this._dio});

  final Dio _authDio;
  final Dio _dio;

  Future<AuthSession> login({
    required String email,
    required String password,
  }) => _startSession('auth/login', {'email': email, 'password': password});

  Future<AuthSession> register({
    required String email,
    required String password,
    required String username,
    required String displayName,
  }) => _startSession('auth/register', {
    'email': email,
    'password': password,
    'username': username,
    'displayName': displayName,
  });

  Future<void> logout(String refreshToken) => guardApiCall(
    () => _authDio.post<void>(
      'auth/logout',
      data: {'refreshToken': refreshToken},
    ),
  );

  Future<void> requestPasswordReset(String email) => guardApiCall(
    () => _authDio.post<void>('auth/forgot-password', data: {'email': email}),
  );

  Future<void> resetPassword({
    required String token,
    required String newPassword,
  }) => guardApiCall(
    () => _authDio.post<void>(
      'auth/reset-password',
      data: {'token': token, 'newPassword': newPassword},
    ),
  );

  Future<AppUser> fetchMe() => guardApiCall(() async {
    final response = await _dio.get<Map<String, dynamic>>('users/me');
    return AppUser.fromJson(response.data!);
  });

  Future<AppUser> updateMe({
    required String displayName,
    required String? bio,
    AvatarChange? avatar,
  }) => guardApiCall(() async {
    final response = await _dio.patch<Map<String, dynamic>>(
      'users/me',
      data: {
        'displayName': displayName,
        'bio': bio,
        if (avatar != null) 'avatarMediaId': avatar.mediaId,
      },
    );
    return AppUser.fromJson(response.data!);
  });

  /// Cannot be undone.
  Future<void> deleteMe(String password) => guardApiCall(
    () => _dio.delete<void>('users/me', data: {'password': password}),
  );

  Future<AuthSession> _startSession(String path, Map<String, String> data) =>
      guardApiCall(() async {
        final response = await _authDio.post<Map<String, dynamic>>(
          path,
          data: data,
        );
        final body = response.data!;
        return (
          tokens: TokenPair.fromJson(body),
          user: AppUser.fromJson(body['user'] as Map<String, dynamic>),
        );
      });
}

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(
    authDio: ref.watch(authDioProvider),
    dio: ref.watch(dioProvider),
  ),
);
