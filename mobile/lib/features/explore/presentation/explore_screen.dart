import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_spacing.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/error_message.dart';
import '../../map/domain/geo.dart';
import '../../map/presentation/app_map.dart';
import '../../map/presentation/my_location_button.dart';
import 'explore_controller.dart';
import 'place_preview.dart';

class ExploreScreen extends ConsumerStatefulWidget {
  const ExploreScreen({super.key});

  @override
  ConsumerState<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends ConsumerState<ExploreScreen> {
  AppMapController? _map;
  bool _showMyLocation = false;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(exploreControllerProvider);
    final controller = ref.read(exploreControllerProvider.notifier);
    return Scaffold(
      appBar: AppBar(title: Text(AppLocalizations.of(context).navExplore)),
      body: Stack(
        children: [
          Positioned.fill(
            child: AppMap(
              config: MapViewConfig(
                initialCamera: (center: hoChiMinhCity, zoom: 13),
                markers: state.markers,
                selectedId: state.selectedId,
                showMyLocation: _showMyLocation,
                onReady: (map) => _map = map,
                onAreaChanged: controller.showArea,
                onMarkerTap: controller.select,
                onMapTap: () => controller.select(null),
              ),
            ),
          ),
          if (state.loading)
            const Align(
              alignment: Alignment.topCenter,
              child: LinearProgressIndicator(),
            ),
          Align(
            alignment: Alignment.topCenter,
            child: _Notice(state: state, onRetry: controller.retry),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Padding(
                  // Leaves room for the map attribution.
                  padding: const EdgeInsets.only(
                    right: AppSpacing.lg,
                    bottom: AppSpacing.xxl,
                  ),
                  child: MyLocationButton(
                    onLocated: (position) {
                      setState(() => _showMyLocation = true);
                      _map?.moveTo(position, zoom: 15);
                    },
                  ),
                ),
                if (state.selectedId case final id?)
                  PlacePreview(
                    placeId: id,
                    onClose: () => controller.select(null),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Explains why the map shows few or no places.
class _Notice extends StatelessWidget {
  const _Notice({required this.state, required this.onRetry});

  final ExploreState state;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final error = state.error;
    final message = switch (state) {
      _ when error != null => errorMessage(l10n, error),
      ExploreState(tooLarge: true) => l10n.mapZoomIn,
      ExploreState(truncated: true) => l10n.mapTruncated,
      ExploreState(loaded: true, markers: []) => l10n.mapEmpty,
      _ => null,
    };
    if (message == null) return const SizedBox.shrink();
    return Semantics(
      liveRegion: true,
      child: Card(
        margin: const EdgeInsets.all(AppSpacing.md),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.sm,
          ),
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(message),
              if (error != null)
                TextButton(onPressed: onRetry, child: Text(l10n.retry)),
            ],
          ),
        ),
      ),
    );
  }
}
