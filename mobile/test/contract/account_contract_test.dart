import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_review_map/core/config/app_config.dart';
import 'package:local_review_map/core/errors/app_exception.dart';
import 'package:local_review_map/core/storage/token_store.dart';
import 'package:local_review_map/core/uuid.dart';
import 'package:local_review_map/features/auth/data/auth_repository.dart';
import 'package:local_review_map/features/auth/presentation/auth_controller.dart';
import 'package:local_review_map/features/contributions/data/activity_repository.dart';
import 'package:local_review_map/features/moderation/data/moderation_repository.dart';
import 'package:local_review_map/features/telemetry/data/telemetry_repository.dart';

import '../support/fakes.dart';

/// Runs against a real API. Skipped unless CONTRACT_API_URL is defined: see
/// README.md.
const apiUrl = String.fromEnvironment('CONTRACT_API_URL');

Matcher throwsCode(String code) =>
    throwsA(isA<ApiException>().having((error) => error.code, 'code', code));

void main() {
  test('stats, activity, usage data and deleting the account', () async {
    final container = ProviderContainer(
      overrides: [
        appConfigProvider.overrideWithValue(AppConfig(apiBaseUrl: apiUrl)),
        secureStorageProvider.overrideWithValue(FakeSecureStorage()),
      ],
    );
    addTearDown(container.dispose);
    await container.read(authControllerProvider.future);
    final auth = container.read(authControllerProvider.notifier);
    final repository = container.read(authRepositoryProvider);
    final activity = container.read(activityRepositoryProvider);
    final telemetry = container.read(telemetryRepositoryProvider);
    final name = 'contract_a${DateTime.now().millisecondsSinceEpoch}';
    await auth.register(
      email: '$name@example.com',
      password: 'first password',
      username: name,
      displayName: 'Kiểm thử',
    );
    expect(container.read(authControllerProvider).value!.isModerator, isFalse);
    expect((await activity.fetchStats()).submittedPlaces, 0);
    expect((await activity.fetchList()).items, isEmpty);
    await expectLater(
      container.read(moderationRepositoryProvider).fetchPlaces(),
      throwsCode('FORBIDDEN'),
    );

    await telemetry.sendEvents(randomUuid(), [
      for (final event in AppEvent.values)
        {
          'id': randomUuid(),
          'name': event.apiName,
          'properties': {'placeId': randomUuid(), 'resultCount': 3},
        },
    ]);
    await telemetry.sendError(
      randomUuid(),
      id: randomUuid(),
      type: '_TypeError',
      stack: '${StackTrace.current}',
    );

    await expectLater(
      repository.deleteMe('wrong password'),
      throwsCode('PASSWORD_INCORRECT'),
    );
    await repository.deleteMe('first password');
    await auth.accountDeleted();
    await expectLater(
      auth.login(email: '$name@example.com', password: 'first password'),
      throwsCode('INVALID_CREDENTIALS'),
    );
  }, skip: apiUrl.isEmpty ? 'Needs a running API' : false);
}
