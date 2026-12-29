import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:local_review/app/routes.dart';
import 'package:local_review/app/theme/app_spacing.dart';
import 'package:local_review/core/errors/app_exception.dart';
import 'package:local_review/features/auth/presentation/require_user.dart';
import 'package:local_review/features/reviews/data/reviews_repository.dart';
import 'package:local_review/features/reviews/domain/review.dart';
import 'package:local_review/features/reviews/presentation/review_tile.dart';
import 'package:local_review/features/reviews/presentation/reviews_controller.dart';
import 'package:local_review/features/support/presentation/contact_button.dart';
import 'package:local_review/l10n/app_localizations.dart';
import 'package:local_review/shared/error_message.dart';
import 'package:material_ui/material_ui.dart';

/// The user's own review of a place, or a way to write one.
class MyReviewSection extends ConsumerWidget {
  const MyReviewSection({
    required this.placeId,
    required this.placeLocation,
    super.key,
  });

  final String placeId;

  /// The location of the place's screen.
  final String placeLocation;

  Future<void> _write(BuildContext context, WidgetRef ref) async {
    final route = AppRoutes.review(placeLocation);
    // Comes back to the form after signing in.
    if (await requireUser(context, ref, from: route) && context.mounted) {
      await context.push(route);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final mine = ref.watch(myReviewProvider(placeId));
    return switch (mine) {
      AsyncValue(value: MyReview(:final review?)) => _MyReviewCard(
        placeId: placeId,
        review: review,
        onEdit: () => _write(context, ref),
      ),
      AsyncValue(value: MyReview(isOwnPlace: true)) => Text(
        l10n.reviewOwnPlace,
      ),
      AsyncValue(value: MyReview(canWrite: false)) => Text(l10n.reviewBlocked),
      AsyncValue(value: MyReview()) => FilledButton.icon(
        onPressed: () => _write(context, ref),
        icon: const Icon(Icons.rate_review_outlined),
        label: Text(l10n.writeReview),
      ),
      AsyncValue(:final error?, isLoading: false) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(errorMessage(l10n, error)),
          TextButton(
            onPressed: () {
              retrySession(ref);
              ref.invalidate(myReviewProvider(placeId));
            },
            child: Text(l10n.retry),
          ),
        ],
      ),
      _ => const LinearProgressIndicator(),
    };
  }
}

class _MyReviewCard extends ConsumerStatefulWidget {
  const _MyReviewCard({
    required this.placeId,
    required this.review,
    required this.onEdit,
  });

  final String placeId;
  final Review review;
  final VoidCallback onEdit;

  @override
  ConsumerState<_MyReviewCard> createState() => _MyReviewCardState();
}

class _MyReviewCardState extends ConsumerState<_MyReviewCard> {
  bool _deleting = false;

  Future<void> _delete() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.deleteReviewTitle),
        content: Text(l10n.deleteReviewMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.keepReview),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.deleteReview),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _deleting = true);
    try {
      await ref.read(reviewsRepositoryProvider).delete(widget.review.id);
      messenger.showSnackBar(SnackBar(content: Text(l10n.reviewDeleted)));
      if (mounted) refreshReviews(ref, widget.placeId);
    } on AppException catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text(errorMessage(l10n, error))),
      );
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final review = widget.review;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpacing.sm,
          children: [
            Text(l10n.myReview, style: text.titleSmall),
            ReviewTile(review: review),
            if (!review.isPublished) ...[
              Text(l10n.reviewHidden),
              ContactButton(reference: review.id),
            ],
            Wrap(
              spacing: AppSpacing.sm,
              children: [
                if (review.isPublished)
                  TextButton(
                    onPressed: _deleting ? null : widget.onEdit,
                    child: Text(l10n.editReview),
                  ),
                TextButton(
                  onPressed: _deleting ? null : _delete,
                  child: Text(l10n.deleteReview),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
