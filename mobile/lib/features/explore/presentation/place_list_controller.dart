import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/paging/paged_notifier.dart';
import '../../map/domain/geo.dart';
import '../../places/data/places_repository.dart';
import '../../places/domain/place.dart';
import 'explore_controller.dart';
import 'explore_filters.dart';

/// The distances are from the middle of the map when the list was opened.
class PlaceListController extends PagedNotifier<PlaceSummary> {
  @override
  void watchInputs() => ref
    ..watch(filtersProvider)
    ..watch(listOptionsProvider);

  @override
  Future<ResultPage<PlaceSummary>> fetchPage(
    String? cursor,
    CancelToken cancelToken,
  ) => ref
      .read(placesRepositoryProvider)
      .fetchList(
        origin:
            ref.read(exploreControllerProvider).area?.center ?? hoChiMinhCity,
        filters: ref.read(filtersProvider),
        options: ref.read(listOptionsProvider),
        cursor: cursor,
        cancelToken: cancelToken,
      );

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
