import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/paging/paged_notifier.dart';
import '../../map/domain/geo.dart';
import '../../places/data/places_repository.dart';
import '../../places/domain/place.dart';
import '../../telemetry/data/telemetry_repository.dart';
import '../../telemetry/presentation/telemetry_controller.dart';
import 'explore_controller.dart';
import 'explore_filters.dart';

/// The distances are from the middle of the map when the list was opened.
class PlaceListController extends PagedNotifier<PlaceSummary> {
  @override
  void watchInputs() => ref
    ..watch(filtersProvider)
    ..watch(listOptionsProvider);

  String? _trackedQuery;

  @override
  Future<ResultPage<PlaceSummary>> fetchPage(
    String? cursor,
    CancelToken cancelToken,
  ) async {
    final filters = ref.read(filtersProvider);
    final page = await ref
        .read(placesRepositoryProvider)
        .fetchList(
          origin:
              ref.read(exploreControllerProvider).area?.center ?? hoChiMinhCity,
          filters: filters,
          options: ref.read(listOptionsProvider),
          cursor: cursor,
          cancelToken: cancelToken,
        );
    if (!cancelToken.isCancelled && filters.query != _trackedQuery) {
      _trackedQuery = filters.query;
      if (filters.query.isNotEmpty) {
        ref
            .read(telemetryProvider.notifier)
            .track(
              AppEvent.placeSearchSubmitted,
              resultCount: page.items.length,
            );
      }
    }
    return page;
  }

  /// Shows a new rating without loading the list again.
  void updateRating(Place place) {
    if (!state.items.any((item) => item.id == place.id)) return;
    state = PagedState(
      items: [
        for (final item in state.items)
          item.id == place.id ? item.withRatingOf(place) : item,
      ],
      hasMore: state.hasMore,
      error: state.error,
    );
  }
}

final placeListProvider =
    NotifierProvider.autoDispose<PlaceListController, PagedState<PlaceSummary>>(
      PlaceListController.new,
    );
