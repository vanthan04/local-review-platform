import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:local_review/core/errors/app_exception.dart';
import 'package:local_review/features/places/data/places_repository.dart';
import 'package:local_review/features/places/domain/place.dart';
import 'package:local_review/features/places/presentation/place_position_field.dart';
import 'package:local_review/l10n/app_localizations.dart';
import 'package:local_review/shared/widgets/empty_state.dart';
import 'package:local_review/shared/widgets/load_error.dart';
import 'package:local_review/shared/widgets/submit_form.dart';
import 'package:material_ui/material_ui.dart';

/// Suggests a new name, address or position for a published place.
class SuggestEditScreen extends ConsumerWidget {
  const SuggestEditScreen({required this.placeId, super.key});

  final String placeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final place = ref.watch(placeProvider(placeId));
    if (place.value case final loaded?) return _SuggestEditForm(place: loaded);
    return Scaffold(
      appBar: AppBar(title: Text(AppLocalizations.of(context).suggestEdit)),
      body: place.hasError && !place.isLoading
          ? LoadError(
              error: place.error!,
              onRetry: () => ref.invalidate(placeProvider(placeId)),
            )
          : const Center(child: CircularProgressIndicator()),
    );
  }
}

class _SuggestEditForm extends ConsumerStatefulWidget {
  const _SuggestEditForm({required this.place});

  final Place place;

  @override
  ConsumerState<_SuggestEditForm> createState() => _SuggestEditFormState();
}

class _SuggestEditFormState extends ConsumerState<_SuggestEditForm> {
  late final _name = TextEditingController(text: widget.place.name);
  late final _address = TextEditingController(text: widget.place.address);
  final _note = TextEditingController();
  late var _position = widget.place.position;
  bool _submitted = false;

  @override
  void dispose() {
    _name.dispose();
    _address.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final place = widget.place;
    final name = _name.text.trim();
    final address = _address.text.trim();
    final changes = (
      name: name == place.name ? null : name,
      address: address == place.address ? null : address,
      position: _position == place.position ? null : _position,
    );
    if (changes == (name: null, address: null, position: null)) {
      throw const NoChangesException();
    }
    final note = _note.text.trim();
    await ref
        .read(placesRepositoryProvider)
        .suggestEdit(place.id, changes, note: note.isEmpty ? null : note);
    if (mounted) setState(() => _submitted = true);
  }

  String? Function(String?) _minLength(int length, String message) =>
      (value) => (value ?? '').trim().length < length ? message : null;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final place = widget.place;
    if (_submitted) {
      return Scaffold(
        appBar: AppBar(
          title: Text(l10n.placeSubmittedTitle),
          automaticallyImplyLeading: false,
        ),
        body: EmptyState(
          icon: Icons.hourglass_top,
          message: l10n.suggestionSent,
          action: FilledButton(
            onPressed: () => context.pop(),
            child: Text(l10n.done),
          ),
        ),
      );
    }
    return SubmitForm(
      title: l10n.suggestEdit,
      intro: l10n.suggestIntro,
      submitLabel: l10n.sendSuggestion,
      onSubmit: _submit,
      fields: [
        TextFormField(
          controller: _name,
          validator: _minLength(2, l10n.fieldPlaceNameShort),
          maxLength: 120,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(
            labelText: l10n.placeName,
            helperText: l10n.currentValue(place.name),
            helperMaxLines: 3,
            counterText: '',
          ),
        ),
        TextFormField(
          controller: _address,
          validator: _minLength(5, l10n.fieldAddressShort),
          maxLength: 255,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(
            labelText: l10n.address,
            helperText: l10n.currentValue(place.address),
            helperMaxLines: 5,
            counterText: '',
          ),
        ),
        PlacePositionField(
          initialValue: place.position,
          onChanged: (position) => _position = position,
        ),
        TextFormField(
          controller: _note,
          maxLength: 500,
          minLines: 2,
          maxLines: 6,
          decoration: InputDecoration(labelText: l10n.suggestNote),
        ),
      ],
    );
  }
}
