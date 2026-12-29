import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:local_review/app/routes.dart';
import 'package:local_review/app/theme/app_spacing.dart';
import 'package:local_review/features/explore/presentation/explore_controller.dart';
import 'package:local_review/features/explore/presentation/explore_filters.dart';
import 'package:local_review/features/explore/presentation/explore_header.dart';
import 'package:local_review/features/explore/presentation/place_list.dart';
import 'package:local_review/features/explore/presentation/place_preview.dart';
import 'package:local_review/features/map/domain/geo.dart';
import 'package:local_review/features/map/domain/map_marker.dart';
import 'package:local_review/features/map/presentation/app_map.dart';
import 'package:local_review/features/map/presentation/my_location_button.dart';
import 'package:local_review/features/places/domain/place_filters.dart';
import 'package:local_review/features/telemetry/data/telemetry_repository.dart';
import 'package:local_review/features/telemetry/presentation/telemetry_controller.dart';
import 'package:local_review/l10n/app_localizations.dart';
import 'package:local_review/shared/error_message.dart';
import 'package:material_ui/material_ui.dart';

class ExploreScreen extends ConsumerStatefulWidget {
  const ExploreScreen({super.key});

  @override
  ConsumerState<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends ConsumerState<ExploreScreen> {
  AppMapController? _map;
  bool _showMyLocation = false;
  bool _showsList = false;

  /// Signing in, for example, leaves this screen and builds it again.
  late final MapCamera _initialCamera =
      ref.read(exploreControllerProvider.notifier).camera ??
      (center: hoChiMinhCity, zoom: 13);

  void _openPlace(String id) => context.push(AppRoutes.place(id));

  void _showTarget() {
    final target = ref.read(mapTargetProvider);
    final map = _map;
    if (target == null || map == null) return;
    ref.read(mapTargetProvider.notifier).set(null);
    setState(() => _showsList = false);
    ref
        .read(exploreControllerProvider.notifier)
        .select(MapMarker(id: target.placeId, position: target.position));
    map.moveTo(target.position, zoom: 16);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(mapTargetProvider, (_, _) => _showTarget());
    return _buildScreen(context);
  }

  Widget _buildScreen(BuildContext context) => Scaffold(
    body: SafeArea(
      bottom: false,
      child: Column(
        children: [
          ExploreHeader(
            showsList: _showsList,
            onShowList: (list) => setState(() => _showsList = list),
          ),
          Expanded(
            // The map keeps its position behind the list.
            child: IndexedStack(
              index: _showsList ? 1 : 0,
              sizing: StackFit.expand,
              children: [
                _buildMap(context),
                if (_showsList)
                  PlaceList(onOpen: _openPlace)
                else
                  const SizedBox.shrink(),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  Widget _buildMap(BuildContext context) {
    final state = ref.watch(exploreControllerProvider);
    final controller = ref.read(exploreControllerProvider.notifier);
    return Stack(
      children: [
        Positioned.fill(
          child: AppMap(
            config: MapViewConfig(
              initialCamera: _initialCamera,
              markers: state.markers,
              selected: state.selected,
              showMyLocation: _showMyLocation,
              onReady: (map) {
                _map = map;
                ref.read(telemetryProvider.notifier).track(AppEvent.mapOpened);
                _showTarget();
              },
              onAreaChanged: (area) {
                controller
                  ..camera = _map?.camera
                  ..showArea(area);
              },
              onMarkerTap: controller.selectId,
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
          child: _Notice(
            state: state,
            filtered: ref.watch(filtersProvider) != noFilters,
            onRetry: controller.retry,
          ),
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
              if (state.selected?.id case final id?)
                PlacePreview(
                  placeId: id,
                  onOpen: () => _openPlace(id),
                  onClose: () => controller.select(null),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Explains why the map shows few or no places.
class _Notice extends StatelessWidget {
  const _Notice({
    required this.state,
    required this.filtered,
    required this.onRetry,
  });

  final ExploreState state;
  final bool filtered;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final error = state.error;
    final message = switch (state) {
      _ when error != null => errorMessage(l10n, error),
      ExploreState(tooLarge: true) => l10n.mapZoomIn,
      ExploreState(truncated: true) => l10n.mapTruncated,
      ExploreState(loaded: true, markers: []) =>
        filtered ? l10n.mapNoMatch : l10n.mapEmpty,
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
