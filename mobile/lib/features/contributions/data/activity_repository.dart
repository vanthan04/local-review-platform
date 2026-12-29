import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_review/core/network/api_client.dart';
import 'package:local_review/shared/paging/paged_notifier.dart';

typedef ContributionStats = ({
  int submittedPlaces,
  int publishedPlaces,
  int rejectedPlaces,
  int reviews,
});

/// Something that happened to the user's contributions.
@immutable
class Activity {
  const Activity({
    required this.id,
    required this.type,
    required this.createdAt,
    required this.placeId,
    required this.placeName,
    this.rating,
  });

  factory Activity.fromJson(Map<String, dynamic> json) => Activity(
    id: json['id'] as String,
    type: json['type'] as String,
    createdAt: DateTime.parse(json['createdAt'] as String),
    placeId: json['placeId'] as String,
    placeName: json['placeName'] as String,
    rating: json['rating'] as int?,
  );

  final String id;

  /// As the API names it. A newer API may send types this app does not know.
  final String type;
  final DateTime createdAt;
  final String placeId;
  final String placeName;
  final int? rating;
}

class ActivityRepository {
  const ActivityRepository(this._dio);

  final Dio _dio;

  Future<ContributionStats> fetchStats() => guardApiCall(() async {
    final response = await _dio.get<Map<String, dynamic>>('users/me/stats');
    final json = response.data!;
    return (
      submittedPlaces: json['submittedPlaces'] as int,
      publishedPlaces: json['publishedPlaces'] as int,
      rejectedPlaces: json['rejectedPlaces'] as int,
      reviews: json['reviews'] as int,
    );
  });

  Future<ResultPage<Activity>> fetchList({
    String? cursor,
    CancelToken? cancelToken,
  }) => guardApiCall(() async {
    final response = await _dio.get<Map<String, dynamic>>(
      'users/me/activity',
      queryParameters: {'cursor': ?cursor},
      cancelToken: cancelToken,
    );
    return (
      items: [
        for (final json in response.data!['items'] as List<dynamic>)
          Activity.fromJson(json as Map<String, dynamic>),
      ],
      nextCursor: response.data!['nextCursor'] as String?,
    );
  });
}

final activityRepositoryProvider = Provider<ActivityRepository>(
  (ref) => ActivityRepository(ref.watch(dioProvider)),
);
