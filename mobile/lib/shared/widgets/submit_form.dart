import 'package:local_review/app/theme/app_spacing.dart';
import 'package:local_review/core/errors/app_exception.dart';
import 'package:local_review/l10n/app_localizations.dart';
import 'package:local_review/shared/error_message.dart';
import 'package:material_ui/material_ui.dart';

/// A scrollable form that validates, prevents double submission and shows
/// the error of a failed submission without losing the input.
class SubmitForm extends StatefulWidget {
  const SubmitForm({
    required this.title,
    required this.fields,
    required this.submitLabel,
    required this.onSubmit,
    this.leading,
    this.intro,
    this.footer = const [],
    super.key,
  });

  final String title;
  final Widget? leading;
  final String? intro;
  final List<Widget> fields;
  final String submitLabel;
  final Future<void> Function() onSubmit;
  final List<Widget> footer;

  @override
  State<SubmitForm> createState() => _SubmitFormState();
}

class _SubmitFormState extends State<SubmitForm> {
  final _formKey = GlobalKey<FormState>();
  bool _submitting = false;
  Object? _error;

  Future<void> _submit() async {
    if (_submitting || !_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await widget.onSubmit();
    } on AppException catch (error) {
      if (mounted) setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(widget.title), leading: widget.leading),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Form(
            key: _formKey,
            child: AutofillGroup(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpacing.lg,
                children: [
                  if (widget.intro case final intro?) Text(intro),
                  ...widget.fields,
                  if (_error case final error?)
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        errorMessage(l10n, error),
                        style: TextStyle(color: colors.error),
                      ),
                    ),
                  FilledButton(
                    onPressed: _submitting ? null : _submit,
                    child: _submitting
                        ? const SizedBox.square(
                            dimension: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(widget.submitLabel),
                  ),
                  ...widget.footer,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
