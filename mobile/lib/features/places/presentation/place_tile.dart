import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_spacing.dart';
import '../domain/place.dart';
import 'place_rating.dart';

/// A place in a list, with one more line of [detail].
class PlaceTile extends StatelessWidget {
  const PlaceTile({
    required this.place,
    required this.detail,
    required this.onTap,
    super.key,
  });

  static const double _imageSize = 72;

  final PlaceSummary place;
  final String detail;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final placeholder = ColoredBox(
      color: theme.colorScheme.surfaceContainerHighest,
      child: Icon(
        Icons.place_outlined,
        color: theme.colorScheme.onSurfaceVariant,
      ),
    );
    return MergeSemantics(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.md,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.sm),
                child: SizedBox.square(
                  dimension: _imageSize,
                  child: switch (place.thumbnailUrl) {
                    final url? => Image.network(
                      url,
                      fit: BoxFit.cover,
                      cacheHeight: 216,
                      excludeFromSemantics: true,
                      errorBuilder: (_, _, _) => placeholder,
                    ),
                    null => placeholder,
                  },
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppSpacing.xs,
                  children: [
                    Text(place.name, style: theme.textTheme.titleMedium),
                    PlaceRating(
                      categoryName: place.categoryName,
                      average: place.averageRating,
                      count: place.reviewCount,
                    ),
                    Text(detail, style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
