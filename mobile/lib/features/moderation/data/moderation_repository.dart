import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_review/core/network/api_client.dart';
import 'package:local_review/features/moderation/domain/moderation.dart';
import 'package:local_review/shared/paging/paged_notifier.dart';

class ModerationRepository {
  const ModerationRepository(this._dio);

  final Dio _dio;

  Future<ResultPage<ModeratedPlace>> fetchPlaces({
    String? cursor,
    CancelToken? cancelToken,
  }) => _fetch('places', ModeratedPlace.fromJson, cursor, cancelToken);

  Future<ResultPage<ContentReport>> fetchReports({
    String? cursor,
    CancelToken? cancelToken,
  }) => _fetch('reports', ContentReport.fromJson, cursor, cancelToken);

  Future<ResultPage<EditSuggestion>> fetchSuggestions({
    String? cursor,
    CancelToken? cancelToken,
  }) =>
      _fetch('edit-suggestions', EditSuggestion.fromJson, cursor, cancelToken);

  /// [status] is `PUBLISHED`, `REJECTED` or `ARCHIVED`.
  Future<void> decidePlace(
    ModeratedPlace place,
    String status, {
    String? reason,
  }) => _decide('places/${place.place.id}/status', {
    'status': status,
    'reason': ?reason,
    'updatedAt': place.updatedAt,
  });

  Future<void> hideReview(String id, String reason) =>
      _decide('reviews/$id/status', {'status': 'HIDDEN', 'reason': reason});

  /// [status] is `RESOLVED` or `DISMISSED`.
  Future<void> closeReport(String id, String status, String reason) =>
      _decide('reports/$id', {'status': status, 'reason': reason});

  Future<void> approveSuggestion(String id) =>
      _decide('edit-suggestions/$id', {'status': 'APPROVED'});

  Future<void> rejectSuggestion(String id, String reason) =>
      _decide('edit-suggestions/$id', {'status': 'REJECTED', 'reason': reason});

  /// The API returns what is waiting, oldest first.
  Future<ResultPage<T>> _fetch<T>(
    String queue,
    T Function(Map<String, dynamic>) fromJson,
    String? cursor,
    CancelToken? cancelToken,
  ) => guardApiCall(() async {
    final response = await _dio.get<Map<String, dynamic>>(
      'moderation/$queue',
      queryParameters: {'cursor': ?cursor},
      cancelToken: cancelToken,
    );
    return (
      items: [
        for (final json in response.data!['items'] as List<dynamic>)
          fromJson(json as Map<String, dynamic>),
      ],
      nextCursor: response.data!['nextCursor'] as String?,
    );
  });

  Future<void> _decide(String path, Map<String, Object?> data) =>
      guardApiCall(() => _dio.patch<void>('moderation/$path', data: data));
}

final moderationRepositoryProvider = Provider<ModerationRepository>(
  (ref) => ModerationRepository(ref.watch(dioProvider)),
);
