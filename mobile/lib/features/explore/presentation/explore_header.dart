import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_review/app/theme/app_spacing.dart';
import 'package:local_review/features/explore/presentation/explore_filters.dart';
import 'package:local_review/features/explore/presentation/filter_sheet.dart';
import 'package:local_review/features/places/data/places_repository.dart';
import 'package:local_review/features/telemetry/data/telemetry_repository.dart';
import 'package:local_review/features/telemetry/presentation/telemetry_controller.dart';
import 'package:local_review/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Search, filters and the switch between map and list.
class ExploreHeader extends StatelessWidget {
  const ExploreHeader({
    required this.showsList,
    required this.onShowList,
    super.key,
  });

  final bool showsList;
  final void Function(bool list) onShowList;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.xs,
            0,
          ),
          child: Row(
            children: [
              Expanded(child: _SearchField(onSearch: () => onShowList(true))),
              const FilterButton(),
              IconButton(
                onPressed: () => onShowList(!showsList),
                tooltip: showsList ? l10n.showMap : l10n.showList,
                icon: Icon(showsList ? Icons.map_outlined : Icons.list),
              ),
            ],
          ),
        ),
        const _CategoryChips(),
      ],
    );
  }
}

class _SearchField extends ConsumerStatefulWidget {
  const _SearchField({required this.onSearch});

  /// Called when there is something to search for.
  final VoidCallback onSearch;

  @override
  ConsumerState<_SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends ConsumerState<_SearchField> {
  static const _debounce = Duration(milliseconds: 400);

  late final _text = TextEditingController(
    text: ref.read(filtersProvider).query,
  );
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    _text.dispose();
    super.dispose();
  }

  void _search() {
    _timer?.cancel();
    ref.read(filtersProvider.notifier).setQuery(_text.text);
    if (_text.text.trim().isNotEmpty) widget.onSearch();
  }

  void _clear() {
    _text.clear();
    _search();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return TextField(
      controller: _text,
      maxLength: 100,
      textInputAction: TextInputAction.search,
      onChanged: (_) {
        _timer?.cancel();
        _timer = Timer(_debounce, _search);
      },
      onSubmitted: (_) => _search(),
      decoration: InputDecoration(
        hintText: l10n.search,
        counterText: '',
        isDense: true,
        prefixIcon: const Icon(Icons.search),
        suffixIcon: ValueListenableBuilder(
          valueListenable: _text,
          builder: (_, value, _) => value.text.isEmpty
              ? const SizedBox.shrink()
              : IconButton(
                  onPressed: _clear,
                  tooltip: l10n.clearSearch,
                  icon: const Icon(Icons.clear),
                ),
        ),
      ),
    );
  }
}

class _CategoryChips extends ConsumerWidget {
  const _CategoryChips();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final categories = ref.watch(categoriesProvider);
    final selected = ref.watch(filtersProvider.select((f) => f.categoryId));
    final select = ref.read(filtersProvider.notifier).setCategory;
    if (categories.hasError && !categories.isLoading) {
      return TextButton.icon(
        onPressed: () => ref.invalidate(categoriesProvider),
        icon: const Icon(Icons.refresh),
        label: Text('${l10n.category}: ${l10n.retry}'),
      );
    }
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.xs,
      ),
      child: Row(
        spacing: AppSpacing.sm,
        children: [
          ChoiceChip(
            label: Text(l10n.allCategories),
            selected: selected == null,
            onSelected: (_) => select(null),
          ),
          for (final category in categories.value ?? const [])
            ChoiceChip(
              label: Text(category.name),
              selected: selected == category.id,
              onSelected: (on) {
                select(on ? category.id : null);
                if (!on) return;
                ref
                    .read(telemetryProvider.notifier)
                    .track(
                      AppEvent.categoryFilterSelected,
                      categoryId: category.id,
                    );
              },
            ),
        ],
      ),
    );
  }
}
