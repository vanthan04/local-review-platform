import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_review/core/network/api_client.dart';
import 'package:local_review/features/map/domain/geo.dart';
import 'package:local_review/features/map/domain/map_marker.dart';
import 'package:local_review/features/places/domain/place.dart';
import 'package:local_review/features/places/domain/place_filters.dart';
import 'package:local_review/shared/paging/paged_notifier.dart';

class PlacesRepository {
  const PlacesRepository(this._dio);

  final Dio _dio;

  Future<List<PlaceCategory>> fetchCategories() => guardApiCall(() async {
    final response = await _dio.get<List<dynamic>>('categories');
    return [
      for (final json in response.data!)
        PlaceCategory.fromJson(json as Map<String, dynamic>),
    ];
  });

  Future<({List<MapMarker> markers, bool truncated})> fetchInArea(
    GeoArea area, {
    PlaceFilters filters = noFilters,
    CancelToken? cancelToken,
  }) => guardApiCall(() async {
    final response = await _dio.get<Map<String, dynamic>>(
      'places/map',
      queryParameters: {
        'north': area.north,
        'south': area.south,
        'east': area.east,
        'west': area.west,
        ..._filterQuery(filters),
      },
      cancelToken: cancelToken,
    );
    return (
      markers: [
        for (final json in response.data!['items'] as List<dynamic>)
          if (json case {
            'id': final String id,
            'latitude': final num latitude,
            'longitude': final num longitude,
          })
            MapMarker(
              id: id,
              position: (
                latitude: latitude.toDouble(),
                longitude: longitude.toDouble(),
              ),
            ),
      ],
      truncated: response.data!['truncated'] as bool,
    );
  });

  /// Pages of places around [origin]. Pass the last [cursor] for the next one.
  Future<({List<PlaceSummary> items, String? nextCursor})> fetchList({
    required GeoPoint origin,
    PlaceFilters filters = noFilters,
    PlaceListOptions options = defaultListOptions,
    String? cursor,
    CancelToken? cancelToken,
  }) => guardApiCall(() async {
    final response = await _dio.get<Map<String, dynamic>>(
      'places',
      queryParameters: {
        'latitude': origin.latitude,
        'longitude': origin.longitude,
        'sort': options.sort.name,
        if (options.radiusKm case final km?) 'radius': km * 1000,
        ..._filterQuery(filters),
        'cursor': ?cursor,
      },
      cancelToken: cancelToken,
    );
    return (
      items: [
        for (final json in response.data!['items'] as List<dynamic>)
          PlaceSummary.fromJson(json as Map<String, dynamic>),
      ],
      nextCursor: response.data!['nextCursor'] as String?,
    );
  });

  static Map<String, Object> _filterQuery(PlaceFilters filters) => {
    if (filters.query.isNotEmpty) 'q': filters.query,
    'categoryId': ?filters.categoryId,
    'minRating': ?filters.minRating,
  };

  Future<Place> fetchPlace(String id) => guardApiCall(() async {
    final response = await _dio.get<Map<String, dynamic>>('places/$id');
    return Place.fromJson(response.data!);
  });

  /// Places that the user added, whatever their status.
  Future<ResultPage<MyPlace>> fetchMine({
    String? cursor,
    CancelToken? cancelToken,
  }) => guardApiCall(() async {
    final response = await _dio.get<Map<String, dynamic>>(
      'users/me/places',
      queryParameters: {'cursor': ?cursor},
      cancelToken: cancelToken,
    );
    return (
      items: [
        for (final json in response.data!['items'] as List<dynamic>)
          (
            place: PlaceSummary.fromJson(json as Map<String, dynamic>),
            status: PlaceStatus.fromJson(json['status']),
          ),
      ],
      nextCursor: response.data!['nextCursor'] as String?,
    );
  });

  Future<void> suggestEdit(
    String placeId,
    PlaceChanges changes, {
    String? note,
  }) => guardApiCall(
    () => _dio.post<void>(
      'places/$placeId/edit-suggestions',
      data: {
        'changes': {
          'name': ?changes.name,
          'address': ?changes.address,
          'latitude': ?changes.position?.latitude,
          'longitude': ?changes.position?.longitude,
        },
        'note': note,
      },
    ),
  );

  Future<SubmitPlaceResult> submit(
    NewPlace place, {
    DuplicateAcknowledgement? acknowledgement,
  }) => guardApiCall(() async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        'places',
        data: {
          ...place.toJson(),
          if (acknowledgement != null)
            'duplicateAcknowledgement': {
              'candidateIds': acknowledgement.candidateIds,
              'reason': acknowledgement.reason,
            },
        },
      );
      final saved = response.data!;
      return PlaceSubmitted(
        saved['id'] as String,
        isAsSent: place.isSavedAs(saved),
      );
    } on DioException catch (error) {
      if (error.response?.data case {
        'code': 'PLACE_POSSIBLE_DUPLICATE',
        'candidates': final List<dynamic> candidates,
      }) {
        return PossibleDuplicates([
          for (final json in candidates)
            DuplicateCandidate.fromJson(json as Map<String, dynamic>),
        ]);
      }
      rethrow;
    }
  });
}

final placesRepositoryProvider = Provider<PlacesRepository>(
  (ref) => PlacesRepository(ref.watch(dioProvider)),
);

final placeProvider = FutureProvider.autoDispose.family<Place, String>(
  (ref, id) => ref.watch(placesRepositoryProvider).fetchPlace(id),
  retry: (_, _) => null,
);

final categoriesProvider = FutureProvider<List<PlaceCategory>>(
  (ref) => ref.watch(placesRepositoryProvider).fetchCategories(),
  // Screens offer a retry button instead.
  retry: (_, _) => null,
);
