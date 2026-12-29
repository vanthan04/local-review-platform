import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_review/app/theme/app_spacing.dart';
import 'package:local_review/features/places/data/places_repository.dart';
import 'package:local_review/features/places/domain/place.dart';
import 'package:local_review/features/places/presentation/place_rating.dart';
import 'package:local_review/l10n/app_localizations.dart';
import 'package:local_review/shared/error_message.dart';
import 'package:material_ui/material_ui.dart';

/// Shows the selected place at the bottom of the map.
class PlacePreview extends ConsumerWidget {
  const PlacePreview({
    required this.placeId,
    required this.onOpen,
    required this.onClose,
    super.key,
  });

  final String placeId;
  final VoidCallback onOpen;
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
                  AsyncValue(:final value?) => _Details(
                    place: value,
                    onOpen: onOpen,
                  ),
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
  const _Details({required this.place, required this.onOpen});

  final Place place;
  final VoidCallback onOpen;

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
        PlaceRating(
          categoryName: place.categoryName,
          average: place.averageRating,
          count: place.reviewCount,
        ),
        Text(place.address, style: text.bodySmall),
        TextButton(
          onPressed: onOpen,
          style: TextButton.styleFrom(padding: EdgeInsets.zero),
          child: Text(l10n.viewDetails),
        ),
      ],
    );
  }
}
