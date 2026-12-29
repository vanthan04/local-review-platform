import 'package:flutter/foundation.dart';
import 'package:local_review/features/map/domain/geo.dart';

@immutable
class PlaceCategory {
  const PlaceCategory({required this.id, required this.name});

  factory PlaceCategory.fromJson(Map<String, dynamic> json) =>
      PlaceCategory(id: json['id'] as String, name: json['name'] as String);

  final String id;
  final String name;
}

enum PlaceStatus {
  pending,
  published,
  rejected,
  archived;

  static PlaceStatus fromJson(Object? json) =>
      values.byName((json! as String).toLowerCase());
}

@immutable
class Place {
  const Place({
    required this.id,
    required this.name,
    required this.address,
    required this.categoryName,
    required this.averageRating,
    required this.reviewCount,
    required this.imageUrls,
    required this.position,
    required this.status,
    this.description,
  });

  factory Place.fromJson(Map<String, dynamic> json) => Place(
    id: json['id'] as String,
    name: json['name'] as String,
    address: json['address'] as String,
    categoryName: (json['category'] as Map<String, dynamic>)['name'] as String,
    averageRating: (json['averageRating'] as num).toDouble(),
    reviewCount: json['reviewCount'] as int,
    imageUrls: [
      for (final image in json['images'] as List<dynamic>)
        (image as Map<String, dynamic>)['url'] as String,
    ],
    position: (
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
    ),
    status: PlaceStatus.fromJson(json['status']),
    description: json['description'] as String?,
  );

  final String id;
  final String name;
  final String address;
  final String categoryName;
  final double averageRating;
  final int reviewCount;

  /// Work for a limited time.
  final List<String> imageUrls;
  final GeoPoint position;
  final PlaceStatus status;
  final String? description;
}

/// A place in a list of results.
@immutable
class PlaceSummary {
  const PlaceSummary({
    required this.id,
    required this.name,
    required this.address,
    required this.categoryName,
    required this.averageRating,
    required this.reviewCount,
    this.distanceMeters,
    this.thumbnailUrl,
  });

  factory PlaceSummary.fromJson(Map<String, dynamic> json) => PlaceSummary(
    id: json['id'] as String,
    name: json['name'] as String,
    address: json['address'] as String,
    categoryName: (json['category'] as Map<String, dynamic>)['name'] as String,
    averageRating: (json['averageRating'] as num).toDouble(),
    reviewCount: json['reviewCount'] as int,
    distanceMeters: json['distanceMeters'] as int?,
    thumbnailUrl: json['thumbnailUrl'] as String?,
  );

  final String id;
  final String name;
  final String address;
  final String categoryName;
  final double averageRating;
  final int reviewCount;

  /// Only in search results.
  final int? distanceMeters;

  /// Works for a limited time.
  final String? thumbnailUrl;

  PlaceSummary withRatingOf(Place place) => PlaceSummary(
    id: id,
    name: name,
    address: address,
    categoryName: categoryName,
    averageRating: place.averageRating,
    reviewCount: place.reviewCount,
    distanceMeters: distanceMeters,
    thumbnailUrl: thumbnailUrl,
  );
}

/// A place that the user added.
typedef MyPlace = ({PlaceSummary place, PlaceStatus status});

/// New values for a published place. Null means no change.
typedef PlaceChanges = ({String? name, String? address, GeoPoint? position});

/// What a user submits as a new place.
@immutable
class NewPlace {
  const NewPlace({
    required this.requestId,
    required this.name,
    required this.categoryId,
    required this.address,
    required this.position,
    this.description,
    this.mediaIds = const [],
  });

  /// Stays the same when a submission is repeated, so that a lost answer does
  /// not lead to a second place.
  final String requestId;
  final String name;
  final String categoryId;
  final String address;
  final GeoPoint position;
  final String? description;
  final List<String> mediaIds;

  Map<String, dynamic> toJson() => {
    'clientRequestId': requestId,
    'name': name,
    'categoryId': categoryId,
    'address': address,
    'latitude': position.latitude,
    'longitude': position.longitude,
    'description': description,
    'mediaIds': mediaIds,
  };

  /// Whether [saved], the answer of the API, has the values of this place.
  bool isSavedAs(Map<String, dynamic> saved) {
    bool near(double value, String key) =>
        (value - (saved[key] as num)).abs() < 1e-6;
    return saved['name'] == name &&
        saved['address'] == address &&
        saved['description'] == description &&
        (saved['category'] as Map<String, dynamic>)['id'] == categoryId &&
        near(position.latitude, 'latitude') &&
        near(position.longitude, 'longitude') &&
        (saved['images'] as List<dynamic>).length == mediaIds.length;
  }
}

/// An existing place that looks like the submitted one.
@immutable
class DuplicateCandidate {
  const DuplicateCandidate({
    required this.id,
    required this.name,
    required this.address,
    required this.distanceMeters,
  });

  factory DuplicateCandidate.fromJson(Map<String, dynamic> json) =>
      DuplicateCandidate(
        id: json['id'] as String,
        name: json['name'] as String,
        address: json['address'] as String,
        distanceMeters: json['distanceMeters'] as int,
      );

  final String id;
  final String name;
  final String address;
  final int distanceMeters;
}

typedef DuplicateAcknowledgement = ({List<String> candidateIds, String reason});

sealed class SubmitPlaceResult {
  const SubmitPlaceResult();
}

class PlaceSubmitted extends SubmitPlaceResult {
  const PlaceSubmitted(this.placeId, {required this.isAsSent});

  final String placeId;

  /// False when an earlier attempt had been saved, with other values.
  final bool isAsSent;
}

class PossibleDuplicates extends SubmitPlaceResult {
  const PossibleDuplicates(this.candidates);

  final List<DuplicateCandidate> candidates;
}
