import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Build-time settings, passed with `--dart-define-from-file=config/<env>.json`.
class AppConfig {
  AppConfig({required String apiBaseUrl})
    : apiBaseUrl = _validateBaseUrl(apiBaseUrl);

  factory AppConfig.fromEnvironment() =>
      AppConfig(apiBaseUrl: const String.fromEnvironment('API_BASE_URL'));

  final Uri apiBaseUrl;

  static Uri _validateBaseUrl(String value) {
    final uri = Uri.tryParse(value);
    if (uri == null || !uri.isScheme('http') && !uri.isScheme('https')) {
      throw StateError(
        'API_BASE_URL is missing or invalid. '
        'Run with --dart-define-from-file=config/dev.json.',
      );
    }
    return uri;
  }
}

/// Overridden in `main` with the validated configuration.
final appConfigProvider = Provider<AppConfig>(
  (ref) => throw UnimplementedError('appConfigProvider must be overridden'),
);
