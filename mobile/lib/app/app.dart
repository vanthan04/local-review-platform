import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/onboarding/presentation/onboarding_screen.dart';
import '../features/telemetry/presentation/telemetry_controller.dart';
import '../l10n/app_localizations.dart';
import 'router.dart';
import 'theme/app_theme.dart';

class LocalReviewApp extends ConsumerStatefulWidget {
  const LocalReviewApp({super.key});

  @override
  ConsumerState<LocalReviewApp> createState() => _LocalReviewAppState();
}

class _LocalReviewAppState extends ConsumerState<LocalReviewApp> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    final telemetry = ref.read(telemetryProvider.notifier);
    _lifecycle = AppLifecycleListener(
      onResume: telemetry.appResumed,
      onPause: telemetry.appPaused,
    );
    telemetry.appResumed();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: ref.watch(routerProvider),
      builder: (_, child) => OnboardingGate(child: child!),
    );
  }
}
