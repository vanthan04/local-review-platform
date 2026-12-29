import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:local_review/app/routes.dart';
import 'package:local_review/core/uuid.dart';
import 'package:local_review/features/contributions/presentation/contributions_controller.dart';
import 'package:local_review/features/map/domain/geo.dart';
import 'package:local_review/features/media/data/media_repository.dart';
import 'package:local_review/features/media/presentation/photo_uploads.dart';
import 'package:local_review/features/media/presentation/photos_field.dart';
import 'package:local_review/features/places/data/places_repository.dart';
import 'package:local_review/features/places/domain/place.dart';
import 'package:local_review/features/places/presentation/duplicate_dialog.dart';
import 'package:local_review/features/places/presentation/place_position_field.dart';
import 'package:local_review/features/telemetry/data/telemetry_repository.dart';
import 'package:local_review/features/telemetry/presentation/telemetry_controller.dart';
import 'package:local_review/l10n/app_localizations.dart';
import 'package:local_review/shared/widgets/empty_state.dart';
import 'package:local_review/shared/widgets/load_error.dart';
import 'package:local_review/shared/widgets/submit_form.dart';
import 'package:material_ui/material_ui.dart';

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
  bool _lostChanges = false;

  @override
  void initState() {
    super.initState();
    ref.read(telemetryProvider.notifier).track(AppEvent.placeSubmissionStarted);
  }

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
      final choice = await showDialog<DuplicateChoice>(
        context: context,
        builder: (_) => DuplicateDialog(candidates: candidates),
      );
      if (choice == null) return;
      if (choice.openPlaceId case final id?) {
        if (!mounted) return;
        // Coming back returns to the form as it was.
        unawaited(context.push(AppRoutes.place(id, tab: AppRoutes.contribute)));
        return;
      }
      result = await repository.submit(
        place,
        acknowledgement: (
          candidateIds: [for (final candidate in candidates) candidate.id],
          reason: choice.reason!,
        ),
      );
    }
    if (!mounted) return;
    ref
      ..invalidate(myPlacesProvider)
      ..invalidate(contributionStatsProvider)
      ..read(telemetryProvider.notifier)
          .track(AppEvent.placeSubmissionCompleted);
    setState(() {
      _submitted = true;
      _lostChanges = result is PlaceSubmitted && !result.isAsSent;
    });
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
          message: _lostChanges
              ? l10n.placeSubmittedEarlier
              : l10n.placeSubmitted(_name.text.trim()),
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
        PlacePositionField(onChanged: (position) => _position = position),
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
