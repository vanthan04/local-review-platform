import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/error_message.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/load_error.dart';
import '../../places/domain/place.dart';
import '../../places/presentation/place_rating.dart';
import 'place_list_controller.dart';

class PlaceList extends ConsumerWidget {
  const PlaceList({required this.onOpen, super.key});

  final void Function(String id) onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(placeListProvider);
    final controller = ref.read(placeListProvider.notifier);
    final places = state.places;
    final error = state.error;
    if (places.isEmpty && error != null) {
      return LoadError(error: error, onRetry: controller.loadMore);
    }
    if (places.isEmpty && !state.hasMore) {
      return EmptyState(
        icon: Icons.search_off,
        message: l10n.listEmpty,
        action: OutlinedButton(
          onPressed: () => context.go(AppRoutes.addPlace),
          child: Text(l10n.addPlace),
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      // The caption, the places, and the next page.
      itemCount: places.length + (state.hasMore ? 2 : 1),
      itemBuilder: (context, index) {
        if (index == 0) {
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Text(
              l10n.distanceFromMap,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          );
        }
        if (index <= places.length) {
          final place = places[index - 1];
          return _PlaceTile(place: place, onTap: () => onOpen(place.id));
        }
        if (error != null) {
          return Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              children: [
                Text(errorMessage(l10n, error), textAlign: TextAlign.center),
                TextButton(
                  onPressed: controller.loadMore,
                  child: Text(l10n.retry),
                ),
              ],
            ),
          );
        }
        // Built only when the end of the list comes near.
        return _NextPage(
          key: ValueKey(places.length),
          onVisible: controller.loadMore,
        );
      },
    );
  }
}

class _NextPage extends StatefulWidget {
  const _NextPage({required this.onVisible, super.key});

  final VoidCallback onVisible;

  @override
  State<_NextPage> createState() => _NextPageState();
}

class _NextPageState extends State<_NextPage> {
  @override
  void initState() {
    super.initState();
    _notify();
  }

  @override
  void didUpdateWidget(_NextPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    // The filters may have changed before the first page arrived.
    _notify();
  }

  void _notify() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (mounted) widget.onVisible();
  });

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.all(AppSpacing.xl),
    child: Center(child: CircularProgressIndicator()),
  );
}

class _PlaceTile extends StatelessWidget {
  const _PlaceTile({required this.place, required this.onTap});

  static const double _imageSize = 72;

  final PlaceSummary place;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final placeholder = ColoredBox(
      color: theme.colorScheme.surfaceContainerHighest,
      child: Icon(
        Icons.place_outlined,
        color: theme.colorScheme.onSurfaceVariant,
      ),
    );
    final meters = place.distanceMeters;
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
                    Text(
                      '${meters < 1000 ? l10n.distanceM(meters) : l10n.distanceKm(meters / 1000)}'
                      ' · ${place.address}',
                      style: theme.textTheme.bodySmall,
                    ),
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
