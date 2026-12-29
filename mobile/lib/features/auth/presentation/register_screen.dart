import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_review/features/auth/presentation/auth_controller.dart';
import 'package:local_review/features/auth/presentation/password_field.dart';
import 'package:local_review/features/auth/presentation/validators.dart';
import 'package:local_review/l10n/app_localizations.dart';
import 'package:local_review/shared/widgets/submit_form.dart';
import 'package:material_ui/material_ui.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _displayName = TextEditingController();
  final _username = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _displayName.dispose();
    _username.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final validators = Validators(l10n);
    return SubmitForm(
      title: l10n.createAccount,
      submitLabel: l10n.createAccount,
      onSubmit: () => ref
          .read(authControllerProvider.notifier)
          .register(
            email: _email.text.trim(),
            password: _password.text,
            username: _username.text.trim().toLowerCase(),
            displayName: _displayName.text.trim(),
          ),
      fields: [
        TextFormField(
          controller: _displayName,
          validator: validators.required,
          maxLength: 50,
          textCapitalization: TextCapitalization.words,
          autofillHints: const [AutofillHints.name],
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(
            labelText: l10n.displayName,
            counterText: '',
          ),
        ),
        TextFormField(
          controller: _username,
          validator: validators.username,
          maxLength: 30,
          autocorrect: false,
          autofillHints: const [AutofillHints.newUsername],
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(
            labelText: l10n.username,
            helperText: l10n.usernameHelp,
            helperMaxLines: 2,
            errorMaxLines: 2,
            counterText: '',
          ),
        ),
        TextFormField(
          controller: _email,
          validator: validators.email,
          keyboardType: TextInputType.emailAddress,
          autocorrect: false,
          autofillHints: const [AutofillHints.email],
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(labelText: l10n.email),
        ),
        PasswordField(
          controller: _password,
          label: l10n.password,
          validator: validators.newPassword,
          isNew: true,
        ),
      ],
    );
  }
}
