import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_review/app/theme/app_spacing.dart';
import 'package:local_review/features/support/presentation/contact_button.dart';
import 'package:local_review/features/telemetry/presentation/telemetry_controller.dart';
import 'package:local_review/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Open to everyone, because usage data does not need an account.
class PrivacyScreen extends ConsumerWidget {
  const PrivacyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final consent = ref.watch(telemetryProvider).value;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.privacy)),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        children: [
          SwitchListTile(
            title: Text(l10n.telemetryShare),
            value: consent == TelemetryConsent.allowed,
            onChanged: consent == null
                ? null
                : ref.read(telemetryProvider.notifier).setAllowed,
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Text(l10n.telemetryExplanation),
          ),
          const Align(child: ContactButton()),
        ],
      ),
    );
  }
}
