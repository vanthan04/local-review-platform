import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_review/app/theme/app_spacing.dart';
import 'package:local_review/features/explore/presentation/explore_filters.dart';
import 'package:local_review/features/places/domain/place_filters.dart';
import 'package:local_review/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the filters that are not always on screen.
class FilterButton extends ConsumerWidget {
  const FilterButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final options = ref.watch(listOptionsProvider);
    final minRating = ref.watch(filtersProvider.select((f) => f.minRating));
    final active = [
      options.sort != defaultListOptions.sort,
      options.radiusKm != null,
      minRating != null,
    ].where((changed) => changed).length;
    return IconButton(
      onPressed: () => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useRootNavigator: true,
        showDragHandle: true,
        useSafeArea: true,
        builder: (_) => const _FilterSheet(),
      ),
      tooltip: active == 0 ? l10n.filters : l10n.filtersActive(active),
      icon: Badge.count(
        count: active,
        isLabelVisible: active > 0,
        child: const Icon(Icons.tune),
      ),
    );
  }
}

class _FilterSheet extends ConsumerStatefulWidget {
  const _FilterSheet();

  @override
  ConsumerState<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends ConsumerState<_FilterSheet> {
  late PlaceListOptions _options = ref.read(listOptionsProvider);
  late int? _minRating = ref.read(filtersProvider).minRating;

  void _clear() => setState(() {
    _options = defaultListOptions;
    _minRating = null;
  });

  void _apply() {
    ref.read(listOptionsProvider.notifier).set(_options);
    ref.read(filtersProvider.notifier).setMinRating(_minRating);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        AppSpacing.lg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.lg,
        children: [
          _Choices(
            title: l10n.sortBy,
            choices: {
              PlaceSort.nearest: l10n.sortNearest,
              PlaceSort.newest: l10n.sortNewest,
            },
            selected: _options.sort,
            onSelected: (sort) => setState(
              () => _options = (sort: sort, radiusKm: _options.radiusKm),
            ),
          ),
          _Choices(
            title: l10n.distance,
            choices: {
              null: l10n.anyDistance,
              for (final km in [1, 2, 5, 10]) km: l10n.withinKm(km),
            },
            selected: _options.radiusKm,
            onSelected: (km) =>
                setState(() => _options = (sort: _options.sort, radiusKm: km)),
          ),
          _Choices(
            title: l10n.minRating,
            choices: {
              null: l10n.anyRating,
              for (final stars in [3, 4]) stars: l10n.ratingFrom(stars),
            },
            selected: _minRating,
            onSelected: (stars) => setState(() => _minRating = stars),
          ),
          FilledButton(onPressed: _apply, child: Text(l10n.applyFilters)),
          TextButton(onPressed: _clear, child: Text(l10n.clearFilters)),
        ],
      ),
    );
  }
}

class _Choices<T> extends StatelessWidget {
  const _Choices({
    required this.title,
    required this.choices,
    required this.selected,
    required this.onSelected,
  });

  final String title;
  final Map<T, String> choices;
  final T selected;
  final void Function(T value) onSelected;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: AppSpacing.sm,
    children: [
      Text(title, style: Theme.of(context).textTheme.titleSmall),
      Wrap(
        spacing: AppSpacing.sm,
        children: [
          for (final MapEntry(key: value, value: label) in choices.entries)
            ChoiceChip(
              label: Text(label),
              selected: value == selected,
              onSelected: (_) => onSelected(value),
            ),
        ],
      ),
    ],
  );
}
