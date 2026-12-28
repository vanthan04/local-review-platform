import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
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

final categoriesProvider = FutureProvider<List<PlaceCategory>>(
  (ref) => ref.watch(placesRepositoryProvider).fetchCategories(),
  // Screens offer a retry button instead.
  retry: (_, _) => null,
);
