import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

/// Hands something over to another app, replaced by a fake in tests.
abstract interface class ExternalApps {
  /// Opens [uri] in its app, and returns false when there is none.
  Future<bool> open(Uri uri);

  /// Lets the user choose where to send [text]. An iPad points at [origin].
  Future<void> share(String text, {required Rect origin});
}

class DeviceExternalApps implements ExternalApps {
  const DeviceExternalApps();

  @override
  Future<bool> open(Uri uri) async {
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<void> share(String text, {required Rect origin}) => SharePlus.instance
      .share(ShareParams(text: text, sharePositionOrigin: origin));
}

final externalAppsProvider = Provider<ExternalApps>(
  (ref) => const DeviceExternalApps(),
);
