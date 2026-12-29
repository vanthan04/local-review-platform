import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:local_review/app/routes.dart';
import 'package:local_review/app/theme/app_spacing.dart';
import 'package:local_review/features/telemetry/presentation/telemetry_controller.dart';
import 'package:local_review/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Asks once whether usage data may be sent. The app works without an answer.
class ConsentBanner extends ConsumerWidget {
  const ConsentBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(telemetryProvider).value != TelemetryConsent.undecided) {
      return const SizedBox.shrink();
    }
    final l10n = AppLocalizations.of(context);
    final setAllowed = ref.read(telemetryProvider.notifier).setAllowed;
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerHigh,
      // Leaves room for the screen above when the text is large.
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.35,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.xs,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.telemetryQuestion),
              OverflowBar(
                alignment: MainAxisAlignment.end,
                overflowAlignment: OverflowBarAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => context.push(AppRoutes.privacy),
                    child: Text(l10n.telemetryDetails),
                  ),
                  TextButton(
                    onPressed: () => setAllowed(false),
                    child: Text(l10n.telemetryRefuse),
                  ),
                  TextButton(
                    onPressed: () => setAllowed(true),
                    child: Text(l10n.telemetryAllow),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
