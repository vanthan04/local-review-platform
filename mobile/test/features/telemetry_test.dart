import 'dart:io';

import 'package:fake_async/fake_async.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_review_map/core/config/app_config.dart';
import 'package:local_review_map/features/telemetry/data/telemetry_repository.dart';
import 'package:local_review_map/features/telemetry/presentation/telemetry_controller.dart';
import 'package:local_review_map/main.dart';

import '../support/fakes.dart';

void main() {
  late FakeApi api;
  late FakeSecureStorage storage;
  late ProviderContainer container;
  late TelemetryController telemetry;

  void start() {
    container = createContainer(api, storage);
    addTearDown(container.dispose);
    telemetry = container.read(telemetryProvider.notifier);
  }

  setUp(() {
    api = FakeApi();
    storage = FakeSecureStorage()..asksForTelemetry = true;
    start();
  });

  List<Object?> names() => [
    for (final batch in api.sentEvents)
      for (final event in batch['events'] as List)
        (event as Map<String, dynamic>)['name'],
  ];

  test('sends nothing before the user agrees, or after they refuse', () async {
    await telemetry.appResumed();
    telemetry.track(AppEvent.mapOpened);
    await telemetry.reportError(StateError('x'), StackTrace.current);
    await telemetry.setAllowed(false);
    telemetry.track(AppEvent.mapOpened);
    await telemetry.reportError(StateError('x'), StackTrace.current);
    await telemetry.flush();
    expect(api.requests, isEmpty);
    expect(storage.values['telemetry'], 'off');
  });

  test('sends events in one request without an account', () async {
    saveSession(api, storage);
    await telemetry.setAllowed(true);
    telemetry
      ..track(AppEvent.placeDetailViewed, placeId: 'a')
      ..track(AppEvent.placeSearchSubmitted, resultCount: 3);
    await telemetry.flush();
    final batch = api.sentEvents.single;
    expect(batch['installId'], storage.values['telemetry']);
    expect(batch['appVersion'], AppConfig.version);
    expect(names(), [
      'app_opened',
      'place_detail_viewed',
      'place_search_submitted',
    ]);
    expect((batch['events'] as List)[1]['properties'], {'placeId': 'a'});
    expect(api.telemetryHeaders.single, isNot(contains('Authorization')));
  });

  test('drops waiting events and the ID when the user says no', () async {
    await telemetry.setAllowed(true);
    final first = storage.values['telemetry'];
    await telemetry.setAllowed(false);
    await telemetry.flush();
    expect(api.sentEvents, isEmpty);
    await telemetry.setAllowed(true);
    expect(storage.values['telemetry'], isNot(first));
  });

  test('keeps events for later when sending fails', () async {
    await telemetry.setAllowed(true);
    api.telemetryFails = true;
    await telemetry.flush();
    api.telemetryFails = false;
    telemetry.track(AppEvent.mapOpened);
    await telemetry.flush();
    expect(names(), ['app_opened', 'map_opened']);
  });

  test('sends by itself after a short time', () {
    fakeAsync((async) {
      start();
      telemetry.setAllowed(true);
      async.elapse(const Duration(seconds: 9));
      expect(api.sentEvents, isEmpty);
      async.elapse(const Duration(seconds: 2));
      expect(names(), ['app_opened']);
    });
  });

  test('still sends by itself after a refusal was taken back', () {
    fakeAsync((time) {
      start();
      telemetry.setAllowed(true);
      time.flushMicrotasks();
      telemetry.setAllowed(false);
      time.flushMicrotasks();
      telemetry.setAllowed(true);
      time.elapse(const Duration(seconds: 11));
      expect(names(), ['app_opened']);
    });
  });

  test('counts one visit for a short break', () async {
    storage.values['telemetry'] = 'saved-id';
    start();
    await telemetry.appResumed();
    await telemetry.appPaused();
    await telemetry.appResumed();
    await telemetry.flush();
    expect(names(), ['app_opened']);
  });

  test('reports an error once, without its message', () async {
    await telemetry.setAllowed(true);
    final stack = StackTrace.current;
    for (var i = 0; i < 3; i++) {
      await telemetry.reportError(StateError('lan@example.com'), stack);
    }
    final error = api.sentErrors.single;
    expect(error['type'], 'StateError');
    expect(error['stack'], contains('telemetry_test.dart'));
    expect(error.toString(), isNot(contains('lan@example.com')));
  });

  test('reports errors that nothing else handles', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final flutterHandler = FlutterError.onError;
    final platformHandler = PlatformDispatcher.instance.onError;
    addTearDown(() {
      FlutterError.onError = flutterHandler;
      PlatformDispatcher.instance.onError = platformHandler;
    });
    FlutterError.onError = (_) {};
    await telemetry.setAllowed(true);
    reportErrors(container);

    final stack = StackTrace.current;
    FlutterError.reportError(
      FlutterErrorDetails(exception: StateError('x'), stack: stack),
    );
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: UnsupportedError('x'),
        stack: stack,
        silent: true,
      ),
    );
    PlatformDispatcher.instance.onError!(ArgumentError('x'), stack);
    await pumpEventQueue();
    expect(api.sentErrors.map((error) => error['type']), [
      'StateError',
      'ArgumentError',
    ]);
  });

  test('the reported version is the one in pubspec.yaml', () {
    expect(
      File('pubspec.yaml').readAsStringSync(),
      contains('version: ${AppConfig.version}+'),
    );
  });
}
