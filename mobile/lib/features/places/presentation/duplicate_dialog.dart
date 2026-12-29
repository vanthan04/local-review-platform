import 'package:local_review/app/theme/app_spacing.dart';
import 'package:local_review/features/places/domain/place.dart';
import 'package:local_review/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Either why the new place is different, or a similar place to look at.
typedef DuplicateChoice = ({String? reason, String? openPlaceId});

/// Shows similar places. Returns null when the user does not want to continue.
class DuplicateDialog extends StatefulWidget {
  const DuplicateDialog({required this.candidates, super.key});

  final List<DuplicateCandidate> candidates;

  @override
  State<DuplicateDialog> createState() => _DuplicateDialogState();
}

class _DuplicateDialogState extends State<DuplicateDialog> {
  final _formKey = GlobalKey<FormState>();
  final _reason = TextEditingController();

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  void _close(DuplicateChoice choice) => Navigator.pop(context, choice);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      scrollable: true,
      title: Text(l10n.duplicateTitle),
      content: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.md,
          children: [
            Text(l10n.duplicateIntro),
            for (final candidate in widget.candidates)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(candidate.name),
                subtitle: Text(
                  '${candidate.address}\n'
                  '${l10n.distanceMeters(candidate.distanceMeters)}',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _close((reason: null, openPlaceId: candidate.id)),
              ),
            TextFormField(
              controller: _reason,
              validator: (value) => (value ?? '').trim().length < 5
                  ? l10n.fieldReasonShort
                  : null,
              maxLength: 300,
              minLines: 1,
              maxLines: 4,
              decoration: InputDecoration(
                labelText: l10n.duplicateReason,
                errorMaxLines: 2,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.duplicateCancel),
        ),
        TextButton(
          onPressed: () {
            if (_formKey.currentState!.validate()) {
              _close((reason: _reason.text.trim(), openPlaceId: null));
            }
          },
          child: Text(l10n.duplicateContinue),
        ),
      ],
    );
  }
}
