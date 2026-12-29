import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:local_review/app/app_shell.dart';
import 'package:local_review/app/routes.dart';
import 'package:local_review/features/auth/presentation/auth_controller.dart';
import 'package:local_review/features/auth/presentation/auth_gate.dart';
import 'package:local_review/features/auth/presentation/forgot_password_screen.dart';
import 'package:local_review/features/auth/presentation/login_screen.dart';
import 'package:local_review/features/auth/presentation/register_screen.dart';
import 'package:local_review/features/contributions/presentation/activity_screen.dart';
import 'package:local_review/features/contributions/presentation/contribute_screen.dart';
import 'package:local_review/features/explore/presentation/explore_screen.dart';
import 'package:local_review/features/favorites/presentation/saved_screen.dart';
import 'package:local_review/features/moderation/presentation/moderation_screen.dart';
import 'package:local_review/features/places/presentation/add_place_screen.dart';
import 'package:local_review/features/places/presentation/place_screen.dart';
import 'package:local_review/features/places/presentation/suggest_edit_screen.dart';
import 'package:local_review/features/profile/presentation/delete_account_screen.dart';
import 'package:local_review/features/profile/presentation/edit_profile_screen.dart';
import 'package:local_review/features/profile/presentation/profile_screen.dart';
import 'package:local_review/features/reviews/presentation/review_form_screen.dart';
import 'package:local_review/features/telemetry/presentation/privacy_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final authChanges = ValueNotifier<Object?>(null);
  ref.listen(
    authControllerProvider,
    (_, next) => authChanges.value = next,
    fireImmediately: true,
  );

  final router = GoRouter(
    initialLocation: AppRoutes.explore,
    refreshListenable: authChanges,
    redirect: (context, state) {
      final auth = ref.read(authControllerProvider);
      return AppRoutes.redirect(
        state.uri,
        signedIn: auth.value != null,
        // Unknown while a saved session is being restored: AuthGate waits.
        signedOut: auth.hasValue && !auth.isLoading && auth.value == null,
      );
    },
    routes: [
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.register,
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: AppRoutes.forgotPassword,
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: AppRoutes.privacy,
        builder: (context, state) => const PrivacyScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(shell: shell),
        // Same order as the destinations in AppShell.
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.explore,
                builder: (context, state) => const ExploreScreen(),
                routes: [_placeRoute()],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.saved,
                builder: (context, state) =>
                    AuthGate(builder: (context, user) => const SavedScreen()),
                routes: [_placeRoute()],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.contribute,
                builder: (context, state) => AuthGate(
                  builder: (context, user) => const ContributeScreen(),
                ),
                routes: [
                  GoRoute(
                    path: 'add',
                    builder: (context, state) => AuthGate(
                      builder: (context, user) => const AddPlaceScreen(),
                    ),
                  ),
                  _placeRoute(),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.profile,
                builder: (context, state) => const ProfileScreen(),
                routes: [
                  GoRoute(
                    path: 'edit',
                    builder: (context, state) => const EditProfileScreen(),
                  ),
                  GoRoute(
                    path: 'activity',
                    builder: (context, state) => AuthGate(
                      builder: (context, user) => const ActivityScreen(),
                    ),
                  ),
                  GoRoute(
                    path: 'moderation',
                    builder: (context, state) => AuthGate(
                      builder: (context, user) => const ModerationScreen(),
                    ),
                  ),
                  GoRoute(
                    path: 'delete',
                    builder: (context, state) => AuthGate(
                      builder: (context, user) => const DeleteAccountScreen(),
                    ),
                  ),
                  _placeRoute(),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );
  ref.onDispose(() {
    router.dispose();
    authChanges.dispose();
  });
  return router;
});

/// The screens of one place, for every tab that lists places.
GoRoute _placeRoute() => GoRoute(
  path: 'place/:id',
  builder: (context, state) => PlaceScreen(
    placeId: state.pathParameters['id']!,
    location: state.matchedLocation,
  ),
  routes: [
    GoRoute(
      path: 'review',
      builder: (context, state) => AuthGate(
        builder: (context, user) =>
            ReviewFormScreen(placeId: state.pathParameters['id']!),
      ),
    ),
    GoRoute(
      path: 'suggest',
      builder: (context, state) => AuthGate(
        builder: (context, user) =>
            SuggestEditScreen(placeId: state.pathParameters['id']!),
      ),
    ),
  ],
);
