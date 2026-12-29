import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:local_review/app/routes.dart';
import 'package:local_review/app/theme/app_spacing.dart';
import 'package:local_review/features/auth/presentation/auth_controller.dart';
import 'package:local_review/features/auth/presentation/require_user.dart';
import 'package:local_review/features/explore/presentation/explore_controller.dart';
import 'package:local_review/features/explore/presentation/place_list_controller.dart';
import 'package:local_review/features/favorites/presentation/save_button.dart';
import 'package:local_review/features/places/data/places_repository.dart';
import 'package:local_review/features/places/domain/place.dart';
import 'package:local_review/features/places/presentation/place_link_buttons.dart';
import 'package:local_review/features/places/presentation/place_rating.dart';
import 'package:local_review/features/reports/data/reports_repository.dart';
import 'package:local_review/features/reports/presentation/report_screen.dart';
import 'package:local_review/features/reviews/domain/review.dart';
import 'package:local_review/features/reviews/presentation/my_review_section.dart';
import 'package:local_review/features/reviews/presentation/review_tile.dart';
import 'package:local_review/features/reviews/presentation/reviews_controller.dart';
import 'package:local_review/features/support/presentation/contact_button.dart';
import 'package:local_review/features/telemetry/data/telemetry_repository.dart';
import 'package:local_review/features/telemetry/presentation/telemetry_controller.dart';
import 'package:local_review/l10n/app_localizations.dart';
import 'package:local_review/shared/paging/next_page.dart';
import 'package:local_review/shared/paging/paged_notifier.dart';
import 'package:local_review/shared/widgets/load_error.dart';
import 'package:material_ui/material_ui.dart';

/// Shows one place with its reviews.
class PlaceScreen extends ConsumerWidget {
  const PlaceScreen({required this.placeId, required this.location, super.key});

  final String placeId;

  /// The location of this screen, which its forms are below.
  final String location;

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
      appBar: AppBar(
        title: Text(AppLocalizations.of(context).placeDetails),
        actions: [
          if (place.value case final loaded?
              when loaded.status == PlaceStatus.published) ...[
            SharePlaceButton(place: loaded),
            SaveButton(placeId: placeId, location: location),
            _Menu(placeId: placeId, location: location),
          ],
        ],
      ),
      body: switch (place) {
        AsyncValue(:final value?) => _Details(place: value, location: location),
        AsyncValue(:final error?, isLoading: false) => LoadError(
          error: error,
          onRetry: () => ref.invalidate(placeProvider(placeId)),
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

enum _Action { suggestEdit, report }

class _Menu extends ConsumerWidget {
  const _Menu({required this.placeId, required this.location});

  final String placeId;
  final String location;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return PopupMenuButton<_Action>(
      onSelected: (action) async {
        switch (action) {
          case _Action.report:
            await openReport(
              context,
              ref,
              target: ReportTarget.place,
              id: placeId,
              location: location,
            );
          case _Action.suggestEdit:
            final route = AppRoutes.suggestEdit(location);
            if (await requireUser(context, ref, from: route) &&
                context.mounted) {
              await context.push(route);
            }
        }
      },
      itemBuilder: (_) => [
        PopupMenuItem(
          value: _Action.suggestEdit,
          child: Text(l10n.suggestEdit),
        ),
        PopupMenuItem(value: _Action.report, child: Text(l10n.reportPlace)),
      ],
    );
  }
}

class _Details extends ConsumerStatefulWidget {
  const _Details({required this.place, required this.location});

  final Place place;
  final String location;

  @override
  ConsumerState<_Details> createState() => _DetailsState();
}

class _DetailsState extends ConsumerState<_Details> {
  ReviewSort _sort = ReviewSort.newest;

  @override
  void initState() {
    super.initState();
    ref
        .read(telemetryProvider.notifier)
        .track(AppEvent.placeDetailViewed, placeId: widget.place.id);
  }

  @override
  Widget build(BuildContext context) {
    final place = widget.place;
    final query = (placeId: place.id, sort: _sort);
    // Only its creator sees a place that is not published. It has no reviews.
    final isPublished = place.status == PlaceStatus.published;
    final reviews = isPublished
        ? ref.watch(reviewListProvider(query))
        : const PagedState<Review>(hasMore: false);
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
              if (!isPublished)
                Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Text(switch (place.status) {
                      PlaceStatus.rejected => l10n.placeRejected,
                      PlaceStatus.archived => l10n.placeArchived,
                      _ => l10n.placePending,
                    }),
                  ),
                ),
              if (place.status
                  case PlaceStatus.rejected || PlaceStatus.archived)
                ContactButton(reference: place.id),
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
              Wrap(
                spacing: AppSpacing.sm,
                children: [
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
                  OpenMapAppButton(place: place),
                ],
              ),
              if (place.description case final description?)
                Text(description, style: text.bodyLarge),
              if (isPublished) ...[
                const Divider(),
                Text(l10n.reviews, style: text.titleLarge),
                MyReviewSection(
                  placeId: place.id,
                  placeLocation: widget.location,
                ),
              ],
              if (isPublished && place.reviewCount > 1)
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
              if (isPublished && reviews.items.isEmpty && !reviews.hasMore)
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
              child: ReviewTile(
                review: review,
                onReport: () => openReport(
                  context,
                  ref,
                  target: ReportTarget.review,
                  id: review.id,
                  location: widget.location,
                ),
              ),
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
