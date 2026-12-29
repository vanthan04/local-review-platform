import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:local_review/app/routes.dart';
import 'package:local_review/features/favorites/presentation/favorites_controller.dart';
import 'package:local_review/features/places/presentation/place_tile.dart';
import 'package:local_review/l10n/app_localizations.dart';
import 'package:local_review/shared/paging/paged_list.dart';
import 'package:local_review/shared/widgets/empty_state.dart';
import 'package:material_ui/material_ui.dart';

class SavedScreen extends ConsumerWidget {
  const SavedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.navSaved)),
      body: PagedList(
        state: ref.watch(savedPlacesProvider),
        controller: ref.read(savedPlacesProvider.notifier),
        itemBuilder: (context, place) => PlaceTile(
          key: ValueKey(place.id),
          place: place,
          detail: place.address,
          onTap: () =>
              context.push(AppRoutes.place(place.id, tab: AppRoutes.saved)),
        ),
        empty: EmptyState(
          icon: Icons.bookmark_border,
          message: l10n.savedPlaceholder,
          action: OutlinedButton(
            onPressed: () => context.go(AppRoutes.explore),
            child: Text(l10n.explorePlaces),
          ),
        ),
      ),
    );
  }
}
