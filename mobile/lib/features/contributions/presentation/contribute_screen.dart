import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:local_review/app/routes.dart';
import 'package:local_review/app/theme/app_spacing.dart';
import 'package:local_review/features/contributions/presentation/contributions_controller.dart';
import 'package:local_review/features/places/domain/place.dart';
import 'package:local_review/features/places/presentation/place_tile.dart';
import 'package:local_review/features/reviews/domain/review.dart';
import 'package:local_review/features/reviews/presentation/review_tile.dart';
import 'package:local_review/features/support/presentation/contact_button.dart';
import 'package:local_review/l10n/app_localizations.dart';
import 'package:local_review/shared/paging/paged_list.dart';
import 'package:local_review/shared/widgets/empty_state.dart';
import 'package:material_ui/material_ui.dart';

/// What the user added, and the way to add a place.
class ContributeScreen extends StatelessWidget {
  const ContributeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.navContribute),
          bottom: TabBar(
            tabs: [
              Tab(text: l10n.myPlaces),
              Tab(text: l10n.reviews),
            ],
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => context.go(AppRoutes.addPlace),
          icon: const Icon(Icons.add_location_alt_outlined),
          label: Text(l10n.addPlace),
        ),
        body: const TabBarView(children: [_Places(), _Reviews()]),
      ),
    );
  }
}

/// Keeps the last item clear of the button.
const _listPadding = EdgeInsets.only(bottom: 96);

void _open(BuildContext context, String placeId) =>
    context.push(AppRoutes.place(placeId, tab: AppRoutes.contribute));

class _Places extends ConsumerWidget {
  const _Places();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return PagedList(
      state: ref.watch(myPlacesProvider),
      controller: ref.read(myPlacesProvider.notifier),
      padding: _listPadding,
      itemBuilder: (context, item) => PlaceTile(
        key: ValueKey(item.place.id),
        place: item.place,
        detail: switch (item.status) {
          PlaceStatus.pending => l10n.statusPending,
          PlaceStatus.published => l10n.statusPublished,
          PlaceStatus.rejected => l10n.statusRejected,
          PlaceStatus.archived => l10n.statusArchived,
        },
        onTap: () => _open(context, item.place.id),
      ),
      empty: EmptyState(
        icon: Icons.add_location_alt_outlined,
        message: l10n.contributeIntro,
      ),
    );
  }
}

class _Reviews extends ConsumerWidget {
  const _Reviews();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return PagedList(
      state: ref.watch(myReviewsProvider),
      controller: ref.read(myReviewsProvider.notifier),
      padding: _listPadding,
      itemBuilder: (context, item) => _ReviewItem(
        key: ValueKey(item.review.id),
        item: item,
        onTap: () => _open(context, item.placeId),
      ),
      empty: EmptyState(
        icon: Icons.rate_review_outlined,
        message: l10n.myReviewsEmpty,
      ),
    );
  }
}

class _ReviewItem extends StatelessWidget {
  const _ReviewItem({required this.item, required this.onTap, super.key});

  final ReviewOfPlace item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.sm,
        children: [
          Text(item.placeName, style: Theme.of(context).textTheme.titleMedium),
          ReviewTile(review: item.review),
          if (!item.review.isPublished) ...[
            Text(AppLocalizations.of(context).reviewHidden),
            ContactButton(reference: item.review.id),
          ],
        ],
      ),
    ),
  );
}
