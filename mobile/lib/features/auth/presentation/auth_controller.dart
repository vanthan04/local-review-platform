import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_review/core/errors/app_exception.dart';
import 'package:local_review/core/storage/token_store.dart';
import 'package:local_review/features/auth/data/auth_repository.dart';
import 'package:local_review/features/auth/domain/app_user.dart';
import 'package:local_review/features/telemetry/data/telemetry_repository.dart';
import 'package:local_review/features/telemetry/presentation/telemetry_controller.dart';

/// The signed-in user, or null when signed out.
///
/// Loading and error appear only while a saved session is being restored.
/// Forms show their own progress and errors.
class AuthController extends AsyncNotifier<AppUser?> {
  AuthRepository get _repository => ref.read(authRepositoryProvider);
  TokenStore get _tokens => ref.read(tokenStoreProvider);

  @override
  Future<AppUser?> build() async {
    final tokens = ref.watch(tokenStoreProvider);
    void onTokensChanged() {
      // Cleared after a failed refresh: the session has ended.
      if (tokens.current == null && state.value != null) {
        state = const AsyncData(null);
      }
    }

    tokens.addListener(onTokensChanged);
    ref.onDispose(() => tokens.removeListener(onTokensChanged));

    if (tokens.current == null && await tokens.restore() == null) return null;
    try {
      return await _repository.fetchMe();
    } on ApiException catch (error) {
      if (error.statusCode != 401) rethrow;
      await tokens.clear();
      return null;
    }
  }

  Future<void> login({required String email, required String password}) async {
    await _start(await _repository.login(email: email, password: password));
    ref.read(telemetryProvider.notifier).track(AppEvent.loginCompleted);
  }

  Future<void> register({
    required String email,
    required String password,
    required String username,
    required String displayName,
  }) async {
    await _start(
      await _repository.register(
        email: email,
        password: password,
        username: username,
        displayName: displayName,
      ),
    );
    ref.read(telemetryProvider.notifier).track(AppEvent.signUpCompleted);
  }

  Future<void> updateProfile({
    required String displayName,
    required String? bio,
    AvatarChange? avatar,
  }) async {
    _update(
      await _repository.updateMe(
        displayName: displayName,
        bio: bio,
        avatar: avatar,
      ),
    );
  }

  /// Loads the profile again. The link to the avatar works for a limited time.
  Future<void> reload() async => _update(await _repository.fetchMe());

  /// The user may have signed out while the answer was on its way.
  void _update(AppUser user) {
    if (_tokens.current != null && state.value?.id == user.id) {
      state = AsyncData(user);
    }
  }

  /// Forgets an account that the server has already deleted.
  Future<void> accountDeleted() async {
    await _tokens.clear();
    state = const AsyncData(null);
  }

  /// Signs out on this device even when the server cannot be reached.
  Future<void> logout() async {
    final tokens = _tokens.current;
    await _tokens.clear();
    state = const AsyncData(null);
    if (tokens == null) return;
    try {
      await _repository.logout(tokens.refreshToken);
    } on AppException {
      // The refresh token stays valid on the server until it expires.
    }
  }

  Future<void> _start(AuthSession session) async {
    await _tokens.save(session.tokens);
    state = AsyncData(session.user);
  }
}

final authControllerProvider = AsyncNotifierProvider<AuthController, AppUser?>(
  AuthController.new,
  // Screens offer a retry button instead.
  retry: (_, _) => null,
);
