import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Build-time settings, passed with `--dart-define-from-file=config/<env>.json`.
class AppConfig {
  AppConfig({
    required String apiBaseUrl,
    this.mapStyleUrl = openFreeMapStyle,
    this.supportEmail = '',
  }) : apiBaseUrl = _validateBaseUrl(apiBaseUrl);

  factory AppConfig.fromEnvironment() => AppConfig(
    apiBaseUrl: const String.fromEnvironment('API_BASE_URL'),
    mapStyleUrl: const String.fromEnvironment(
      'MAP_STYLE_URL',
      defaultValue: openFreeMapStyle,
    ),
    supportEmail: const String.fromEnvironment('SUPPORT_EMAIL'),
  );

  /// Free, without a key and without an uptime guarantee.
  static const openFreeMapStyle =
      'https://tiles.openfreemap.org/styles/liberty';

  /// The version in pubspec.yaml, without the build number.
  static const version = '1.0.0';

  final Uri apiBaseUrl;

  /// A MapLibre style. Changing it changes the map provider.
  final String mapStyleUrl;

  /// Public address for questions and appeals. Empty hides the contact.
  final String supportEmail;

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
