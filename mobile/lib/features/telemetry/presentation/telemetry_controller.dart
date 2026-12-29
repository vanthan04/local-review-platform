import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_review/core/errors/app_exception.dart';
import 'package:local_review/core/storage/token_store.dart';
import 'package:local_review/core/uuid.dart';
import 'package:local_review/features/telemetry/data/telemetry_repository.dart';

enum TelemetryConsent { undecided, allowed, refused }

/// Sends usage events and errors, only while the user allows it.
class TelemetryController extends AsyncNotifier<TelemetryConsent> {
  static const _key = 'telemetry';
  static const _refused = 'off';
  static const _batchSize = 50;
  static const _maxQueued = 200;
  static const _maxErrors = 20;
  static const _delay = Duration(seconds: 10);
  static const _newVisitAfter = Duration(minutes: 30);

  String? _installId;
  final _queue = <Map<String, Object>>[];
  final _reported = <String>{};
  Timer? _timer;
  DateTime? _lastActive;

  SecureStorage get _storage => ref.read(secureStorageProvider);

  @override
  Future<TelemetryConsent> build() async {
    ref.onDispose(() => _timer?.cancel());
    String? saved;
    try {
      saved = await _storage.read(_key);
    } on Object {
      // Unreadable: do not send anything, and do not ask on every start.
      saved = _refused;
    }
    if (saved == null) return TelemetryConsent.undecided;
    if (saved == _refused) return TelemetryConsent.refused;
    _installId = saved;
    return TelemetryConsent.allowed;
  }

  /// Agreeing again makes a new ID, so earlier data stays separate.
  Future<void> setAllowed(bool allowed) async {
    await future;
    if (allowed && _installId != null) return;
    _timer?.cancel();
    _timer = null;
    _queue.clear();
    _installId = allowed ? randomUuid() : null;
    state = AsyncData(
      allowed ? TelemetryConsent.allowed : TelemetryConsent.refused,
    );
    await _storage.write(_key, _installId ?? _refused);
    if (allowed) track(AppEvent.appOpened);
  }

  /// Counts one visit when the app starts, or returns after a longer break.
  Future<void> appResumed() async {
    await future;
    final last = _lastActive;
    if (last == null || DateTime.now().difference(last) > _newVisitAfter) {
      track(AppEvent.appOpened);
    }
    _lastActive = DateTime.now();
  }

  /// The system may stop the app at any time after this.
  Future<void> appPaused() async {
    _lastActive = DateTime.now();
    await flush();
  }

  void track(
    AppEvent event, {
    String? placeId,
    String? categoryId,
    int? resultCount,
  }) {
    if (_installId == null) return;
    if (_queue.length >= _maxQueued) _queue.removeAt(0);
    _queue.add({
      'id': randomUuid(),
      'name': event.apiName,
      'properties': {
        'placeId': ?placeId,
        'categoryId': ?categoryId,
        'resultCount': ?resultCount,
      },
    });
    _timer ??= Timer(_delay, flush);
  }

  /// Events that could not be sent wait for the next event.
  Future<void> flush() async {
    _timer?.cancel();
    _timer = null;
    final installId = _installId;
    if (installId == null || _queue.isEmpty) return;
    final batch = _queue.sublist(0, min(_queue.length, _batchSize));
    _queue.removeRange(0, batch.length);
    try {
      await ref.read(telemetryRepositoryProvider).sendEvents(installId, batch);
    } on AppException catch (error) {
      // Not when the API refused them, or when the user has said no since.
      final retry = error is! ApiException || error.statusCode >= 500;
      if (retry && ref.mounted && _installId == installId) {
        _queue.insertAll(0, batch);
      }
    }
  }

  /// Sends the class of the error and where it happened. Its message may
  /// contain personal data, so it stays on the device.
  Future<void> reportError(Object error, StackTrace? stackTrace) async {
    final installId = _installId;
    if (installId == null) return;
    final stack = stackTrace.toString();
    final type = error.runtimeType.toString().replaceAll(
      RegExp(r'[^\w$<>?, .]'),
      '_',
    );
    final where = stack.split('\n').first;
    // An error in a build method can repeat many times a second.
    if (_reported.length >= _maxErrors || !_reported.add('$type $where')) {
      return;
    }
    try {
      await ref
          .read(telemetryRepositoryProvider)
          .sendError(
            installId,
            id: randomUuid(),
            type: type.substring(0, min(type.length, 100)),
            stack: stack.substring(0, min(stack.length, 8000)),
          );
    } on AppException {
      // Reporting a failed report would never end.
    }
  }
}

final telemetryProvider =
    AsyncNotifierProvider<TelemetryController, TelemetryConsent>(
      TelemetryController.new,
      retry: (_, _) => null,
    );
