import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../shared/widgets/load_error.dart';
import '../domain/app_user.dart';
import 'auth_controller.dart';

/// Shows [builder] once the user is known. The router sends signed-out users
/// to the login screen, except from a pushed screen, which it does not check.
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
    if (auth.hasValue && !auth.isLoading) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _signIn(context));
    }
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }

  void _signIn(BuildContext context) {
    if (!context.mounted) return;
    final path = GoRouterState.of(context).uri.path;
    // Other tabs keep their screens, which must not move the user.
    if (GoRouter.of(context).state.uri.path == path) {
      context.go(AppRoutes.loginTo(path));
    }
  }
}
