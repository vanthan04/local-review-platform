import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_review/features/map/data/location_service.dart';
import 'package:local_review/features/map/domain/geo.dart';
import 'package:local_review/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Reads the position on request. This is the only place that asks for the
/// location permission.
class MyLocationButton extends ConsumerStatefulWidget {
  const MyLocationButton({required this.onLocated, super.key});

  final void Function(GeoPoint position) onLocated;

  @override
  ConsumerState<MyLocationButton> createState() => _MyLocationButtonState();
}

class _MyLocationButtonState extends ConsumerState<MyLocationButton> {
  bool _locating = false;

  Future<void> _locate() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final service = ref.read(locationServiceProvider);
    setState(() => _locating = true);
    final (:position, :problem) = await service.locate();
    if (!mounted) return;
    setState(() => _locating = false);
    if (position != null) return widget.onLocated(position);
    if (problem == null) return;
    messenger
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(switch (problem) {
            LocationProblem.denied => l10n.locationDenied,
            LocationProblem.deniedForever => l10n.locationDeniedForever,
            LocationProblem.turnedOff => l10n.locationTurnedOff,
            LocationProblem.notFound => l10n.locationNotFound,
          }),
          action: switch (problem) {
            LocationProblem.deniedForever ||
            LocationProblem.turnedOff => SnackBarAction(
              label: l10n.openSettings,
              onPressed: () => service.openSettings(problem),
            ),
            _ => null,
          },
        ),
      );
  }

  @override
  Widget build(BuildContext context) => FloatingActionButton.small(
    heroTag: null,
    onPressed: _locating ? null : _locate,
    tooltip: AppLocalizations.of(context).myLocation,
    child: _locating
        ? const SizedBox.square(
            dimension: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : const Icon(Icons.my_location),
  );
}
