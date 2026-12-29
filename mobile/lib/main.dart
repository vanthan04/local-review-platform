import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_review/app/app.dart';
import 'package:local_review/core/config/app_config.dart';
import 'package:local_review/features/telemetry/presentation/telemetry_controller.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final container = ProviderContainer(
    overrides: [
      appConfigProvider.overrideWithValue(AppConfig.fromEnvironment()),
    ],
  );
  reportErrors(container);
  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const LocalReviewApp(),
    ),
  );
}

/// Reports errors that nothing else handles, if the user allows it.
void reportErrors(ProviderContainer container) {
  void report(Object error, StackTrace? stack) => unawaited(
    container.read(telemetryProvider.notifier).reportError(error, stack),
  );
  final present = FlutterError.onError;
  FlutterError.onError = (details) {
    present?.call(details);
    // Silent errors are expected, such as a photo that cannot be loaded.
    if (!details.silent) report(details.exception, details.stack);
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    report(error, stack);
    // Not handled: the platform still logs it.
    return false;
  };
}
