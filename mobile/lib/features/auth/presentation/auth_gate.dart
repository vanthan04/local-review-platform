import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_spacing.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/error_message.dart';
import '../domain/app_user.dart';
import 'auth_controller.dart';

/// Shows [builder] once the user is known. The router sends signed-out users
/// to the login screen.
class AuthGate extends ConsumerWidget {
  const AuthGate({required this.builder, super.key});

  final Widget Function(BuildContext context, AppUser user) builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final auth = ref.watch(authControllerProvider);
    if (auth.value case final user?) return builder(context, user);
    if (auth.hasError && !auth.isLoading) {
      return Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: AppSpacing.lg,
              children: [
                Text(
                  errorMessage(l10n, auth.error!),
                  textAlign: TextAlign.center,
                ),
                FilledButton(
                  onPressed: () => ref.invalidate(authControllerProvider),
                  child: Text(l10n.retry),
                ),
              ],
            ),
          ),
        ),
      );
    }
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}
