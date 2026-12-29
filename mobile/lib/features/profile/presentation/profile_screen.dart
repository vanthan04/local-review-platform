import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/errors/app_exception.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/error_message.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../auth/presentation/auth_gate.dart';
import '../../contributions/presentation/contributions_controller.dart';
import 'user_avatar.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  Future<void> _refresh(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await Future.wait([
        ref.read(authControllerProvider.notifier).reload(),
        ref.refresh(contributionStatsProvider.future),
      ]);
    } on AppException catch (error) {
      messenger
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(errorMessage(l10n, error))));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return AuthGate(
      builder: (context, user) => Scaffold(
        appBar: AppBar(title: Text(l10n.navProfile)),
        body: RefreshIndicator(
          onRefresh: () => _refresh(context, ref),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: UserAvatar(name: user.displayName, url: user.avatarUrl),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(user.displayName, style: text.headlineSmall),
              Text('@${user.username}', style: text.bodyMedium),
              if (user.bio case final bio?) ...[
                const SizedBox(height: AppSpacing.md),
                Text(bio),
              ],
              const SizedBox(height: AppSpacing.xl),
              const _Stats(),
              ListTile(
                leading: const Icon(Icons.notifications_none),
                title: Text(l10n.activity),
                onTap: () => context.go(AppRoutes.activity),
              ),
              if (user.isModerator)
                ListTile(
                  leading: const Icon(Icons.shield_outlined),
                  title: Text(l10n.moderation),
                  onTap: () => context.go(AppRoutes.moderation),
                ),
              ListTile(
                leading: const Icon(Icons.edit_outlined),
                title: Text(l10n.editProfile),
                onTap: () => context.go(AppRoutes.editProfile),
              ),
              ListTile(
                leading: const Icon(Icons.privacy_tip_outlined),
                title: Text(l10n.privacy),
                onTap: () => context.push(AppRoutes.privacy),
              ),
              ListTile(
                leading: const Icon(Icons.logout),
                title: Text(l10n.logout),
                onTap: () => ref.read(authControllerProvider.notifier).logout(),
              ),
              ListTile(
                leading: const Icon(Icons.delete_outline),
                title: Text(l10n.deleteAccount),
                onTap: () => context.go(AppRoutes.deleteAccount),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Left out while loading and when loading fails: pulling down tries again.
class _Stats extends ConsumerWidget {
  const _Stats();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(contributionStatsProvider).value;
    if (stats == null) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: Wrap(
        spacing: AppSpacing.xl,
        runSpacing: AppSpacing.md,
        children: [
          for (final (count, label) in [
            (stats.submittedPlaces, l10n.statsSubmitted),
            (stats.publishedPlaces, l10n.statsPublished),
            (stats.rejectedPlaces, l10n.statsRejected),
            (stats.reviews, l10n.statsReviews),
          ])
            MergeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('$count', style: text.titleLarge),
                  Text(label, style: text.bodySmall),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
