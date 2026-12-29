import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_review/core/config/app_config.dart';
import 'package:local_review/core/network/api_client.dart';
import 'package:local_review/core/platform/external_apps.dart';
import 'package:local_review/core/storage/token_store.dart';
import 'package:local_review/features/map/data/location_service.dart';
import 'package:local_review/features/map/presentation/app_map.dart';
import 'package:local_review/features/media/data/photo_picker.dart';

import 'fake_map.dart';

class FakeSecureStorage implements SecureStorage {
  final values = <String, String>{};

  /// Seen already, unless a test is about the introduction.
  bool firstStart = false;

  /// Refused already, unless a test is about the question itself.
  bool asksForTelemetry = false;

  @override
  Future<String?> read(String key) async =>
      values[key] ??
      switch (key) {
        'telemetry' when !asksForTelemetry => 'off',
        'onboarding' when !firstStart => 'done',
        _ => null,
      };

  @override
  Future<void> write(String key, String value) async => values[key] = value;

  @override
  Future<void> delete(String key) async => values.remove(key);
}

class FakeExternalApps implements ExternalApps {
  final opened = <Uri>[];
  final shared = <String>[];

  /// Schemes that no app on the device handles.
  Set<String> unsupported = {};

  @override
  Future<bool> open(Uri uri) async {
    opened.add(uri);
    return !unsupported.contains(uri.scheme);
  }

  @override
  Future<void> share(String text, {required Rect origin}) async {
    if (origin.isEmpty) throw ArgumentError.value(origin, 'origin');
    shared.add(text);
  }
}

/// A valid PNG with a single pixel.
final Uint8List pngBytes = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA'
  '60e6kgAAAABJRU5ErkJggg==',
);

class FakePhotoPicker implements PhotoPicker {
  List<Uint8List> photos = [];

  @override
  Future<List<Uint8List>> pick({required int limit}) async =>
      photos.take(limit).toList();
}

/// Behaves like the API and its photo storage, for a single account.
class FakeApi implements HttpClientAdapter {
  static const email = 'lan@example.com';

  String password = 'password-1';
  String resetCode = 'code-1';
  bool offline = false;
  int refreshCount = 0;
  bool storageFails = false;
  bool categoriesFail = false;

  /// Existing places that the next submission has to acknowledge.
  List<Map<String, dynamic>> duplicates = [];
  List<Map<String, dynamic>> mapPlaces = [];
  bool mapTruncated = false;
  final mapQueries = <Map<String, String>>[];

  /// The list, one page after another.
  List<List<Map<String, dynamic>>> listPages = [[]];
  final listQueries = <Map<String, String>>[];

  /// Of place `a`, one page after another.
  List<List<Map<String, dynamic>>> reviewPages = [[]];
  final reviewQueries = <Map<String, String>>[];
  Map<String, dynamic>? myReview;
  String? reviewBlockedBy;

  /// Saves the next place but loses the answer.
  bool losePlaceAnswer = false;

  /// The answer to a profile change waits for this.
  Future<void>? profileDelay;

  /// The answer to a decision waits for this.
  Future<void>? decisionDelay;

  /// Saves the next review but loses the answer.
  bool loseReviewAnswer = false;
  final sentReviews = <(String method, Map<String, dynamic> data)>[];

  final sentEvents = <Map<String, dynamic>>[];
  final sentErrors = <Map<String, dynamic>>[];
  bool telemetryFails = false;
  final telemetryHeaders = <Map<String, dynamic>>[];

  bool accountDeleted = false;
  List<Map<String, dynamic>> activity = [];

  /// The queues of a moderator, by the name in the path.
  final queues = <String, List<Map<String, dynamic>>>{};

  /// The path and data of every decision.
  final decisions = <(String path, Map<String, dynamic> data)>[];

  /// Of place `a`.
  bool saved = false;
  String placeStatus = 'PUBLISHED';

  /// Added by the user, one page after another.
  List<List<Map<String, dynamic>>> myPlacePages = [[]];
  List<Map<String, dynamic>> myReviews = [];

  /// The code that refuses the next report or suggestion.
  String? refusal;
  final sentReports = <(String path, Map<String, dynamic> data)>[];
  final sentSuggestions = <Map<String, dynamic>>[];
  final submittedPlaces = <Map<String, dynamic>>[];
  final uploadHeaders = <Map<String, dynamic>>[];
  int _media = 0;
  final requests = <String>[];
  Map<String, dynamic> user = {
    'id': 'user-1',
    'email': email,
    'username': 'lan',
    'displayName': 'Lan',
    'bio': null,
  };

  int _issued = 0;
  String? _access;
  String? _refresh;

  Map<String, dynamic> issueTokens() {
    _issued++;
    return {
      'accessToken': _access = 'access-$_issued',
      'refreshToken': _refresh = 'refresh-$_issued',
    };
  }

  void expireAccessToken() => _access = null;

  void endSession() => _access = _refresh = null;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final route = '${options.method} ${options.uri.path}';
    requests.add(route);
    if (offline) {
      throw DioException.connectionError(
        requestOptions: options,
        reason: 'offline',
      );
    }
    final (status, body) = options.uri.host == 'storage.test'
        ? _store(options)
        : _answer(route, options);
    if (loseReviewAnswer && route == 'POST /api/v1/places/a/reviews') {
      loseReviewAnswer = false;
      throw DioException.connectionError(
        requestOptions: options,
        reason: 'lost',
      );
    }
    if (losePlaceAnswer && route == 'POST /api/v1/places') {
      losePlaceAnswer = false;
      throw DioException.connectionError(
        requestOptions: options,
        reason: 'lost',
      );
    }
    if (route == 'PATCH /api/v1/users/me') await profileDelay;
    if (route.startsWith('PATCH /api/v1/moderation/')) await decisionDelay;
    return ResponseBody.fromString(
      body == null ? '' : jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  (int, Object?) _store(RequestOptions options) {
    uploadHeaders.add(options.headers);
    return storageFails ? (503, null) : (200, null);
  }

  (int, Object?) _answer(String route, RequestOptions options) {
    final data = options.data as Map<String, dynamic>? ?? const {};
    switch (route) {
      case 'POST /api/v1/telemetry/events' || 'POST /api/v1/telemetry/errors':
        telemetryHeaders.add(options.headers);
        if (telemetryFails) return _error(503, 'SERVICE_UNAVAILABLE');
        (route.endsWith('events') ? sentEvents : sentErrors).add(data);
        return (204, null);
      case 'POST /api/v1/auth/login':
        return data['email'] == email && data['password'] == password
            ? (200, {...issueTokens(), 'user': user})
            : _error(401, 'INVALID_CREDENTIALS');
      case 'POST /api/v1/auth/register':
        if (data['email'] == email) return _error(409, 'EMAIL_ALREADY_USED');
        user = {...user, ...data}..remove('password');
        return (201, {...issueTokens(), 'user': user});
      case 'POST /api/v1/auth/refresh':
        refreshCount++;
        return data['refreshToken'] == _refresh
            ? (200, issueTokens())
            : _error(401, 'REFRESH_TOKEN_INVALID');
      case 'POST /api/v1/auth/logout':
        endSession();
        return (204, null);
      case 'POST /api/v1/auth/forgot-password':
        return (202, {'status': 'accepted'});
      case 'POST /api/v1/auth/reset-password':
        if (data['token'] != resetCode) {
          return _error(422, 'RESET_TOKEN_INVALID');
        }
        password = data['newPassword'] as String;
        return (204, null);
      case 'GET /api/v1/places/map':
        mapQueries.add(options.uri.queryParameters);
        return (200, {'items': mapPlaces, 'truncated': mapTruncated});
      case 'GET /api/v1/places':
        final query = options.uri.queryParameters;
        listQueries.add(query);
        final page = int.parse(query['cursor'] ?? '0');
        return (
          200,
          {
            'items': listPages[page],
            'nextCursor': page + 1 < listPages.length ? '${page + 1}' : null,
          },
        );
      case 'GET /api/v1/places/a/reviews':
        final query = options.uri.queryParameters;
        reviewQueries.add(query);
        final page = int.parse(query['cursor'] ?? '0');
        return (
          200,
          {
            'items': [
              if (page == 0 && myReview?['status'] == 'PUBLISHED') myReview,
              ...reviewPages[page],
            ],
            'nextCursor': page + 1 < reviewPages.length ? '${page + 1}' : null,
          },
        );
      case 'GET /api/v1/places/gone':
        return _error(404, 'RESOURCE_NOT_FOUND');
      case 'GET /api/v1/places/a':
        return (
          200,
          {
            'id': 'a',
            'name': 'Quán A',
            'address': '1 Đường Ví Dụ',
            'category': {'name': 'Quán cà phê'},
            'averageRating': myReview == null ? 4.5 : 4.6,
            'reviewCount': myReview == null ? 12 : 13,
            'images': <Object>[],
            'status': placeStatus,
            'latitude': 10.77,
            'longitude': 106.7,
            'description': 'Yên tĩnh, có chỗ để xe.',
          },
        );
      case 'GET /api/v1/categories':
        if (categoriesFail) return _error(503, 'SERVICE_UNAVAILABLE');
        return (
          200,
          [
            {'id': 'cafe', 'name': 'Quán cà phê'},
            {'id': 'park', 'name': 'Địa điểm công cộng'},
          ],
        );
    }
    if (_access == null ||
        options.headers['Authorization'] != 'Bearer $_access') {
      return _error(401, 'TOKEN_EXPIRED');
    }
    if (options.uri.path.startsWith('/api/v1/moderation/')) {
      if (user['role'] != 'MODERATOR') return _error(403, 'FORBIDDEN');
      final path = options.uri.path.substring('/api/v1/moderation/'.length);
      if (options.method == 'GET') {
        return (200, {'items': queues[path] ?? [], 'nextCursor': null});
      }
      if (refusal case final code?) return _error(409, code);
      decisions.add((path, data));
      // What has been decided leaves its queue.
      final [queue, id, ...] = path.split('/');
      queues[queue]?.removeWhere((item) => item['id'] == id);
      return (200, {});
    }
    switch (route) {
      case 'DELETE /api/v1/users/me':
        if (data['password'] != password) {
          return _error(422, 'PASSWORD_INCORRECT');
        }
        accountDeleted = true;
        endSession();
        return (204, null);
      case 'GET /api/v1/users/me/stats':
        return (
          200,
          {
            'submittedPlaces': 7,
            'publishedPlaces': 4,
            'rejectedPlaces': 2,
            'reviews': 12,
          },
        );
      case 'GET /api/v1/users/me/activity':
        return (200, {'items': activity, 'nextCursor': null});
      case 'GET /api/v1/places/a/favorite':
        return (200, {'saved': saved});
      case 'POST /api/v1/places/a/favorite':
        saved = true;
        return (204, null);
      case 'DELETE /api/v1/places/a/favorite':
        saved = false;
        return (204, null);
      case 'GET /api/v1/users/me/favorites':
        return (
          200,
          {
            'items': [if (saved) placeCard('a')],
            'nextCursor': null,
          },
        );
      case 'GET /api/v1/users/me/places':
        final page = int.parse(options.uri.queryParameters['cursor'] ?? '0');
        return (
          200,
          {
            'items': myPlacePages[page],
            'nextCursor': page + 1 < myPlacePages.length ? '${page + 1}' : null,
          },
        );
      case 'GET /api/v1/users/me/reviews':
        return (200, {'items': myReviews, 'nextCursor': null});
      case 'POST /api/v1/places/a/report' || 'POST /api/v1/reviews/1/report':
        if (refusal case final code?) return _error(409, code);
        sentReports.add((options.uri.path.substring(8), data));
        return (201, {'id': 'report-1', 'status': 'OPEN'});
      case 'POST /api/v1/places/a/edit-suggestions':
        if (refusal case final code?) return _error(409, code);
        sentSuggestions.add(data);
        return (201, {'id': 'suggestion-1', 'status': 'PENDING'});
      case 'GET /api/v1/places/a/reviews/mine':
        return (
          200,
          {
            'review': myReview,
            'blockedBy': myReview == null
                ? reviewBlockedBy
                : 'REVIEW_ALREADY_EXISTS',
          },
        );
      case 'POST /api/v1/places/a/reviews':
        if (myReview != null) return _error(409, 'REVIEW_ALREADY_EXISTS');
        sentReviews.add(('POST', data));
        return (201, myReview = review('mine', author: user, data: data));
      case 'PATCH /api/v1/reviews/mine':
        sentReviews.add(('PATCH', data));
        return (200, myReview = review('mine', author: user, data: data));
      case 'DELETE /api/v1/reviews/mine':
        myReview = null;
        return (204, null);
      case 'POST /api/v1/media/presigned-url':
        final id = 'media-${++_media}';
        return (201, {'mediaId': id, 'uploadUrl': 'http://storage.test/$id'});
      case 'POST /api/v1/media/confirm':
        return (200, {'mediaId': data['mediaId'], 'status': 'CONFIRMED'});
      case 'POST /api/v1/places':
        final acknowledged =
            (data['duplicateAcknowledgement'] as Map?)?['candidateIds']
                as List? ??
            const [];
        if (duplicates.any((place) => !acknowledged.contains(place['id']))) {
          return (
            409,
            {
              ..._error(409, 'PLACE_POSSIBLE_DUPLICATE').$2!
                  as Map<String, dynamic>,
              'candidates': duplicates,
            },
          );
        }
        final saved = submittedPlaces.firstWhere(
          (place) => place['clientRequestId'] == data['clientRequestId'],
          orElse: () {
            submittedPlaces.add(data);
            return data;
          },
        );
        return (
          201,
          {
            ...saved,
            'id': 'place-1',
            'category': {'id': saved['categoryId']},
            'images': saved['mediaIds'],
          },
        );
      case 'PATCH /api/v1/users/me':
        user = {...user, ...data};
        if (data.containsKey('avatarMediaId')) {
          final id = data['avatarMediaId'];
          user['avatarUrl'] = id == null ? null : 'http://storage.test/$id';
        }
    }
    return (200, user);
  }

  static Map<String, dynamic> placeCard(String id, {String? status}) => {
    'id': id,
    'name': 'Quán ${id.toUpperCase()}',
    'address': '1 Đường Ví Dụ',
    'category': {'id': 'cafe', 'name': 'Quán cà phê'},
    'averageRating': 0,
    'reviewCount': 0,
    'latitude': 10.77,
    'longitude': 106.7,
    'thumbnailUrl': null,
    'status': ?status,
  };

  static Map<String, dynamic> moderatedPlace(
    String id, {
    String status = 'PENDING',
    List<Map<String, dynamic>> similar = const [],
  }) => {
    ...placeCard(id, status: status),
    'images': <Object>[],
    'description': null,
    'updatedAt': '2026-12-28T05:00:00.000Z',
    'createdBy': {'id': 'u', 'username': 'minh', 'displayName': 'Minh'},
    'duplicateJustification': similar.isEmpty ? null : 'Khác tầng',
    'similarPlaces': similar,
  };

  static Map<String, dynamic> review(
    String id, {
    Map<String, dynamic>? author,
    Map<String, dynamic> data = const {'rating': 4},
    String status = 'PUBLISHED',
  }) => {
    'id': id,
    'rating': data['rating'],
    'content': data['content'],
    'status': status,
    'createdAt': '2026-12-28T05:00:00.000Z',
    'author': author ?? {'id': 'guest-$id', 'displayName': 'Khách $id'},
    'images': [
      for (final mediaId in data['mediaIds'] as List? ?? const <Object>[])
        {'mediaId': mediaId, 'url': 'http://storage.test/$mediaId'},
    ],
  };

  (int, Object?) _error(int status, String code) => (
    status,
    {'statusCode': status, 'code': code, 'message': code, 'requestId': 'r'},
  );

  @override
  void close({bool force = false}) {}
}

ProviderContainer createContainer(
  FakeApi api,
  FakeSecureStorage storage, {
  PhotoPicker? photoPicker,
  FakeMap? map,
  LocationService? location,
  ExternalApps? apps,
  String supportEmail = '',
}) {
  final container = ProviderContainer(
    overrides: [
      appConfigProvider.overrideWithValue(
        AppConfig(
          apiBaseUrl: 'http://api.test/api/v1',
          supportEmail: supportEmail,
        ),
      ),
      secureStorageProvider.overrideWithValue(storage),
      mapViewBuilderProvider.overrideWithValue((map ?? FakeMap()).build),
      locationServiceProvider.overrideWithValue(
        location ?? FakeLocationService(),
      ),
      externalAppsProvider.overrideWithValue(apps ?? FakeExternalApps()),
      photoPickerProvider.overrideWithValue(photoPicker ?? FakePhotoPicker()),
    ],
  );
  container.read(authDioProvider).httpClientAdapter = api;
  container.read(dioProvider).httpClientAdapter = api;
  container.read(uploadDioProvider).httpClientAdapter = api;
  return container;
}

/// Saves tokens as an earlier run of the app would have.
void saveSession(FakeApi api, FakeSecureStorage storage) =>
    storage.values['auth_tokens'] = jsonEncode(api.issueTokens());
