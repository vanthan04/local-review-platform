import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/paging/next_page.dart';
import '../../../shared/widgets/load_error.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../explore/presentation/explore_controller.dart';
import '../../explore/presentation/place_list_controller.dart';
import '../../reviews/domain/review.dart';
import '../../reviews/presentation/my_review_section.dart';
import '../../reviews/presentation/review_tile.dart';
import '../../reviews/presentation/reviews_controller.dart';
import '../data/places_repository.dart';
import '../domain/place.dart';
import 'place_rating.dart';

/// Shows one place with its reviews.
class PlaceScreen extends ConsumerWidget {
  const PlaceScreen({required this.placeId, super.key});

  final String placeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final place = ref.watch(placeProvider(placeId));
    // The list behind this screen shows the rating too.
    ref.listen(placeProvider(placeId), (_, next) {
      if (next.value case final loaded?) {
        ref.read(placeListProvider.notifier).updateRating(loaded);
      }
    });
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

class _Details extends ConsumerStatefulWidget {
  const _Details({required this.place});

  final Place place;

  @override
  ConsumerState<_Details> createState() => _DetailsState();
}

class _DetailsState extends ConsumerState<_Details> {
  ReviewSort _sort = ReviewSort.newest;

  @override
  Widget build(BuildContext context) {
    final place = widget.place;
    final query = (placeId: place.id, sort: _sort);
    final reviews = ref.watch(reviewListProvider(query));
    final userId = ref.watch(
      authControllerProvider.select((auth) => auth.value?.id),
    );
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
                onPressed: () {
                  ref.read(mapTargetProvider.notifier).set((
                    placeId: place.id,
                    position: place.position,
                  ));
                  context.go(AppRoutes.explore);
                },
                icon: const Icon(Icons.map_outlined),
                label: Text(l10n.viewOnMap),
              ),
              if (place.description case final description?)
                Text(description, style: text.bodyLarge),
              const Divider(),
              Text(l10n.reviews, style: text.titleLarge),
              MyReviewSection(placeId: place.id),
              if (place.reviewCount > 1)
                Wrap(
                  spacing: AppSpacing.sm,
                  children: [
                    for (final sort in ReviewSort.values)
                      ChoiceChip(
                        label: Text(switch (sort) {
                          ReviewSort.newest => l10n.sortNewest,
                          ReviewSort.highest => l10n.sortHighest,
                          ReviewSort.lowest => l10n.sortLowest,
                        }),
                        selected: sort == _sort,
                        onSelected: (_) => setState(() => _sort = sort),
                      ),
                  ],
                ),
              if (reviews.items.isEmpty && !reviews.hasMore)
                Text(l10n.reviewsEmpty),
            ],
          ),
        ),
        for (final review in reviews.items)
          // The user's own review is already at the top.
          if (review.authorId != userId)
            Padding(
              key: ValueKey(review.id),
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                0,
                AppSpacing.lg,
                AppSpacing.xl,
              ),
              child: ReviewTile(review: review),
            ),
        if (reviews.hasMore)
          NextPage(
            state: reviews,
            onLoad: ref.read(reviewListProvider(query).notifier).loadMore,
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
