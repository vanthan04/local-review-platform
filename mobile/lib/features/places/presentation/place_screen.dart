import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_spacing.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/load_error.dart';
import '../../map/domain/geo.dart';
import '../data/places_repository.dart';
import '../domain/place.dart';
import 'place_rating.dart';

/// Shows one place. Closes with its position when the user wants to see it on
/// the map.
class PlaceScreen extends ConsumerWidget {
  const PlaceScreen({required this.placeId, super.key});

  final String placeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final place = ref.watch(placeProvider(placeId));
    return Scaffold(
      appBar: AppBar(title: Text(AppLocalizations.of(context).placeDetails)),
      body: switch (place) {
        AsyncValue(:final value?) => _Details(place: value),
        AsyncValue(:final error?, isLoading: false) => LoadError(
          error: error,
          onRetry: () => ref.invalidate(placeProvider(placeId)),
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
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
    return ListView(
      padding: const EdgeInsets.only(bottom: AppSpacing.xl),
      children: [
        if (place.imageUrls.isNotEmpty) _Photos(urls: place.imageUrls),
        Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.md,
            children: [
              Text(place.name, style: text.headlineSmall),
              PlaceRating(
                categoryName: place.categoryName,
                average: place.averageRating,
                count: place.reviewCount,
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpacing.sm,
                children: [
                  const Icon(Icons.place_outlined),
                  Expanded(child: Text(place.address, style: text.bodyLarge)),
                ],
              ),
              OutlinedButton.icon(
                onPressed: () => context.pop<GeoPoint>(place.position),
                icon: const Icon(Icons.map_outlined),
                label: Text(l10n.viewOnMap),
              ),
              if (place.description case final description?)
                Text(description, style: text.bodyLarge),
            ],
          ),
        ),
      ],
    );
  }
}

class _Photos extends StatelessWidget {
  const _Photos({required this.urls});

  final List<String> urls;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final color = Theme.of(context).colorScheme.surfaceContainerHighest;
    return SizedBox(
      height: 240,
      child: LayoutBuilder(
        builder: (context, constraints) => ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: urls.length,
          separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.xs),
          itemBuilder: (context, index) => SizedBox(
            // Part of the next photo shows that there are more.
            width: constraints.maxWidth * (urls.length == 1 ? 1 : 0.88),
            child: Image.network(
              urls[index],
              fit: BoxFit.cover,
              cacheHeight: 720,
              semanticLabel: l10n.photoOf(index + 1, urls.length),
              errorBuilder: (_, _, _) => ColoredBox(
                color: color,
                child: const Icon(Icons.broken_image_outlined),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
