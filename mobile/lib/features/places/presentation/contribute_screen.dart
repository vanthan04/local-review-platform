import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/empty_state.dart';

class ContributeScreen extends StatelessWidget {
  const ContributeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.navContribute)),
      body: EmptyState(
        icon: Icons.add_location_alt_outlined,
        message: l10n.contributeIntro,
        action: FilledButton(
          onPressed: () => context.go(AppRoutes.addPlace),
          child: Text(l10n.addPlace),
        ),
      ),
    );
  }
}
