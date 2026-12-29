import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_review/core/errors/app_exception.dart';
import 'package:local_review/features/explore/presentation/explore_filters.dart';
import 'package:local_review/features/map/domain/geo.dart';
import 'package:local_review/features/map/domain/map_marker.dart';
import 'package:local_review/features/map/presentation/app_map.dart';
import 'package:local_review/features/places/data/places_repository.dart';

@immutable
class ExploreState {
  const ExploreState({
    this.markers = const [],
    this.area,
    this.loading = false,
    this.loaded = false,
    this.truncated = false,
    this.tooLarge = false,
    this.error,
    this.selected,
  });

  final List<MapMarker> markers;

  /// The area on screen, or null before the map is ready.
  final GeoArea? area;
  final bool loading;

  /// The markers belong to [area].
  final bool loaded;

  /// There are more places than the map shows.
  final bool truncated;

  /// The area is too large to load.
  final bool tooLarge;
  final AppException? error;
  final MapMarker? selected;

  ExploreState copyWith({
    List<MapMarker>? markers,
    bool loading = false,
    bool loaded = false,
    bool truncated = false,
    bool tooLarge = false,
    AppException? error,
  }) => ExploreState(
    markers: markers ?? this.markers,
    area: area,
    loading: loading,
    loaded: loaded,
    truncated: truncated,
    tooLarge: tooLarge,
    error: error,
    selected: selected,
  );

  ExploreState withSelected(MapMarker? marker) => ExploreState(
    markers: markers,
    area: area,
    loading: loading,
    loaded: loaded,
    truncated: truncated,
    tooLarge: tooLarge,
    error: error,
    selected: marker,
  );
}

/// Loads the places of the visible area, one request at a time.
class ExploreController extends Notifier<ExploreState> {
  /// The API rejects larger areas.
  static const double _maxDegrees = 5;
  static const _debounce = Duration(milliseconds: 300);

  /// Where the map was last, for when the screen is built again.
  MapCamera? camera;

  Timer? _timer;
  CancelToken? _request;

  @override
  ExploreState build() {
    ref.onDispose(_cancel);
    ref.listen(filtersProvider, (_, _) {
      // The selected place may not match any more.
      select(null);
      if (state.area != null && !state.tooLarge) retry();
    });
    return const ExploreState();
  }

  void showArea(GeoArea area) {
    if (area == state.area && state.error == null) return;
    _cancel();
    final tooLarge = area.height > _maxDegrees || area.width > _maxDegrees;
    state = ExploreState(
      markers: tooLarge ? const [] : state.markers,
      area: area,
      loading: !tooLarge,
      tooLarge: tooLarge,
      selected: state.selected,
    );
    if (!tooLarge) _timer = Timer(_debounce, _load);
  }

  void retry() {
    _cancel();
    state = state.copyWith(loading: true);
    _load();
  }

  void select(MapMarker? marker) => state = state.withSelected(marker);

  void selectId(String id) =>
      select(state.markers.where((marker) => marker.id == id).firstOrNull);

  Future<void> _load() async {
    final area = state.area;
    if (area == null) return;
    final request = _request = CancelToken();
    try {
      final result = await ref
          .read(placesRepositoryProvider)
          .fetchInArea(
            area,
            filters: ref.read(filtersProvider),
            cancelToken: request,
          );
      if (request.isCancelled) return;
      state = state.copyWith(
        markers: result.markers,
        loaded: true,
        truncated: result.truncated,
      );
    } on AppException catch (error) {
      if (!request.isCancelled) state = state.copyWith(error: error);
    }
  }

  void _cancel() {
    _timer?.cancel();
    _request?.cancel();
  }
}

typedef MapTarget = ({String placeId, GeoPoint position});

/// A place that another screen asks the Explore map to show.
class MapTargetController extends Notifier<MapTarget?> {
  @override
  MapTarget? build() => null;

  void set(MapTarget? target) => state = target;
}

final mapTargetProvider = NotifierProvider<MapTargetController, MapTarget?>(
  MapTargetController.new,
);

final exploreControllerProvider =
    NotifierProvider<ExploreController, ExploreState>(ExploreController.new);
