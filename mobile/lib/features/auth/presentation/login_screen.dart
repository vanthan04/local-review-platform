import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:local_review/app/routes.dart';
import 'package:local_review/features/auth/presentation/auth_controller.dart';
import 'package:local_review/features/auth/presentation/password_field.dart';
import 'package:local_review/features/auth/presentation/validators.dart';
import 'package:local_review/l10n/app_localizations.dart';
import 'package:local_review/shared/widgets/submit_form.dart';
import 'package:material_ui/material_ui.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final validators = Validators(l10n);
    return PopScope(
      // Usually the only screen, so that going back would close the app.
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.go(AppRoutes.explore);
      },
      child: SubmitForm(
        title: l10n.login,
        leading: IconButton(
          icon: const Icon(Icons.close),
          tooltip: l10n.backToExplore,
          onPressed: () => context.go(AppRoutes.explore),
        ),
        submitLabel: l10n.login,
        // The router leaves this screen once the user is signed in.
        onSubmit: () => ref
            .read(authControllerProvider.notifier)
            .login(email: _email.text.trim(), password: _password.text),
        fields: [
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
            validator: validators.required,
          ),
        ],
        footer: [
          TextButton(
            onPressed: () => context.push(AppRoutes.forgotPassword),
            child: Text(l10n.forgotPassword),
          ),
          TextButton(
            onPressed: () => context.push(
              Uri(
                path: AppRoutes.register,
                queryParameters: GoRouterState.of(context).uri.queryParameters,
              ).toString(),
            ),
            child: Text(l10n.createAccount),
          ),
          TextButton(
            onPressed: () => context.push(AppRoutes.privacy),
            child: Text(l10n.privacy),
          ),
        ],
      ),
    );
  }
}
