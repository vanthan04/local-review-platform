import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_review/features/places/domain/place_filters.dart';

class FiltersController extends Notifier<PlaceFilters> {
  @override
  PlaceFilters build() => noFilters;

  void setQuery(String query) => state = (
    query: query.trim(),
    categoryId: state.categoryId,
    minRating: state.minRating,
  );

  void setCategory(String? id) =>
      state = (query: state.query, categoryId: id, minRating: state.minRating);

  void setMinRating(int? rating) => state = (
    query: state.query,
    categoryId: state.categoryId,
    minRating: rating,
  );
}

final filtersProvider = NotifierProvider<FiltersController, PlaceFilters>(
  FiltersController.new,
);

class ListOptionsController extends Notifier<PlaceListOptions> {
  @override
  PlaceListOptions build() => defaultListOptions;

  void set(PlaceListOptions options) => state = options;
}

final listOptionsProvider =
    NotifierProvider<ListOptionsController, PlaceListOptions>(
      ListOptionsController.new,
    );
