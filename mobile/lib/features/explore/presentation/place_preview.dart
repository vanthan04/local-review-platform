import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_spacing.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/error_message.dart';
import '../../places/data/places_repository.dart';
import '../../places/domain/place.dart';

/// Shows the selected place at the bottom of the map.
class PlacePreview extends ConsumerWidget {
  const PlacePreview({required this.placeId, required this.onClose, super.key});

  final String placeId;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final place = ref.watch(placeProvider(placeId));
    return Card(
      margin: const EdgeInsets.all(AppSpacing.md),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.4,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.md,
            children: [
              Expanded(
                child: switch (place) {
                  AsyncValue(:final value?) => _Details(place: value),
                  AsyncValue(:final error?, isLoading: false) => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(errorMessage(l10n, error)),
                      TextButton(
                        onPressed: () => ref.invalidate(placeProvider(placeId)),
                        child: Text(l10n.retry),
                      ),
                    ],
                  ),
                  _ => const Center(child: CircularProgressIndicator()),
                },
              ),
              IconButton(
                onPressed: onClose,
                tooltip: l10n.close,
                icon: const Icon(Icons.close),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Details extends StatelessWidget {
  const _Details({required this.place});

  final Place place;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.xs,
      children: [
        if (place.imageUrls.firstOrNull case final url?)
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.sm),
            child: Image.network(
              url,
              height: 120,
              width: double.infinity,
              fit: BoxFit.cover,
              cacheHeight: 360,
              excludeFromSemantics: true,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
          ),
        Text(place.name, style: text.titleMedium),
        Text(
          place.reviewCount == 0
              ? '${place.categoryName} · ${l10n.noReviews}'
              : '${place.categoryName} · '
                    '${l10n.rating(place.averageRating, place.reviewCount)}',
          style: text.bodyMedium,
        ),
        Text(place.address, style: text.bodySmall),
      ],
    );
  }
}
