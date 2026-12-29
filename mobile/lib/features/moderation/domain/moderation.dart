import 'package:flutter/foundation.dart';
import 'package:local_review/features/places/domain/place.dart';
import 'package:local_review/features/reviews/domain/review.dart';

typedef SimilarPlace = ({
  String name,
  String address,
  int distanceMeters,
  PlaceStatus status,
});

String _nameOf(Object? user) =>
    (user! as Map<String, dynamic>)['displayName'] as String;

/// A place with what only moderators see.
@immutable
class ModeratedPlace {
  const ModeratedPlace({
    required this.place,
    required this.updatedAt,
    required this.submittedBy,
    required this.similar,
    this.duplicateReason,
  });

  factory ModeratedPlace.fromJson(Map<String, dynamic> json) => ModeratedPlace(
    place: Place.fromJson(json),
    updatedAt: json['updatedAt'] as String,
    submittedBy: _nameOf(json['createdBy']),
    duplicateReason: json['duplicateJustification'] as String?,
    similar: [
      for (final place in json['similarPlaces'] as List<dynamic>)
        if (place case {
          'name': final String name,
          'address': final String address,
          'distanceMeters': final int distance,
          'status': final status,
        })
          (
            name: name,
            address: address,
            distanceMeters: distance,
            status: PlaceStatus.fromJson(status),
          ),
    ],
  );

  final Place place;

  /// Sent back with a decision, so that a later change is not approved unseen.
  final String updatedAt;
  final String submittedBy;

  /// Why the user says that it is not one of the [similar] places.
  final String? duplicateReason;
  final List<SimilarPlace> similar;
}

@immutable
class ContentReport {
  const ContentReport({
    required this.id,
    required this.reason,
    required this.reportedBy,
    this.description,
    this.place,
    this.review,
    this.reviewPlaceName,
    this.reviewDeleted = false,
  });

  factory ContentReport.fromJson(Map<String, dynamic> json) {
    final place = json['place'] as Map<String, dynamic>?;
    final review = json['review'] as Map<String, dynamic>?;
    return ContentReport(
      id: json['id'] as String,
      reason: json['reason'] as String,
      description: json['description'] as String?,
      reportedBy: _nameOf(json['reporter']),
      place: place == null ? null : ModeratedPlace.fromJson(place),
      review: review == null ? null : Review.fromJson(review),
      reviewPlaceName:
          (review?['place'] as Map<String, dynamic>?)?['name'] as String?,
      reviewDeleted: review?['isDeleted'] == true,
    );
  }

  final String id;
  final String reason;
  final String? description;
  final String reportedBy;

  /// Either this or [review] is set.
  final ModeratedPlace? place;
  final Review? review;
  final String? reviewPlaceName;

  /// The author deleted the review.
  final bool reviewDeleted;

  /// Everyone can still see what was reported.
  bool get isVisible =>
      place?.place.status == PlaceStatus.published ||
      (review?.isPublished ?? false) && !reviewDeleted;
}

@immutable
class EditSuggestion {
  const EditSuggestion({
    required this.id,
    required this.place,
    required this.submittedBy,
    required this.changes,
    required this.previous,
    this.note,
  });

  factory EditSuggestion.fromJson(Map<String, dynamic> json) => EditSuggestion(
    id: json['id'] as String,
    place: ModeratedPlace.fromJson(json['place'] as Map<String, dynamic>),
    submittedBy: _nameOf(json['submittedBy']),
    changes: json['changes'] as Map<String, dynamic>,
    previous: json['previousValues'] as Map<String, dynamic>,
    note: json['note'] as String?,
  );

  final String id;
  final ModeratedPlace place;
  final String submittedBy;

  /// `name`, `address`, `latitude` and `longitude`, as far as they change.
  final Map<String, dynamic> changes;
  final Map<String, dynamic> previous;
  final String? note;
}
