import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_review/core/config/app_config.dart';
import 'package:local_review/core/platform/external_apps.dart';
import 'package:local_review/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Writes an email to the people who run the app. Shows nothing in a build
/// without a support address.
class ContactButton extends ConsumerWidget {
  const ContactButton({this.reference, super.key});

  /// Names the content that the user asks about, so that it can be found.
  final String? reference;

  Future<void> _write(
    BuildContext context,
    WidgetRef ref,
    String address,
  ) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final subject = [l10n.appTitle, ?reference].join(' - ');
    final opened = await ref
        .read(externalAppsProvider)
        .open(
          Uri(
            scheme: 'mailto',
            path: address,
            // `queryParameters` would write spaces as `+`.
            query: 'subject=${Uri.encodeComponent(subject)}',
          ),
        );
    if (opened) return;
    messenger
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(l10n.noMailApp(address))));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final address = ref.watch(appConfigProvider).supportEmail;
    if (address.isEmpty) return const SizedBox.shrink();
    return TextButton.icon(
      onPressed: () => _write(context, ref, address),
      icon: const Icon(Icons.mail_outline),
      label: Text(AppLocalizations.of(context).contactSupport),
    );
  }
}
