import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_review_map/core/config/app_config.dart';
import 'package:local_review_map/core/errors/app_exception.dart';
import 'package:local_review_map/core/network/api_client.dart';

void main() {
  late HttpServer server;
  late Dio dio;
  late int status;
  late Object body;
  late Uri requested;

  setUp(() async {
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) async {
      requested = request.uri;
      request.response
        ..statusCode = status
        ..headers.contentType = ContentType.json
        ..write(jsonEncode(body));
      await request.response.close();
    });
    final container = ProviderContainer(
      overrides: [
        appConfigProvider.overrideWithValue(
          AppConfig(apiBaseUrl: 'http://127.0.0.1:${server.port}/api/v1'),
        ),
      ],
    );
    addTearDown(container.dispose);
    dio = container.read(dioProvider);
  });

  tearDown(() => server.close(force: true));

  Future<Object?> request() =>
      guardApiCall(() async => (await dio.get<Object?>('health')).data);

  test('resolves paths against the configured base URL', () async {
    status = 200;
    body = {'status': 'ok'};
    expect(await request(), {'status': 'ok'});
    expect(requested.path, '/api/v1/health');
  });

  test('maps the documented error format', () async {
    status = 400;
    body = {
      'statusCode': 400,
      'code': 'VALIDATION_ERROR',
      'message': 'The submitted data is invalid.',
      'details': [
        {'field': 'rating', 'reason': 'Must be between 1 and 5.'},
      ],
      'requestId': 'request-1',
    };
    await expectLater(
      request(),
      throwsA(
        isA<ApiException>()
            .having((e) => e.code, 'code', 'VALIDATION_ERROR')
            .having((e) => e.requestId, 'requestId', 'request-1')
            .having((e) => e.fieldErrors, 'fieldErrors', {
              'rating': 'Must be between 1 and 5.',
            }),
      ),
    );
  });

  test('maps an unknown error body', () async {
    status = 502;
    body = 'Bad gateway';
    await expectLater(request(), throwsA(isA<UnexpectedException>()));
  });

  test('maps an unreachable server', () async {
    await server.close(force: true);
    await expectLater(request(), throwsA(isA<NetworkException>()));
  });
}
