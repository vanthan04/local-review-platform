import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../core/errors/app_exception.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/error_message.dart';
import 'auth_controller.dart';

/// Checks a saved session again after that failed, for example offline.
void retrySession(WidgetRef ref) {
  final auth = ref.read(authControllerProvider);
  if (auth.hasError && !auth.isLoading) ref.invalidate(authControllerProvider);
}

/// Whether somebody is signed in. If not, opens the login screen, which
/// returns to [from].
Future<bool> requireUser(
  BuildContext context,
  WidgetRef ref, {
  required String from,
}) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  retrySession(ref);
  try {
    final user = await ref.read(authControllerProvider.future);
    if (!context.mounted) return false;
    if (user == null) context.go(AppRoutes.loginTo(from));
    return user != null;
  } on AppException catch (error) {
    messenger
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(errorMessage(l10n, error))));
    return false;
  }
}
