import 'package:local_review/app/theme/app_spacing.dart';
import 'package:local_review/l10n/app_localizations.dart';
import 'package:local_review/shared/error_message.dart';
import 'package:material_ui/material_ui.dart';

/// Replaces content that could not be loaded.
class LoadError extends StatelessWidget {
  const LoadError({required this.error, required this.onRetry, super.key});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: AppSpacing.lg,
          children: [
            Text(errorMessage(l10n, error), textAlign: TextAlign.center),
            FilledButton(onPressed: onRetry, child: Text(l10n.retry)),
          ],
        ),
      ),
    );
  }
}
