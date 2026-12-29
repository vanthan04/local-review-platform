import 'package:local_review/app/theme/app_spacing.dart';
import 'package:local_review/l10n/app_localizations.dart';
import 'package:local_review/shared/error_message.dart';
import 'package:local_review/shared/paging/paged_notifier.dart';
import 'package:material_ui/material_ui.dart';

/// The end of a list that has more pages. Loads the next one when it comes
/// near, or offers to try again.
class NextPage extends StatelessWidget {
  const NextPage({required this.state, required this.onLoad, super.key});

  final PagedState<Object> state;
  final VoidCallback onLoad;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (state.error case final error?) {
      return Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          children: [
            Text(errorMessage(l10n, error), textAlign: TextAlign.center),
            TextButton(onPressed: onLoad, child: Text(l10n.retry)),
          ],
        ),
      );
    }
    return _Loading(key: ValueKey(state.items.length), onVisible: onLoad);
  }
}

class _Loading extends StatefulWidget {
  const _Loading({required this.onVisible, super.key});

  final VoidCallback onVisible;

  @override
  State<_Loading> createState() => _LoadingState();
}

class _LoadingState extends State<_Loading> {
  @override
  void initState() {
    super.initState();
    _notify();
  }

  @override
  void didUpdateWidget(_Loading oldWidget) {
    super.didUpdateWidget(oldWidget);
    // The list may have started again before the first page arrived.
    _notify();
  }

  void _notify() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (mounted) widget.onVisible();
  });

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.all(AppSpacing.xl),
    child: Center(child: CircularProgressIndicator()),
  );
}
