import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_review/app/theme/app_spacing.dart';
import 'package:local_review/features/onboarding/presentation/onboarding_controller.dart';
import 'package:local_review/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Shows the introduction before [child] when the app starts the first time.
class OnboardingGate extends ConsumerWidget {
  const OnboardingGate({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      switch (ref.watch(onboardingProvider).value) {
        // Only for a moment. Building the app would already load the map.
        null => const Scaffold(),
        true => const OnboardingScreen(),
        false => child,
      };
}

/// Asks for no permission: that happens where a feature needs it.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  static const _count = 3;

  final _pages = PageController();
  int _page = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _next() {
    if (_page == _count - 1) return _finish();
    _pages.nextPage(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeInOut,
    );
  }

  void _finish() => ref.read(onboardingProvider.notifier).finish();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Container(
              alignment: Alignment.centerRight,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
              child: TextButton(
                onPressed: _finish,
                child: Text(l10n.introSkip),
              ),
            ),
            Expanded(
              child: PageView(
                controller: _pages,
                onPageChanged: (page) => setState(() => _page = page),
                children: [
                  _Page(
                    icon: Icons.map_outlined,
                    title: l10n.introExploreTitle,
                    text: l10n.introExplore,
                  ),
                  _Page(
                    icon: Icons.rate_review_outlined,
                    title: l10n.introReviewTitle,
                    text: l10n.introReview,
                  ),
                  _Page(
                    icon: Icons.add_location_alt_outlined,
                    title: l10n.introContributeTitle,
                    text: l10n.introContribute,
                  ),
                ],
              ),
            ),
            Semantics(
              label: l10n.introPage(_page + 1, _count),
              liveRegion: true,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: AppSpacing.sm,
                children: [
                  for (var i = 0; i < _count; i++)
                    Icon(
                      Icons.circle,
                      size: 10,
                      color: i == _page
                          ? colors.primary
                          : colors.outlineVariant,
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _next,
                  child: Text(
                    _page == _count - 1 ? l10n.introStart : l10n.introNext,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Page extends StatelessWidget {
  const _Page({required this.icon, required this.title, required this.text});

  final IconData icon;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
        child: Column(
          spacing: AppSpacing.lg,
          children: [
            Icon(icon, size: 96, color: theme.colorScheme.primary),
            Semantics(
              header: true,
              child: Text(
                title,
                style: theme.textTheme.headlineSmall,
                textAlign: TextAlign.center,
              ),
            ),
            Text(
              text,
              style: theme.textTheme.bodyLarge,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
