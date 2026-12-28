import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../shared/widgets/load_error.dart';
import '../domain/app_user.dart';
import 'auth_controller.dart';

/// Shows [builder] once the user is known. The router sends signed-out users
/// to the login screen.
class AuthGate extends ConsumerWidget {
  const AuthGate({required this.builder, super.key});

  final Widget Function(BuildContext context, AppUser user) builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authControllerProvider);
    if (auth.value case final user?) return builder(context, user);
    if (auth.hasError && !auth.isLoading) {
      return Scaffold(
        body: LoadError(
          error: auth.error!,
          onRetry: () => ref.invalidate(authControllerProvider),
        ),
      );
    }
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}
