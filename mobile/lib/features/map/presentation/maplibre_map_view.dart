import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_review/core/config/app_config.dart';
import 'package:local_review/features/map/domain/geo.dart';
import 'package:local_review/features/map/presentation/app_map.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:material_ui/material_ui.dart';

class MapLibreMapView extends ConsumerStatefulWidget {
  const MapLibreMapView({required this.config, super.key});

  final MapViewConfig config;

  @override
  ConsumerState<MapLibreMapView> createState() => _MapLibreMapViewState();
}

class _MapLibreMapViewState extends ConsumerState<MapLibreMapView>
    implements AppMapController {
  static const _source = 'places';
  static const _clusterLayer = 'place-clusters';
  static const _clusterCountLayer = 'place-cluster-counts';
  static const _markerLayer = 'place-markers';

  /// Half the side of the area around a tap: markers are smaller than a finger.
  static const double _touchRadius = 22;

  MapLibreMapController? _map;
  bool _styleReady = false;

  @override
  MapCamera? get camera {
    final position = _map?.cameraPosition;
    if (position == null) return null;
    return (
      center: (
        latitude: position.target.latitude,
        longitude: normalizeLongitude(position.target.longitude),
      ),
      zoom: position.zoom,
    );
  }

  @override
  Future<void> moveTo(GeoPoint center, {required double zoom}) async {
    await _map?.animateCamera(
      CameraUpdate.newLatLngZoom(_latLng(center), zoom),
    );
  }

  @override
  void didUpdateWidget(MapLibreMapView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.config.markers, widget.config.markers) ||
        oldWidget.config.selected != widget.config.selected) {
      _showMarkers();
    }
  }

  static LatLng _latLng(GeoPoint point) =>
      LatLng(point.latitude, point.longitude);

  Map<String, dynamic> _geoJson() => {
    'type': 'FeatureCollection',
    'features': [
      for (final marker in widget.config.shownMarkers)
        {
          'type': 'Feature',
          'geometry': {
            'type': 'Point',
            'coordinates': [
              marker.position.longitude,
              marker.position.latitude,
            ],
          },
          'properties': {
            'placeId': marker.id,
            'selected': marker.id == widget.config.selected?.id,
          },
        },
    ],
  };

  Future<void> _showMarkers() async {
    if (_styleReady) await _map?.setGeoJsonSource(_source, _geoJson());
  }

  Future<void> _onStyleLoaded() async {
    final map = _map;
    if (map == null) return;
    final colors = Theme.of(context).colorScheme;
    final language = Localizations.localeOf(context).languageCode;
    final markerColor = colors.primary.toHexStringRGB();
    final selectedColor = colors.tertiary.toHexStringRGB();
    const isCluster = ['has', 'point_count'];
    const isMarker = ['!', isCluster];
    await map.setMapLanguage(language);
    await map.addSource(
      _source,
      GeojsonSourceProperties(
        data: _geoJson(),
        cluster: true,
        clusterMaxZoom: 15,
      ),
    );
    await map.addCircleLayer(
      _source,
      _clusterLayer,
      CircleLayerProperties(
        circleColor: markerColor,
        circleOpacity: 0.85,
        circleRadius: const [
          'step',
          ['get', 'point_count'],
          18,
          10,
          22,
          50,
          28,
        ],
        circleStrokeColor: '#ffffff',
        circleStrokeWidth: 2,
      ),
      filter: isCluster,
      enableInteraction: false,
    );
    await map.addSymbolLayer(
      _source,
      _clusterCountLayer,
      const SymbolLayerProperties(
        textField: ['get', 'point_count_abbreviated'],
        textFont: ['Noto Sans Regular'],
        textSize: 14,
        textColor: '#ffffff',
        textAllowOverlap: true,
      ),
      filter: isCluster,
      enableInteraction: false,
    );
    await map.addCircleLayer(
      _source,
      _markerLayer,
      CircleLayerProperties(
        circleColor: [
          'case',
          ['get', 'selected'],
          selectedColor,
          markerColor,
        ],
        circleRadius: const [
          'case',
          ['get', 'selected'],
          13,
          9,
        ],
        circleStrokeColor: '#ffffff',
        circleStrokeWidth: 3,
      ),
      filter: isMarker,
      enableInteraction: false,
    );
    if (!mounted) return;
    _styleReady = true;
    // The markers may have changed while the layers were being added.
    await _showMarkers();
    if (!mounted) return;
    widget.config.onReady(this);
    await _onIdle();
  }

  Future<void> _onIdle() async {
    final map = _map;
    if (map == null || !_styleReady) return;
    final region = await map.getVisibleRegion();
    if (!mounted) return;
    widget.config.onAreaChanged?.call((
      north: region.northeast.latitude,
      south: region.southwest.latitude,
      east: normalizeLongitude(region.northeast.longitude),
      west: normalizeLongitude(region.southwest.longitude),
    ));
  }

  Future<void> _onTap(Point<double> point, LatLng coordinates) async {
    final map = _map;
    if (map == null || !_styleReady) return;
    final features = await map.queryRenderedFeaturesInRect(
      Rect.fromCircle(center: Offset(point.x, point.y), radius: _touchRadius),
      [_markerLayer, _clusterLayer],
      null,
    );
    if (!mounted) return;
    final hits = [
      for (final feature in features)
        if (feature case {
          'properties': final Map<Object?, Object?> properties,
          'geometry': {
            'coordinates': [final num longitude, final num latitude],
          },
        })
          (
            placeId: properties['placeId'] as String?,
            position: (
              latitude: latitude.toDouble(),
              longitude: longitude.toDouble(),
            ),
          ),
    ];
    if (hits.isEmpty) return widget.config.onMapTap?.call();
    double distance(GeoPoint position) =>
        pow(position.latitude - coordinates.latitude, 2) +
        pow(position.longitude - coordinates.longitude, 2).toDouble();
    hits.sort((a, b) => distance(a.position).compareTo(distance(b.position)));
    final (:placeId, :position) = hits.first;
    if (placeId != null) return widget.config.onMarkerTap?.call(placeId);
    // A cluster: show what is inside.
    await moveTo(position, zoom: (camera?.zoom ?? 12) + 2);
  }

  @override
  Widget build(BuildContext context) {
    final initial = widget.config.initialCamera;
    return MapLibreMap(
      styleString: ref.watch(appConfigProvider).mapStyleUrl,
      initialCameraPosition: CameraPosition(
        target: _latLng(initial.center),
        zoom: initial.zoom,
      ),
      minMaxZoomPreference: const MinMaxZoomPreference(3, 20),
      trackCameraPosition: true,
      rotateGesturesEnabled: false,
      tiltGesturesEnabled: false,
      compassEnabled: false,
      myLocationEnabled: widget.config.showMyLocation,
      onMapCreated: (map) => _map = map,
      onStyleLoadedCallback: () => _guard(_onStyleLoaded),
      onCameraIdle: () => _guard(_onIdle),
      onMapClick: (point, coordinates) =>
          _guard(() => _onTap(point, coordinates)),
    );
  }

  /// The native map may already be gone when an answer arrives.
  Future<void> _guard(Future<void> Function() action) async {
    try {
      await action();
    } on PlatformException {
      if (mounted) rethrow;
    }
  }
}
