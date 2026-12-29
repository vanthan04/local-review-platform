import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../auth/presentation/auth_gate.dart';
import 'user_avatar.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return AuthGate(
      builder: (context, user) => Scaffold(
        appBar: AppBar(title: Text(l10n.navProfile)),
        body: ListView(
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
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: Text(l10n.editProfile),
              onTap: () => context.go(AppRoutes.editProfile),
            ),
            ListTile(
              leading: const Icon(Icons.logout),
              title: Text(l10n.logout),
              onTap: () => ref.read(authControllerProvider.notifier).logout(),
            ),
          ],
        ),
      ),
    );
  }
}
