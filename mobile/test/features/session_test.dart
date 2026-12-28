import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_review_map/core/errors/app_exception.dart';
import 'package:local_review_map/features/auth/data/auth_repository.dart';
import 'package:local_review_map/features/auth/presentation/auth_controller.dart';

import '../support/fakes.dart';

void main() {
  late FakeApi api;
  late FakeSecureStorage storage;
  late ProviderContainer container;

  setUp(() {
    api = FakeApi();
    storage = FakeSecureStorage();
    container = createContainer(api, storage);
    addTearDown(container.dispose);
  });

  Future<String?> currentUser() async =>
      (await container.read(authControllerProvider.future))?.username;
  AuthController controller() =>
      container.read(authControllerProvider.notifier);
  Future<void> login() =>
      controller().login(email: FakeApi.email, password: 'password-1');

  test('starts signed out without calling the API', () async {
    expect(await currentUser(), isNull);
    expect(api.requests, isEmpty);
  });

  test('restores a saved session', () async {
    saveSession(api, storage);
    expect(await currentUser(), 'lan');
  });

  test('ignores unreadable saved data', () async {
    storage.values['auth_tokens'] = 'broken';
    expect(await currentUser(), isNull);
    expect(storage.values, isEmpty);
  });

  test('login saves the tokens, and a wrong password does not', () async {
    await currentUser();
    await expectLater(
      controller().login(email: FakeApi.email, password: 'wrong'),
      throwsA(isA<ApiException>()),
    );
    expect(storage.values, isEmpty);
    await login();
    expect(await currentUser(), 'lan');
    expect(storage.values['auth_tokens'], contains('refresh-1'));
  });

  test('concurrent requests share one refresh', () async {
    await currentUser();
    await login();
    api.expireAccessToken();
    final repository = container.read(authRepositoryProvider);
    final users = await Future.wait([
      repository.fetchMe(),
      repository.fetchMe(),
      repository.fetchMe(),
    ]);
    expect(users.map((user) => user.username), everyElement('lan'));
    expect(api.refreshCount, 1);
    expect(storage.values['auth_tokens'], contains('refresh-2'));
  });

  test('signs out when the refresh token is rejected', () async {
    await currentUser();
    await login();
    api.endSession();
    await expectLater(
      container.read(authRepositoryProvider).fetchMe(),
      throwsA(isA<ApiException>()),
    );
    expect(api.refreshCount, 1);
    expect(await currentUser(), isNull);
    expect(storage.values, isEmpty);
  });

  test('stays signed in when offline', () async {
    await currentUser();
    await login();
    api.offline = true;
    await expectLater(
      container.read(authRepositoryProvider).fetchMe(),
      throwsA(isA<NetworkException>()),
    );
    expect(await currentUser(), 'lan');
    expect(storage.values, isNotEmpty);
  });

  test('keeps the saved session when the app starts offline', () async {
    saveSession(api, storage);
    api.offline = true;
    await expectLater(currentUser(), throwsA(isA<NetworkException>()));
    expect(storage.values, isNotEmpty);
    api.offline = false;
    container.invalidate(authControllerProvider);
    expect(await currentUser(), 'lan');
  });

  test('logout clears this device even when offline', () async {
    await currentUser();
    await login();
    api.offline = true;
    await controller().logout();
    expect(await currentUser(), isNull);
    expect(storage.values, isEmpty);
  });
}
