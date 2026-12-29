import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../core/errors/app_exception.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/error_message.dart';
import '../../auth/presentation/auth_controller.dart';
import 'favorites_controller.dart';

class SaveButton extends ConsumerWidget {
  const SaveButton({required this.placeId, required this.location, super.key});

  final String placeId;

  /// Where to return after signing in.
  final String location;

  Future<void> _toggle(BuildContext context, WidgetRef ref) async {
    if (ref.read(authControllerProvider).value == null) {
      return context.go(AppRoutes.loginTo(location));
    }
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(savedProvider(placeId).notifier).toggle();
    } on AppException catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text(errorMessage(l10n, error))),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final saved = ref.watch(savedProvider(placeId));
    final isSaved = saved.value ?? false;
    return IconButton(
      onPressed: switch (saved) {
        AsyncValue(hasValue: true) => () => _toggle(context, ref),
        AsyncValue(isLoading: true) => null,
        _ => () => ref.invalidate(savedProvider(placeId)),
      },
      isSelected: isSaved,
      tooltip: isSaved ? l10n.unsavePlace : l10n.savePlace,
      icon: const Icon(Icons.bookmark_border),
      selectedIcon: const Icon(Icons.bookmark),
    );
  }
}
