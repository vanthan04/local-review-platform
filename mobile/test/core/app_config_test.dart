import 'package:flutter_test/flutter_test.dart';
import 'package:local_review_map/core/config/app_config.dart';

void main() {
  test('accepts an http or https base URL', () {
    expect(
      AppConfig(apiBaseUrl: 'https://api.example.com/api/v1').apiBaseUrl.host,
      'api.example.com',
    );
  });

  for (final value in ['', 'api.example.com', 'ftp://example.com']) {
    test('rejects "$value"', () {
      expect(() => AppConfig(apiBaseUrl: value), throwsStateError);
    });
  }
}
