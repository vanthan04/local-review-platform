/// Which places to show. The map and the list share these.
typedef PlaceFilters = ({String query, String? categoryId, int? minRating});

const PlaceFilters noFilters = (query: '', categoryId: null, minRating: null);

enum PlaceSort { nearest, newest }

/// How the list shows them. A null radius means everywhere.
typedef PlaceListOptions = ({PlaceSort sort, int? radiusKm});

const PlaceListOptions defaultListOptions = (
  sort: PlaceSort.nearest,
  radiusKm: null,
);
