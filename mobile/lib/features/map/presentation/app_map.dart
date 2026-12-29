import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_review/features/map/domain/geo.dart';
import 'package:local_review/features/map/domain/map_marker.dart';
import 'package:local_review/features/map/presentation/maplibre_map_view.dart';

typedef MapCamera = ({GeoPoint center, double zoom});

abstract interface class AppMapController {
  /// What the map shows right now, or null before it is ready.
  MapCamera? get camera;

  Future<void> moveTo(GeoPoint center, {required double zoom});
}

/// Everything a screen can ask of the map. Screens never use the map package
/// directly, so that tests can replace it and the provider can change.
@immutable
class MapViewConfig {
  const MapViewConfig({
    required this.initialCamera,
    required this.onReady,
    this.markers = const [],
    this.selected,
    this.showMyLocation = false,
    this.onAreaChanged,
    this.onMarkerTap,
    this.onMapTap,
  });

  final MapCamera initialCamera;
  final void Function(AppMapController controller) onReady;
  final List<MapMarker> markers;

  /// Shown even when it is not one of [markers], as with a pending place.
  final MapMarker? selected;
  final bool showMyLocation;

  /// Called when the map comes to rest.
  final void Function(GeoArea area)? onAreaChanged;
  final void Function(String id)? onMarkerTap;
  final VoidCallback? onMapTap;

  Iterable<MapMarker> get shownMarkers => [
    for (final marker in markers)
      if (marker.id != selected?.id) marker,
    ?selected,
  ];
}

final mapViewBuilderProvider = Provider<Widget Function(MapViewConfig)>(
  (_) =>
      (config) => MapLibreMapView(config: config),
);

class AppMap extends ConsumerWidget {
  const AppMap({required this.config, super.key});

  final MapViewConfig config;

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      ref.watch(mapViewBuilderProvider)(config);
}
