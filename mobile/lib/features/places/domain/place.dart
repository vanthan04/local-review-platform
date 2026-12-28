import 'package:flutter/foundation.dart';

import '../../map/domain/geo.dart';

@immutable
class PlaceCategory {
  const PlaceCategory({required this.id, required this.name});

  factory PlaceCategory.fromJson(Map<String, dynamic> json) =>
      PlaceCategory(id: json['id'] as String, name: json['name'] as String);

  final String id;
  final String name;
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
  );

  final String id;
  final String name;
  final String address;
  final String categoryName;
  final double averageRating;
  final int reviewCount;

  /// Work for a limited time.
  final List<String> imageUrls;
}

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
  const PlaceSubmitted(this.placeId);

  final String placeId;
}

class PossibleDuplicates extends SubmitPlaceResult {
  const PossibleDuplicates(this.candidates);

  final List<DuplicateCandidate> candidates;
}
