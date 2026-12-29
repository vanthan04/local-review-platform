import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_review/core/network/api_client.dart';
import 'package:local_review/features/places/domain/place.dart';
import 'package:local_review/shared/paging/paged_notifier.dart';

class FavoritesRepository {
  const FavoritesRepository(this._dio);

  final Dio _dio;

  /// The place saved last comes first.
  Future<ResultPage<PlaceSummary>> fetchList({
    String? cursor,
    CancelToken? cancelToken,
  }) => guardApiCall(() async {
    final response = await _dio.get<Map<String, dynamic>>(
      'users/me/favorites',
      queryParameters: {'cursor': ?cursor},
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

  Future<bool> isSaved(String placeId) => guardApiCall(() async {
    final response = await _dio.get<Map<String, dynamic>>(
      'places/$placeId/favorite',
    );
    return response.data!['saved'] as bool;
  });

  Future<void> setSaved(String placeId, {required bool saved}) =>
      guardApiCall(() async {
        final path = 'places/$placeId/favorite';
        await (saved ? _dio.post<void>(path) : _dio.delete<void>(path));
      });
}

final favoritesRepositoryProvider = Provider<FavoritesRepository>(
  (ref) => FavoritesRepository(ref.watch(dioProvider)),
);
