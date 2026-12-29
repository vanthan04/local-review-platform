import 'package:local_review/app/theme/app_spacing.dart';
import 'package:local_review/features/map/presentation/app_map.dart';
import 'package:local_review/features/map/presentation/my_location_button.dart';
import 'package:local_review/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// The user moves the map under a fixed pin. Returns the chosen position.
class PickLocationScreen extends StatefulWidget {
  const PickLocationScreen({required this.initialCamera, super.key});

  final MapCamera initialCamera;

  @override
  State<PickLocationScreen> createState() => _PickLocationScreenState();
}

class _PickLocationScreenState extends State<PickLocationScreen> {
  /// Further out, the pin covers several streets.
  static const double _minZoom = 15;
  static const double _pinSize = 48;

  AppMapController? _map;
  bool _showMyLocation = false;

  void _confirm() {
    final camera = _map?.camera;
    if (camera == null) return;
    if (camera.zoom >= _minZoom) return Navigator.pop(context, camera.center);
    _map?.moveTo(camera.center, zoom: _minZoom + 1);
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).pinTooFar)),
      );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.pickLocation)),
      floatingActionButton: Padding(
        // Leaves room for the map attribution.
        padding: const EdgeInsets.only(bottom: AppSpacing.xxl),
        child: MyLocationButton(
          onLocated: (position) {
            setState(() => _showMyLocation = true);
            _map?.moveTo(position, zoom: 17);
          },
        ),
      ),
      body: Stack(
        alignment: Alignment.center,
        children: [
          AppMap(
            config: MapViewConfig(
              initialCamera: widget.initialCamera,
              showMyLocation: _showMyLocation,
              onReady: (map) => setState(() => _map = map),
            ),
          ),
          IgnorePointer(
            child: Padding(
              // Puts the tip of the pin, not its middle, on the position.
              padding: const EdgeInsets.only(bottom: _pinSize),
              child: Icon(
                Icons.location_on,
                size: _pinSize,
                color: Theme.of(context).colorScheme.error,
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.md,
            children: [
              Text(l10n.pickLocationHelp, textAlign: TextAlign.center),
              FilledButton(
                onPressed: _map == null ? null : _confirm,
                child: Text(l10n.usePosition),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
