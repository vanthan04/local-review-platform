import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:local_review/app/routes.dart';
import 'package:local_review/features/auth/data/auth_repository.dart';
import 'package:local_review/features/auth/presentation/password_field.dart';
import 'package:local_review/features/auth/presentation/validators.dart';
import 'package:local_review/l10n/app_localizations.dart';
import 'package:local_review/shared/widgets/submit_form.dart';
import 'package:material_ui/material_ui.dart';

/// Asks for the email first, then for the code from the message and a new
/// password.
class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _email = TextEditingController();
  final _code = TextEditingController();
  final _password = TextEditingController();
  bool _codeSent = false;

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _sendCode() async {
    await ref
        .read(authRepositoryProvider)
        .requestPasswordReset(_email.text.trim());
    if (mounted) setState(() => _codeSent = true);
  }

  Future<void> _resetPassword() async {
    await ref
        .read(authRepositoryProvider)
        .resetPassword(token: _code.text.trim(), newPassword: _password.text);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context).passwordChanged)),
    );
    context.go(AppRoutes.login);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final validators = Validators(l10n);
    if (!_codeSent) {
      return SubmitForm(
        key: const ValueKey('request'),
        title: l10n.resetPassword,
        intro: l10n.resetIntro,
        submitLabel: l10n.sendCode,
        onSubmit: _sendCode,
        fields: [
          TextFormField(
            controller: _email,
            validator: validators.email,
            keyboardType: TextInputType.emailAddress,
            autocorrect: false,
            autofillHints: const [AutofillHints.email],
            decoration: InputDecoration(labelText: l10n.email),
          ),
        ],
      );
    }
    return SubmitForm(
      key: const ValueKey('reset'),
      title: l10n.resetPassword,
      intro: l10n.resetCodeIntro(_email.text.trim()),
      submitLabel: l10n.changePassword,
      onSubmit: _resetPassword,
      fields: [
        TextFormField(
          controller: _code,
          validator: validators.required,
          autocorrect: false,
          enableSuggestions: false,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(labelText: l10n.resetCode),
        ),
        PasswordField(
          controller: _password,
          label: l10n.newPassword,
          validator: validators.newPassword,
          isNew: true,
        ),
      ],
      footer: [
        TextButton(
          onPressed: () => setState(() => _codeSent = false),
          child: Text(l10n.useAnotherEmail),
        ),
      ],
    );
  }
}
