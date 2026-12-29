import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_review/app/router.dart';
import 'package:local_review/app/theme/app_theme.dart';
import 'package:local_review/features/onboarding/presentation/onboarding_screen.dart';
import 'package:local_review/features/telemetry/presentation/telemetry_controller.dart';
import 'package:local_review/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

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
