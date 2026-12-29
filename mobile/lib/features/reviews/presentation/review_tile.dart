import 'package:local_review/app/theme/app_spacing.dart';
import 'package:local_review/features/profile/presentation/user_avatar.dart';
import 'package:local_review/features/reviews/domain/review.dart';
import 'package:local_review/features/reviews/presentation/star_rating.dart';
import 'package:local_review/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

class ReviewTile extends StatelessWidget {
  const ReviewTile({required this.review, this.onReport, super.key});

  final Review review;
  final VoidCallback? onReport;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.sm,
      children: [
        Row(
          spacing: AppSpacing.md,
          children: [
            UserAvatar(
              name: review.authorName,
              url: review.authorAvatarUrl,
              radius: 20,
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(review.authorName, style: text.titleSmall),
                  Wrap(
                    spacing: AppSpacing.sm,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      StarRating(rating: review.rating),
                      Text(
                        l10n.reviewDate(review.createdAt.toLocal()),
                        style: text.bodySmall,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (onReport != null)
              IconButton(
                onPressed: onReport,
                tooltip: l10n.reportReview,
                icon: const Icon(Icons.flag_outlined),
              ),
          ],
        ),
        if (review.content case final content?) Text(content),
        if (review.photos.isNotEmpty) _Photos(photos: review.photos),
      ],
    );
  }
}

class _Photos extends StatelessWidget {
  const _Photos({required this.photos});

  static const double _size = 88;

  final List<ReviewPhoto> photos;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        for (final (index, photo) in photos.indexed)
          Semantics(
            button: true,
            child: InkWell(
              onTap: () => showDialog<void>(
                context: context,
                builder: (_) => _LargePhoto(url: photo.url),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.sm),
                child: Image.network(
                  photo.url,
                  width: _size,
                  height: _size,
                  fit: BoxFit.cover,
                  cacheWidth: 264,
                  semanticLabel: l10n.photoOf(index + 1, photos.length),
                  errorBuilder: (_, _, _) => const SizedBox.square(
                    dimension: _size,
                    child: Icon(Icons.broken_image_outlined),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _LargePhoto extends StatelessWidget {
  const _LargePhoto({required this.url});

  final String url;

  @override
  Widget build(BuildContext context) => Dialog.fullscreen(
    child: Stack(
      children: [
        Positioned.fill(
          child: InteractiveViewer(
            maxScale: 4,
            child: Image.network(
              url,
              errorBuilder: (_, _, _) =>
                  const Icon(Icons.broken_image_outlined),
            ),
          ),
        ),
        SafeArea(
          child: Align(
            alignment: Alignment.topRight,
            child: IconButton.filledTonal(
              onPressed: () => Navigator.pop(context),
              tooltip: AppLocalizations.of(context).close,
              icon: const Icon(Icons.close),
            ),
          ),
        ),
      ],
    ),
  );
}
