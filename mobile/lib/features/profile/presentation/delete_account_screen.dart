import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:local_review/app/routes.dart';
import 'package:local_review/features/auth/data/auth_repository.dart';
import 'package:local_review/features/auth/presentation/auth_controller.dart';
import 'package:local_review/features/auth/presentation/password_field.dart';
import 'package:local_review/features/auth/presentation/validators.dart';
import 'package:local_review/l10n/app_localizations.dart';
import 'package:local_review/shared/widgets/submit_form.dart';
import 'package:material_ui/material_ui.dart';

class DeleteAccountScreen extends ConsumerStatefulWidget {
  const DeleteAccountScreen({super.key});

  @override
  ConsumerState<DeleteAccountScreen> createState() =>
      _DeleteAccountScreenState();
}

class _DeleteAccountScreenState extends ConsumerState<DeleteAccountScreen> {
  final _password = TextEditingController();

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.deleteAccountConfirm),
        content: Text(l10n.deleteAccountFinal),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.keep),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.deleteAccount),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final auth = ref.read(authControllerProvider.notifier);
    await ref.read(authRepositoryProvider).deleteMe(_password.text);
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l10n.accountDeleted)));
      // Leave first: this screen would ask to sign in again.
      context.go(AppRoutes.explore);
    }
    await auth.accountDeleted();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SubmitForm(
      title: l10n.deleteAccount,
      intro: l10n.deleteAccountIntro,
      submitLabel: l10n.deleteAccount,
      onSubmit: _submit,
      fields: [
        PasswordField(
          controller: _password,
          label: l10n.password,
          validator: Validators(l10n).required,
        ),
      ],
    );
  }
}
