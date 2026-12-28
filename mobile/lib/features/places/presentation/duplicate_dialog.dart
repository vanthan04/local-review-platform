import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_spacing.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/place.dart';

/// Shows similar places. Returns why the new place is different, or null when
/// the user does not want to continue.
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
              Text.rich(
                TextSpan(
                  text: candidate.name,
                  style: Theme.of(context).textTheme.titleSmall,
                  children: [
                    TextSpan(
                      text:
                          '\n${candidate.address}\n'
                          '${l10n.distanceMeters(candidate.distanceMeters)}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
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
              Navigator.pop(context, _reason.text.trim());
            }
          },
          child: Text(l10n.duplicateContinue),
        ),
      ],
    );
  }
}
