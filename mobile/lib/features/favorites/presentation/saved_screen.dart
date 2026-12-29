import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/paging/paged_list.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../places/presentation/place_tile.dart';
import 'favorites_controller.dart';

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
