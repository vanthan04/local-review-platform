import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_review_map/core/config/app_config.dart';
import 'package:local_review_map/core/errors/app_exception.dart';
import 'package:local_review_map/core/storage/token_store.dart';
import 'package:local_review_map/features/auth/presentation/auth_controller.dart';
import 'package:local_review_map/features/map/domain/geo.dart';
import 'package:local_review_map/features/media/data/media_repository.dart';
import 'package:local_review_map/features/places/data/places_repository.dart';
import 'package:local_review_map/features/reviews/data/reviews_repository.dart';
import 'package:local_review_map/features/reviews/domain/review.dart';

import '../support/fakes.dart';

/// Runs against a real API that has the sample places. Skipped unless
/// CONTRACT_API_URL is defined: see README.md.
const apiUrl = String.fromEnvironment('CONTRACT_API_URL');

void main() {
  test('write, read, edit and delete a review', () async {
    final container = ProviderContainer(
      overrides: [
        appConfigProvider.overrideWithValue(AppConfig(apiBaseUrl: apiUrl)),
        secureStorageProvider.overrideWithValue(FakeSecureStorage()),
      ],
    );
    addTearDown(container.dispose);
    final reviews = container.read(reviewsRepositoryProvider);
    final places = container.read(placesRepositoryProvider);
    final media = container.read(mediaRepositoryProvider);
    await container.read(authControllerProvider.future);
    final name = 'contract_r${DateTime.now().millisecondsSinceEpoch}';
    await container
        .read(authControllerProvider.notifier)
        .register(
          email: '$name@example.com',
          password: 'first password',
          username: name,
          displayName: 'Kiểm thử',
        );
    final list = await places.fetchList(origin: hoChiMinhCity);
    final place = list.items.first;
    final before = await reviews.fetchMine(place.id);
    expect(before.review, isNull);
    expect(before.canWrite, isTrue);

    final photo = await media.upload(pngBytes, MediaPurpose.reviewImage);
    final draft = (rating: 5, content: 'Rất ngon', mediaIds: [photo]);
    await reviews.create(place.id, draft);
    await expectLater(
      reviews.create(place.id, draft),
      throwsA(
        isA<ApiException>().having(
          (error) => error.code,
          'code',
          'REVIEW_ALREADY_EXISTS',
        ),
      ),
    );
    final written = (await reviews.fetchMine(place.id)).review!;
    expect(written.authorName, 'Kiểm thử');
    expect(written.content, 'Rất ngon');
    expect(written.isPublished, isTrue);
    expect(written.photos.single.mediaId, photo);
    for (final sort in ReviewSort.values) {
      final page = await reviews.fetchList(place.id, sort: sort);
      expect(page.items.map((r) => r.id), contains(written.id));
    }
    final rated = await places.fetchPlace(place.id);
    expect(rated.reviewCount, place.reviewCount + 1);

    await reviews.update(written.id, (
      rating: 2,
      content: null,
      mediaIds: const [],
    ));
    final edited = (await reviews.fetchMine(place.id)).review!;
    expect(edited.rating, 2);
    expect(edited.content, isNull);
    expect(edited.photos, isEmpty);

    await reviews.delete(written.id);
    expect((await reviews.fetchMine(place.id)).review, isNull);
    final after = await places.fetchPlace(place.id);
    expect(after.reviewCount, place.reviewCount);
  }, skip: apiUrl.isEmpty ? 'Needs a running API' : false);
}
