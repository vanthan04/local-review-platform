import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_exception.dart';
import '../../map/domain/geo.dart';
import '../../places/data/places_repository.dart';
import '../../places/domain/place.dart';
import 'explore_controller.dart';
import 'explore_filters.dart';

@immutable
class PlaceListState {
  const PlaceListState({
    this.places = const [],
    this.hasMore = true,
    this.error,
  });

  final List<PlaceSummary> places;
  final bool hasMore;

  /// Why the next page is missing.
  final AppException? error;
}

/// Loads places page by page, and starts again when a filter changes. The
/// distances are from the middle of the map when the list was opened.
class PlaceListController extends Notifier<PlaceListState> {
  String? _cursor;
  CancelToken? _request;

  @override
  PlaceListState build() {
    ref
      ..watch(filtersProvider)
      ..watch(listOptionsProvider)
      ..onDispose(() => _request?.cancel());
    _cursor = null;
    _request = null;
    return const PlaceListState();
  }

  Future<void> loadMore() async {
    if (_request != null || !state.hasMore) return;
    final request = _request = CancelToken();
    final loaded = state.places;
    if (state.error != null) state = PlaceListState(places: loaded);
    try {
      final page = await ref
          .read(placesRepositoryProvider)
          .fetchList(
            origin:
                ref.read(exploreControllerProvider).area?.center ??
                hoChiMinhCity,
            filters: ref.read(filtersProvider),
            options: ref.read(listOptionsProvider),
            cursor: _cursor,
            cancelToken: request,
          );
      if (request.isCancelled) return;
      _request = null;
      _cursor = page.nextCursor;
      state = PlaceListState(
        places: [...loaded, ...page.items],
        hasMore: _cursor != null,
      );
    } on AppException catch (error) {
      if (request.isCancelled) return;
      _request = null;
      state = PlaceListState(places: loaded, error: error);
    }
  }
}

final placeListProvider =
    NotifierProvider.autoDispose<PlaceListController, PlaceListState>(
      PlaceListController.new,
    );
