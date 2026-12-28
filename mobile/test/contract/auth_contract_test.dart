import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_review_map/core/config/app_config.dart';
import 'package:local_review_map/core/errors/app_exception.dart';
import 'package:local_review_map/core/storage/token_store.dart';
import 'package:local_review_map/features/auth/data/auth_repository.dart';
import 'package:local_review_map/features/auth/presentation/auth_controller.dart';

import '../support/fakes.dart';

/// Runs the app's data layer against a real API and Mailpit. Skipped unless
/// CONTRACT_API_URL and CONTRACT_MAIL_URL are defined: see README.md.
const apiUrl = String.fromEnvironment('CONTRACT_API_URL');
const mailUrl = String.fromEnvironment('CONTRACT_MAIL_URL');

void main() {
  test('register, refresh, edit, reset password, log in and log out', () async {
    final storage = FakeSecureStorage();
    final container = ProviderContainer(
      overrides: [
        appConfigProvider.overrideWithValue(AppConfig(apiBaseUrl: apiUrl)),
        secureStorageProvider.overrideWithValue(storage),
      ],
    );
    addTearDown(container.dispose);
    final controller = container.read(authControllerProvider.notifier);
    final repository = container.read(authRepositoryProvider);
    final tokens = container.read(tokenStoreProvider);
    Future<String?> currentUser() async =>
        (await container.read(authControllerProvider.future))?.username;

    final name = 'contract_${DateTime.now().millisecondsSinceEpoch}';
    final email = '$name@example.com';
    expect(await currentUser(), isNull);
    await controller.register(
      email: email,
      password: 'first password',
      username: name,
      displayName: 'Kiểm thử',
    );
    expect(await currentUser(), name);

    final original = tokens.current!;
    await tokens.save(
      TokenPair(accessToken: 'not-valid', refreshToken: original.refreshToken),
    );
    final users = await Future.wait([
      repository.fetchMe(),
      repository.fetchMe(),
    ]);
    expect(users.map((user) => user.username), everyElement(name));
    expect(tokens.current!.refreshToken, isNot(original.refreshToken));

    await controller.updateProfile(displayName: 'Tên mới', bio: 'Cà phê');
    expect((await repository.fetchMe()).bio, 'Cà phê');

    await repository.requestPasswordReset(email);
    await repository.resetPassword(
      token: await _codeFromEmail(email),
      newPassword: 'second password',
    );
    await tokens.save(
      TokenPair(
        accessToken: 'not-valid',
        refreshToken: tokens.current!.refreshToken,
      ),
    );
    await expectLater(repository.fetchMe(), throwsA(isA<ApiException>()));
    expect(await currentUser(), isNull);

    await expectLater(
      controller.login(email: email, password: 'first password'),
      throwsA(
        isA<ApiException>().having(
          (e) => e.code,
          'code',
          'INVALID_CREDENTIALS',
        ),
      ),
    );
    await controller.login(email: email, password: 'second password');
    expect(await currentUser(), name);
    await controller.logout();
    expect(await currentUser(), isNull);
    expect(storage.values, isEmpty);
  }, skip: apiUrl.isEmpty || mailUrl.isEmpty ? 'Needs a running API' : false);
}

Future<String> _codeFromEmail(String email) async {
  final mail = Dio(BaseOptions(baseUrl: mailUrl));
  addTearDown(mail.close);
  for (var attempt = 0; attempt < 20; attempt++) {
    final search = await mail.get<Map<String, dynamic>>(
      '/api/v1/search',
      queryParameters: {'query': 'to:$email'},
    );
    final messages = search.data!['messages'] as List<dynamic>;
    if (messages.isNotEmpty) {
      final id = (messages.first as Map<String, dynamic>)['ID'];
      final message = await mail.get<Map<String, dynamic>>(
        '/api/v1/message/$id',
      );
      final text = message.data!['Text'] as String;
      return RegExp(
        r'^[\w-]{43}\s*$',
        multiLine: true,
      ).firstMatch(text)!.group(0)!.trim();
    }
    await Future<void>.delayed(const Duration(milliseconds: 250));
  }
  throw StateError('No password reset email arrived');
}
