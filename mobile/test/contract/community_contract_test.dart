import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_review_map/core/config/app_config.dart';
import 'package:local_review_map/core/errors/app_exception.dart';
import 'package:local_review_map/core/storage/token_store.dart';
import 'package:local_review_map/features/auth/presentation/auth_controller.dart';
import 'package:local_review_map/features/favorites/data/favorites_repository.dart';
import 'package:local_review_map/features/map/domain/geo.dart';
import 'package:local_review_map/features/places/data/places_repository.dart';
import 'package:local_review_map/features/places/domain/place.dart';
import 'package:local_review_map/features/reports/data/reports_repository.dart';
import 'package:local_review_map/features/reviews/data/reviews_repository.dart';

import '../support/fakes.dart';

/// Runs against a real API that has the sample places. Skipped unless
/// CONTRACT_API_URL is defined: see README.md.
const apiUrl = String.fromEnvironment('CONTRACT_API_URL');

Matcher throwsCode(String code) =>
    throwsA(isA<ApiException>().having((error) => error.code, 'code', code));

void main() {
  test('save, report and correct a place, and list contributions', () async {
    final container = ProviderContainer(
      overrides: [
        appConfigProvider.overrideWithValue(AppConfig(apiBaseUrl: apiUrl)),
        secureStorageProvider.overrideWithValue(FakeSecureStorage()),
      ],
    );
    addTearDown(container.dispose);
    final places = container.read(placesRepositoryProvider);
    final reviews = container.read(reviewsRepositoryProvider);
    final favorites = container.read(favoritesRepositoryProvider);
    final reports = container.read(reportsRepositoryProvider);
    await container.read(authControllerProvider.future);
    final name = 'contract_m${DateTime.now().millisecondsSinceEpoch}';
    await container
        .read(authControllerProvider.notifier)
        .register(
          email: '$name@example.com',
          password: 'first password',
          username: name,
          displayName: 'Kiểm thử',
        );
    // Another place than the review contract test, which may run meanwhile.
    final list = await places.fetchList(origin: hoChiMinhCity);
    final place = list.items.last;

    expect(await favorites.isSaved(place.id), isFalse);
    await favorites.setSaved(place.id, saved: true);
    await favorites.setSaved(place.id, saved: true);
    expect(await favorites.isSaved(place.id), isTrue);
    expect((await favorites.fetchList()).items.single.name, place.name);
    await favorites.setSaved(place.id, saved: false);
    expect((await favorites.fetchList()).items, isEmpty);

    for (final reason in ReportReason.values) {
      Future<void> send() => reports.send(
        ReportTarget.place,
        place.id,
        reason: reason,
        description: 'Kiểm thử',
      );
      await (reason == ReportReason.values.first
          ? send()
          : expectLater(send(), throwsCode('REPORT_ALREADY_EXISTS')));
    }

    final changes = (
      name: '${place.name} mới',
      address: null,
      position: (latitude: 10.5, longitude: 106.5),
    );
    await places.suggestEdit(place.id, changes, note: 'Kiểm thử');
    await expectLater(
      places.suggestEdit(place.id, changes),
      throwsCode('EDIT_SUGGESTION_PENDING'),
    );
    expect((await places.fetchPlace(place.id)).name, place.name);

    await reviews.create(place.id, (
      rating: 4,
      content: null,
      mediaIds: const [],
    ));
    final mine = (await reviews.fetchAllMine()).items.single;
    expect(mine.placeId, place.id);
    expect(mine.placeName, place.name);
    await reviews.delete(mine.review.id);
    expect((await reviews.fetchAllMine()).items, isEmpty);

    expect((await places.fetchMine()).items, isEmpty);
    expect((await places.fetchPlace(place.id)).status, PlaceStatus.published);
  }, skip: apiUrl.isEmpty ? 'Needs a running API' : false);
}
