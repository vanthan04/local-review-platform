import 'package:flutter/foundation.dart';

@immutable
class PlaceCategory {
  const PlaceCategory({required this.id, required this.name});

  factory PlaceCategory.fromJson(Map<String, dynamic> json) =>
      PlaceCategory(id: json['id'] as String, name: json['name'] as String);

  final String id;
  final String name;
}

/// What a user submits as a new place.
@immutable
class NewPlace {
  const NewPlace({
    required this.requestId,
    required this.name,
    required this.categoryId,
    required this.address,
    required this.latitude,
    required this.longitude,
    this.description,
    this.mediaIds = const [],
  });

  /// Stays the same when a submission is repeated, so that a lost answer does
  /// not lead to a second place.
  final String requestId;
  final String name;
  final String categoryId;
  final String address;
  final double latitude;
  final double longitude;
  final String? description;
  final List<String> mediaIds;

  Map<String, dynamic> toJson() => {
    'clientRequestId': requestId,
    'name': name,
    'categoryId': categoryId,
    'address': address,
    'latitude': latitude,
    'longitude': longitude,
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
