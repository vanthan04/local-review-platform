import 'package:flutter/widgets.dart';
import 'package:local_review_map/features/map/data/location_service.dart';
import 'package:local_review_map/features/map/domain/geo.dart';
import 'package:local_review_map/features/map/presentation/app_map.dart';

/// Stands in for the native map, which widget tests cannot show.
class FakeMap implements AppMapController {
  /// The settings of the map that was built last.
  late MapViewConfig config;
  final moves = <MapCamera>[];

  @override
  MapCamera? camera;

  @override
  Future<void> moveTo(GeoPoint center, {required double zoom}) async {
    camera = (center: center, zoom: zoom);
    moves.add(camera!);
  }

  Widget build(MapViewConfig config) => _FakeMapView(map: this, config: config);
}

class _FakeMapView extends StatefulWidget {
  const _FakeMapView({required this.map, required this.config});

  final FakeMap map;
  final MapViewConfig config;

  @override
  State<_FakeMapView> createState() => _FakeMapViewState();
}

class _FakeMapViewState extends State<_FakeMapView> {
  @override
  void initState() {
    super.initState();
    widget.map.camera = widget.config.initialCamera;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.config.onReady(widget.map);
    });
  }

  @override
  Widget build(BuildContext context) {
    widget.map.config = widget.config;
    return const SizedBox.expand();
  }
}

class FakeLocationService implements LocationService {
  LocationResult result = (position: null, problem: LocationProblem.denied);
  int requests = 0;
  LocationProblem? opened;

  @override
  Future<LocationResult> locate() async {
    requests++;
    return result;
  }

  @override
  Future<void> openSettings(LocationProblem problem) async => opened = problem;
}
