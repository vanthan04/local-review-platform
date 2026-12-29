import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_review/core/config/app_config.dart';
import 'package:local_review/core/network/api_client.dart';

/// Every event the app may send, as documented in
/// docs/17-analytics-and-product-metrics.md.
enum AppEvent {
  appOpened('app_opened'),
  signUpCompleted('sign_up_completed'),
  loginCompleted('login_completed'),
  mapOpened('map_opened'),
  categoryFilterSelected('category_filter_selected'),
  placeSearchSubmitted('place_search_submitted'),
  placeDetailViewed('place_detail_viewed'),
  placeSubmissionStarted('place_submission_started'),
  placeSubmissionCompleted('place_submission_completed'),
  reviewSubmissionStarted('review_submission_started'),
  reviewSubmissionCompleted('review_submission_completed'),
  placeFavorited('place_favorited'),
  placeReportSubmitted('place_report_submitted');

  const AppEvent(this.apiName);

  final String apiName;
}

class TelemetryRepository {
  const TelemetryRepository(this._dio);

  final Dio _dio;

  Map<String, String> _source(String installId) => {
    'installId': installId,
    'platform': switch (defaultTargetPlatform) {
      TargetPlatform.android => 'android',
      TargetPlatform.iOS => 'ios',
      _ => 'other',
    },
    'appVersion': AppConfig.version,
  };

  Future<void> sendEvents(String installId, List<Map<String, Object>> events) =>
      guardApiCall(
        () => _dio.post<void>(
          'telemetry/events',
          data: {..._source(installId), 'events': events},
        ),
      );

  Future<void> sendError(
    String installId, {
    required String id,
    required String type,
    required String stack,
  }) => guardApiCall(
    () => _dio.post<void>(
      'telemetry/errors',
      data: {..._source(installId), 'id': id, 'type': type, 'stack': stack},
    ),
  );
}

final telemetryRepositoryProvider = Provider<TelemetryRepository>(
  // This client never sends an access token, so nothing links to an account.
  (ref) => TelemetryRepository(ref.watch(authDioProvider)),
);
