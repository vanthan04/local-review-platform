import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/uuid.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/load_error.dart';
import '../../../shared/widgets/submit_form.dart';
import '../../explore/presentation/explore_controller.dart';
import '../../map/domain/geo.dart';
import '../../map/presentation/pick_location_screen.dart';
import '../../media/data/media_repository.dart';
import '../../media/presentation/photo_uploads.dart';
import '../../media/presentation/photos_field.dart';
import '../data/places_repository.dart';
import '../domain/place.dart';
import 'duplicate_dialog.dart';

class AddPlaceScreen extends ConsumerWidget {
  const AddPlaceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categories = ref.watch(categoriesProvider);
    if (categories.value case final loaded?) {
      return _AddPlaceForm(categories: loaded);
    }
    return Scaffold(
      appBar: AppBar(title: Text(AppLocalizations.of(context).addPlace)),
      body: categories.hasError && !categories.isLoading
          ? LoadError(
              error: categories.error!,
              onRetry: () => ref.invalidate(categoriesProvider),
            )
          : const Center(child: CircularProgressIndicator()),
    );
  }
}

class _AddPlaceForm extends ConsumerStatefulWidget {
  const _AddPlaceForm({required this.categories});

  final List<PlaceCategory> categories;

  @override
  ConsumerState<_AddPlaceForm> createState() => _AddPlaceFormState();
}

class _AddPlaceFormState extends ConsumerState<_AddPlaceForm> {
  static const _maxPhotos = 5;

  final _requestId = randomUuid();
  final _name = TextEditingController();
  final _address = TextEditingController();
  final _description = TextEditingController();
  late final _photos = PhotoUploads(
    ref.read(mediaRepositoryProvider),
    purpose: MediaPurpose.placeImage,
    limit: _maxPhotos,
  );
  String? _categoryId;
  GeoPoint? _position;
  bool _submitted = false;

  @override
  void dispose() {
    _name.dispose();
    _address.dispose();
    _description.dispose();
    _photos.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final description = _description.text.trim();
    final place = NewPlace(
      requestId: _requestId,
      name: _name.text.trim(),
      categoryId: _categoryId!,
      address: _address.text.trim(),
      position: _position!,
      description: description.isEmpty ? null : description,
      mediaIds: _photos.mediaIds,
    );
    final repository = ref.read(placesRepositoryProvider);
    var result = await repository.submit(place);
    // Another similar place may be published while the user is deciding.
    while (result is PossibleDuplicates) {
      if (!mounted) return;
      final candidates = result.candidates;
      final reason = await showDialog<String>(
        context: context,
        builder: (_) => DuplicateDialog(candidates: candidates),
      );
      if (reason == null) return;
      result = await repository.submit(
        place,
        acknowledgement: (
          candidateIds: [for (final candidate in candidates) candidate.id],
          reason: reason,
        ),
      );
    }
    if (mounted) setState(() => _submitted = true);
  }

  String? Function(String?) _minLength(int length, String message) =>
      (value) => (value ?? '').trim().length < length ? message : null;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (_submitted) {
      return Scaffold(
        appBar: AppBar(
          title: Text(l10n.placeSubmittedTitle),
          automaticallyImplyLeading: false,
        ),
        body: EmptyState(
          icon: Icons.hourglass_top,
          message: l10n.placeSubmitted(_name.text.trim()),
          action: FilledButton(
            onPressed: () => context.go(AppRoutes.contribute),
            child: Text(l10n.done),
          ),
        ),
      );
    }
    return SubmitForm(
      title: l10n.addPlace,
      submitLabel: l10n.submitPlace,
      onSubmit: _submit,
      fields: [
        TextFormField(
          controller: _name,
          validator: _minLength(2, l10n.fieldPlaceNameShort),
          maxLength: 120,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(
            labelText: l10n.placeName,
            counterText: '',
          ),
        ),
        DropdownButtonFormField<String>(
          initialValue: _categoryId,
          isExpanded: true,
          items: [
            for (final category in widget.categories)
              DropdownMenuItem(value: category.id, child: Text(category.name)),
          ],
          onChanged: (id) => _categoryId = id,
          validator: (id) => id == null ? l10n.fieldRequired : null,
          decoration: InputDecoration(labelText: l10n.category),
        ),
        TextFormField(
          controller: _address,
          validator: _minLength(5, l10n.fieldAddressShort),
          maxLength: 255,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(labelText: l10n.address, counterText: ''),
        ),
        _PositionField(onChanged: (position) => _position = position),
        TextFormField(
          controller: _description,
          maxLength: 1000,
          minLines: 3,
          maxLines: 8,
          decoration: InputDecoration(labelText: l10n.descriptionOptional),
        ),
        PhotosField(
          uploads: _photos,
          addLabel: l10n.addPhotos,
          helper: l10n.photosHelp(_maxPhotos),
        ),
      ],
    );
  }
}

class _PositionField extends ConsumerWidget {
  const _PositionField({required this.onChanged});

  final void Function(GeoPoint position) onChanged;

  Future<void> _pick(
    BuildContext context,
    WidgetRef ref,
    FormFieldState<GeoPoint> field,
  ) async {
    // Starts where the user was looking on the Explore map.
    final area = ref.read(exploreControllerProvider).area;
    final start = area == null || area.west > area.east
        ? hoChiMinhCity
        : (
            latitude: (area.north + area.south) / 2,
            longitude: (area.east + area.west) / 2,
          );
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
