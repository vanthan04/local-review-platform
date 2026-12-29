import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_review/core/platform/external_apps.dart';
import 'package:local_review/features/places/domain/place.dart';
import 'package:local_review/features/places/domain/place_links.dart';
import 'package:local_review/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

class SharePlaceButton extends ConsumerWidget {
  const SharePlaceButton({required this.place, super.key});

  final Place place;

  @override
  Widget build(BuildContext context, WidgetRef ref) => IconButton(
    onPressed: () {
      final box = context.findRenderObject()! as RenderBox;
      ref
          .read(externalAppsProvider)
          .share(
            shareText(place),
            origin: box.localToGlobal(Offset.zero) & box.size,
          );
    },
    tooltip: AppLocalizations.of(context).sharePlace,
    icon: Icon(Icons.adaptive.share),
  );
}

class OpenMapAppButton extends ConsumerWidget {
  const OpenMapAppButton({required this.place, super.key});

  final Place place;

  Future<void> _open(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final apps = ref.read(externalAppsProvider);
    for (final link in mapAppLinks(place, defaultTargetPlatform)) {
      if (await apps.open(link)) return;
    }
    messenger
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(l10n.noMapApp)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => OutlinedButton.icon(
    onPressed: () => _open(context, ref),
    icon: const Icon(Icons.open_in_new),
    label: Text(AppLocalizations.of(context).openMapApp),
  );
}
