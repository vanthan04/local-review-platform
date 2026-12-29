import 'package:flutter/foundation.dart';
import 'package:local_review/features/map/domain/geo.dart';

@immutable
class MapMarker {
  const MapMarker({required this.id, required this.position});

  final String id;
  final GeoPoint position;
}
