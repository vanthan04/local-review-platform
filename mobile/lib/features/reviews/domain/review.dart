import 'package:flutter/foundation.dart';

enum ReviewSort { newest, highest, lowest }

typedef ReviewPhoto = ({String mediaId, String url});

@immutable
class Review {
  const Review({
    required this.id,
    required this.rating,
    required this.createdAt,
    required this.authorId,
    required this.authorName,
    required this.photos,
    required this.isPublished,
    this.content,
    this.authorAvatarUrl,
  });

  factory Review.fromJson(Map<String, dynamic> json) {
    final author = json['author'] as Map<String, dynamic>;
    return Review(
      id: json['id'] as String,
      rating: json['rating'] as int,
      content: json['content'] as String?,
      createdAt: DateTime.parse(json['createdAt'] as String),
      isPublished: json['status'] == 'PUBLISHED',
      authorId: author['id'] as String,
      authorName: author['displayName'] as String,
      authorAvatarUrl: author['avatarUrl'] as String?,
      photos: [
        for (final image in json['images'] as List<dynamic>)
          if (image case {
            'mediaId': final String mediaId,
            'url': final String url,
          })
            (mediaId: mediaId, url: url),
      ],
    );
  }

  final String id;
  final int rating;
  final String? content;
  final DateTime createdAt;

  /// False when a moderator has hidden it from everyone but the author.
  final bool isPublished;
  final String authorId;
  final String authorName;
  final String? authorAvatarUrl;

  /// The addresses work for a limited time.
  final List<ReviewPhoto> photos;
}

/// What the signed-in user has written, or why they cannot write.
@immutable
class MyReview {
  const MyReview({this.review, this.isOwnPlace = false, this.canWrite = true});

  factory MyReview.fromJson(Map<String, dynamic> json) {
    final review = json['review'] as Map<String, dynamic>?;
    return MyReview(
      review: review == null ? null : Review.fromJson(review),
      isOwnPlace: json['blockedBy'] == 'SELF_REVIEW_NOT_ALLOWED',
      canWrite: json['blockedBy'] == null,
    );
  }

  final Review? review;
  final bool isOwnPlace;
  final bool canWrite;
}

typedef ReviewOfPlace = ({Review review, String placeId, String placeName});

typedef ReviewDraft = ({int rating, String? content, List<String> mediaIds});
