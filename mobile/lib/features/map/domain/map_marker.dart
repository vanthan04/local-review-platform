import 'package:flutter/foundation.dart';

import 'geo.dart';

@immutable
class MapMarker {
  const MapMarker({required this.id, required this.position});

  final String id;
  final GeoPoint position;
}
