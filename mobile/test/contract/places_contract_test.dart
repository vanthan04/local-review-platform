import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_review_map/core/config/app_config.dart';
import 'package:local_review_map/core/storage/token_store.dart';
import 'package:local_review_map/core/uuid.dart';
import 'package:local_review_map/features/auth/presentation/auth_controller.dart';
import 'package:local_review_map/features/map/domain/geo.dart';
import 'package:local_review_map/features/media/data/media_repository.dart';
import 'package:local_review_map/features/places/data/places_repository.dart';
import 'package:local_review_map/features/places/domain/place.dart';
import 'package:local_review_map/features/places/domain/place_filters.dart';

import '../support/fakes.dart';

/// Runs against a real API and photo storage. Skipped unless CONTRACT_API_URL
/// is defined: see README.md.
const apiUrl = String.fromEnvironment('CONTRACT_API_URL');

void main() {
  test('upload photos, submit a place and set an avatar', () async {
    final container = ProviderContainer(
      overrides: [
        appConfigProvider.overrideWithValue(AppConfig(apiBaseUrl: apiUrl)),
        secureStorageProvider.overrideWithValue(FakeSecureStorage()),
      ],
    );
    addTearDown(container.dispose);
    final auth = container.read(authControllerProvider.notifier);
    final media = container.read(mediaRepositoryProvider);
    final places = container.read(placesRepositoryProvider);
    await container.read(authControllerProvider.future);
    final name = 'contract_p${DateTime.now().millisecondsSinceEpoch}';
    await auth.register(
      email: '$name@example.com',
      password: 'first password',
      username: name,
      displayName: 'Kiểm thử',
    );

    final categories = await places.fetchCategories();
    expect(categories, hasLength(8));

    double? progress;
    final photo = await media.upload(
      pngBytes,
      MediaPurpose.placeImage,
      onProgress: (value) => progress = value,
    );
    expect(progress, 1);
    final place = NewPlace(
      requestId: randomUuid(),
      name: 'Địa điểm kiểm thử',
      categoryId: categories.first.id,
      address: '1 Đường Ví Dụ',
      position: hoChiMinhCity,
      mediaIds: [photo],
    );
    final first = await places.submit(place) as PlaceSubmitted;
    final repeated = await places.submit(place) as PlaceSubmitted;
    expect(repeated.placeId, first.placeId);
    final created = await places.fetchPlace(first.placeId);
    expect(created.name, 'Địa điểm kiểm thử');
    expect(created.imageUrls, hasLength(1));
    final map = await places.fetchInArea((
      north: 10.8,
      south: 10.75,
      east: 106.75,
      west: 106.65,
    ));
    // Not approved yet, so it must not be on the map or in the list.
    expect(map.markers.map((m) => m.id), isNot(contains(first.placeId)));
    for (final sort in PlaceSort.values) {
      final list = await places.fetchList(
        origin: hoChiMinhCity,
        filters: (
          query: 'địa điểm kiểm',
          categoryId: categories.first.id,
          minRating: null,
        ),
        options: (sort: sort, radiusKm: 10),
      );
      expect(list.items.map((p) => p.id), isNot(contains(first.placeId)));
    }

    final avatar = await media.upload(pngBytes, MediaPurpose.avatar);
    await auth.updateProfile(
      displayName: 'Kiểm thử',
      bio: null,
      avatar: (mediaId: avatar),
    );
    final user = await container.read(authControllerProvider.future);
    final client = Dio();
    addTearDown(client.close);
    final image = await client.get<List<int>>(
      user!.avatarUrl!,
      options: Options(responseType: ResponseType.bytes),
    );
    expect(image.headers.value('content-type'), 'image/jpeg');
  }, skip: apiUrl.isEmpty ? 'Needs a running API' : false);
}
