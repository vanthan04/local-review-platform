import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:local_review/app/routes.dart';
import 'package:local_review/app/theme/app_spacing.dart';
import 'package:local_review/features/explore/presentation/place_list_controller.dart';
import 'package:local_review/features/places/presentation/place_tile.dart';
import 'package:local_review/l10n/app_localizations.dart';
import 'package:local_review/shared/paging/next_page.dart';
import 'package:local_review/shared/widgets/empty_state.dart';
import 'package:local_review/shared/widgets/load_error.dart';
import 'package:material_ui/material_ui.dart';

class PlaceList extends ConsumerWidget {
  const PlaceList({required this.onOpen, super.key});

  final void Function(String id) onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(placeListProvider);
    final controller = ref.read(placeListProvider.notifier);
    final places = state.items;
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
          final meters = place.distanceMeters ?? 0;
          final distance = meters < 1000
              ? l10n.distanceM(meters)
              : l10n.distanceKm(meters / 1000);
          return PlaceTile(
            place: place,
            detail: '$distance · ${place.address}',
            onTap: () => onOpen(place.id),
          );
        }
        return NextPage(state: state, onLoad: controller.loadMore);
      },
    );
  }
}
