import 'package:flutter/foundation.dart';
import 'package:local_review/features/map/domain/geo.dart';
import 'package:local_review/features/places/domain/place.dart';

/// Works in a browser on every device.
Uri webMapLink(GeoPoint position) => Uri.https(
  'www.google.com',
  '/maps/search/',
  {'api': '1', 'query': '${position.latitude},${position.longitude}'},
);

/// Links that show [place] in a map app, the best one first.
List<Uri> mapAppLinks(Place place, TargetPlatform platform) {
  final position = '${place.position.latitude},${place.position.longitude}';
  return [
    if (platform == TargetPlatform.iOS)
      Uri.https('maps.apple.com', '/', {'ll': position, 'q': place.name}),
    // The user chooses between the installed map apps.
    if (platform == TargetPlatform.android)
      Uri.parse(
        'geo:$position?q=${Uri.encodeComponent('$position(${place.name})')}',
      ),
    webMapLink(place.position),
  ];
}

/// There is no public page for a place yet, so the link shows its position.
String shareText(Place place) =>
    '${place.name}\n${place.address}\n${webMapLink(place.position)}';
