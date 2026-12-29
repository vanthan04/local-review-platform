import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:local_review/core/errors/app_exception.dart';
import 'package:local_review/features/auth/presentation/require_user.dart';
import 'package:local_review/features/media/data/media_repository.dart';
import 'package:local_review/features/media/presentation/photo_uploads.dart';
import 'package:local_review/features/media/presentation/photos_field.dart';
import 'package:local_review/features/reviews/data/reviews_repository.dart';
import 'package:local_review/features/reviews/domain/review.dart';
import 'package:local_review/features/reviews/presentation/reviews_controller.dart';
import 'package:local_review/features/reviews/presentation/star_rating.dart';
import 'package:local_review/features/telemetry/data/telemetry_repository.dart';
import 'package:local_review/features/telemetry/presentation/telemetry_controller.dart';
import 'package:local_review/l10n/app_localizations.dart';
import 'package:local_review/shared/widgets/empty_state.dart';
import 'package:local_review/shared/widgets/load_error.dart';
import 'package:local_review/shared/widgets/submit_form.dart';
import 'package:material_ui/material_ui.dart';

/// Writes a review, or edits the one that the user already has.
class ReviewFormScreen extends ConsumerWidget {
  const ReviewFormScreen({required this.placeId, super.key});

  final String placeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final mine = ref.watch(myReviewProvider(placeId));
    if (mine.value case final loaded?) {
      final review = loaded.review;
      if (loaded.canWrite || (review?.isPublished ?? false)) {
        // Reloading must not replace what the user has typed.
        return _ReviewForm(placeId: placeId, review: review);
      }
      return Scaffold(
        appBar: AppBar(title: Text(l10n.writeReview)),
        body: EmptyState(
          icon: Icons.rate_review_outlined,
          message: loaded.isOwnPlace ? l10n.reviewOwnPlace : l10n.reviewBlocked,
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text(l10n.writeReview)),
      body: mine.hasError && !mine.isLoading
          ? LoadError(
              error: mine.error!,
              onRetry: () {
                retrySession(ref);
                ref.invalidate(myReviewProvider(placeId));
              },
            )
          : const Center(child: CircularProgressIndicator()),
    );
  }
}

class _ReviewForm extends ConsumerStatefulWidget {
  const _ReviewForm({required this.placeId, required this.review});

  final String placeId;
  final Review? review;

  @override
  ConsumerState<_ReviewForm> createState() => _ReviewFormState();
}

class _ReviewFormState extends ConsumerState<_ReviewForm> {
  static const _maxPhotos = 5;

  late int? _rating = widget.review?.rating;
  late final _content = TextEditingController(text: widget.review?.content);
  late final _photos = PhotoUploads(
    ref.read(mediaRepositoryProvider),
    purpose: MediaPurpose.reviewImage,
    limit: _maxPhotos,
    initial: [
      for (final photo in widget.review?.photos ?? const <ReviewPhoto>[])
        PhotoUpload.uploaded(url: photo.url, mediaId: photo.mediaId),
    ],
  );

  @override
  void initState() {
    super.initState();
    if (widget.review == null) _track(AppEvent.reviewSubmissionStarted);
  }

  void _track(AppEvent event) => ref
      .read(telemetryProvider.notifier)
      .track(event, placeId: widget.placeId);

  @override
  void dispose() {
    _content.dispose();
    _photos.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final content = _content.text.trim();
    final draft = (
      rating: _rating!,
      content: content.isEmpty ? null : content,
      mediaIds: _photos.mediaIds,
    );
    final repository = ref.read(reviewsRepositoryProvider);
    try {
      if (widget.review case final review?) {
        await repository.update(review.id, draft);
      } else {
        await repository.create(widget.placeId, draft);
      }
    } on ApiException catch (error) {
      // Already sent, for example when only the answer was lost. Submitting
      // again then changes that review.
      if (error.code == 'REVIEW_ALREADY_EXISTS') {
        ref.invalidate(myReviewProvider(widget.placeId));
      }
      rethrow;
    }
    if (!mounted) return;
    if (widget.review == null) _track(AppEvent.reviewSubmissionCompleted);
    refreshReviews(ref, widget.placeId);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context).reviewSaved)),
    );
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SubmitForm(
      title: widget.review == null ? l10n.writeReview : l10n.editReview,
      submitLabel: widget.review == null ? l10n.submitReview : l10n.save,
      onSubmit: _submit,
      fields: [
        StarRatingField(
          initialValue: _rating,
          onChanged: (rating) => _rating = rating,
        ),
        TextFormField(
          controller: _content,
          maxLength: 2000,
          minLines: 4,
          maxLines: 10,
          decoration: InputDecoration(labelText: l10n.reviewContent),
        ),
        PhotosField(
          uploads: _photos,
          addLabel: l10n.addPhotos,
          helper: l10n.photosHelp(_maxPhotos),
        ),
      ],
    );
  }
}
