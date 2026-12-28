import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../map/domain/geo.dart';
import '../../map/domain/map_marker.dart';
import '../domain/place.dart';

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
    CancelToken? cancelToken,
  }) => guardApiCall(() async {
    final response = await _dio.get<Map<String, dynamic>>(
      'places/map',
      queryParameters: {
        'north': area.north,
        'south': area.south,
        'east': area.east,
        'west': area.west,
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

  Future<Place> fetchPlace(String id) => guardApiCall(() async {
    final response = await _dio.get<Map<String, dynamic>>('places/$id');
    return Place.fromJson(response.data!);
  });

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
      return PlaceSubmitted(response.data!['id'] as String);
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
