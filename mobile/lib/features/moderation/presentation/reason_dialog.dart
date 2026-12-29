import 'package:local_review/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Asks for the internal reason of a decision. Returns null when cancelled.
class ReasonDialog extends StatefulWidget {
  const ReasonDialog({required this.action, super.key});

  final String action;

  @override
  State<ReasonDialog> createState() => _ReasonDialogState();
}

class _ReasonDialogState extends State<ReasonDialog> {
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
      title: Text(widget.action),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _reason,
          autofocus: true,
          validator: (value) =>
              (value ?? '').trim().length < 5 ? l10n.fieldReasonShort : null,
          maxLength: 500,
          minLines: 1,
          maxLines: 5,
          decoration: InputDecoration(
            labelText: l10n.modReason,
            helperText: l10n.modReasonHelp,
            helperMaxLines: 3,
            errorMaxLines: 2,
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
        TextButton(
          onPressed: () {
            if (_formKey.currentState!.validate()) {
              Navigator.pop(context, _reason.text.trim());
            }
          },
          child: Text(l10n.confirm),
        ),
      ],
    );
  }
}
