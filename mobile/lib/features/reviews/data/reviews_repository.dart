import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_review/core/network/api_client.dart';
import 'package:local_review/features/reviews/domain/review.dart';
import 'package:local_review/shared/paging/paged_notifier.dart';

class ReviewsRepository {
  const ReviewsRepository(this._dio);

  final Dio _dio;

  /// Published reviews. Pass the last [cursor] for the next page.
  Future<ResultPage<Review>> fetchList(
    String placeId, {
    ReviewSort sort = ReviewSort.newest,
    String? cursor,
    CancelToken? cancelToken,
  }) => guardApiCall(() async {
    final response = await _dio.get<Map<String, dynamic>>(
      'places/$placeId/reviews',
      queryParameters: {'sort': sort.name, 'cursor': ?cursor},
      cancelToken: cancelToken,
    );
    return (
      items: [
        for (final json in response.data!['items'] as List<dynamic>)
          Review.fromJson(json as Map<String, dynamic>),
      ],
      nextCursor: response.data!['nextCursor'] as String?,
    );
  });

  Future<MyReview> fetchMine(String placeId) => guardApiCall(() async {
    final response = await _dio.get<Map<String, dynamic>>(
      'places/$placeId/reviews/mine',
    );
    return MyReview.fromJson(response.data!);
  });

  /// Everything the user wrote, including hidden reviews.
  Future<ResultPage<ReviewOfPlace>> fetchAllMine({
    String? cursor,
    CancelToken? cancelToken,
  }) => guardApiCall(() async {
    final response = await _dio.get<Map<String, dynamic>>(
      'users/me/reviews',
      queryParameters: {'cursor': ?cursor},
      cancelToken: cancelToken,
    );
    return (
      items: [
        for (final json in response.data!['items'] as List<dynamic>)
          if (json case {
            'place': {'id': final String placeId, 'name': final String name},
          })
            (
              review: Review.fromJson(json as Map<String, dynamic>),
              placeId: placeId,
              placeName: name,
            ),
      ],
      nextCursor: response.data!['nextCursor'] as String?,
    );
  });

  Future<void> create(String placeId, ReviewDraft draft) => guardApiCall(
    () => _dio.post<void>('places/$placeId/reviews', data: _toJson(draft)),
  );

  Future<void> update(String id, ReviewDraft draft) =>
      guardApiCall(() => _dio.patch<void>('reviews/$id', data: _toJson(draft)));

  Future<void> delete(String id) =>
      guardApiCall(() => _dio.delete<void>('reviews/$id'));

  static Map<String, dynamic> _toJson(ReviewDraft draft) => {
    'rating': draft.rating,
    'content': draft.content,
    'mediaIds': draft.mediaIds,
  };
}

final reviewsRepositoryProvider = Provider<ReviewsRepository>(
  (ref) => ReviewsRepository(ref.watch(dioProvider)),
);
