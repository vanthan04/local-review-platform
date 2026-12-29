import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_review/app/theme/app_spacing.dart';
import 'package:local_review/features/explore/presentation/explore_controller.dart';
import 'package:local_review/features/map/domain/geo.dart';
import 'package:local_review/features/map/presentation/pick_location_screen.dart';
import 'package:local_review/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Chooses the position of a place on a map.
class PlacePositionField extends ConsumerWidget {
  const PlacePositionField({
    required this.onChanged,
    this.initialValue,
    super.key,
  });

  final GeoPoint? initialValue;
  final void Function(GeoPoint position) onChanged;

  Future<void> _pick(
    BuildContext context,
    WidgetRef ref,
    FormFieldState<GeoPoint> field,
  ) async {
    // Starts where the user was looking on the Explore map.
    final area = ref.read(exploreControllerProvider).area;
    final start = area?.center ?? hoChiMinhCity;
    final chosen = field.value;
    final position = await Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute<GeoPoint>(
        builder: (_) => PickLocationScreen(
          initialCamera: chosen == null
              ? (center: start, zoom: 14)
              : (center: chosen, zoom: 17),
        ),
      ),
    );
    if (position == null || !field.mounted) return;
    field.didChange(position);
    onChanged(position);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return FormField<GeoPoint>(
      initialValue: initialValue,
      validator: (position) => position == null ? l10n.positionRequired : null,
      builder: (field) {
        final position = field.value;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpacing.sm,
          children: [
            OutlinedButton.icon(
              onPressed: () => _pick(context, ref, field),
              icon: Icon(position == null ? Icons.map_outlined : Icons.check),
              label: Text(
                position == null ? l10n.pickOnMap : l10n.changePosition,
              ),
            ),
            if (position != null)
              Text(
                l10n.positionChosen(
                  position.latitude.toStringAsFixed(5),
                  position.longitude.toStringAsFixed(5),
                ),
                style: theme.textTheme.bodySmall,
              ),
            if (field.errorText case final error?)
              Text(error, style: TextStyle(color: theme.colorScheme.error)),
          ],
        );
      },
    );
  }
}
