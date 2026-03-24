import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:better_imposter/core/router/app_routes.dart';
import 'package:better_imposter/features/game/presentation/discussion_screen.dart';
import 'package:better_imposter/features/game/presentation/reveal_screen.dart';
import 'package:better_imposter/features/game/presentation/round_end_screen.dart';
import 'package:better_imposter/features/how_to_play/presentation/how_to_play_screen.dart';
import 'package:better_imposter/features/settings/presentation/settings_screen.dart';
import 'package:better_imposter/features/setup/presentation/setup_screen.dart';

/// Builds app routes for production and tests.
List<RouteBase> buildAppRoutes({
  bool enableSetupPulseAnimation = true,
}) {
  return <RouteBase>[
    GoRoute(
      path: AppRoutes.setup,
      builder: (BuildContext context, GoRouterState state) {
        return SetupScreen(enablePulseAnimation: enableSetupPulseAnimation);
      },
    ),
    GoRoute(
      path: AppRoutes.reveal,
      builder: (BuildContext context, GoRouterState state) {
        return const RevealScreen();
      },
    ),
    GoRoute(
      path: AppRoutes.discussion,
      builder: (BuildContext context, GoRouterState state) {
        return const DiscussionScreen();
      },
    ),
    GoRoute(
      path: AppRoutes.roundEnd,
      builder: (BuildContext context, GoRouterState state) {
        return const RoundEndScreen();
      },
    ),
    GoRoute(
      path: AppRoutes.settings,
      builder: (BuildContext context, GoRouterState state) {
        return const SettingsScreen();
      },
    ),
    GoRoute(
      path: AppRoutes.howToPlay,
      builder: (BuildContext context, GoRouterState state) {
        return const HowToPlayScreen();
      },
    ),
  ];
}

/// All application routes.
final List<RouteBase> appRoutes = buildAppRoutes();

/// The application's [GoRouter] instance.
///
/// Routes to the setup screen by default.
final GoRouter appRouter = GoRouter(
  initialLocation: AppRoutes.setup,
  routes: appRoutes,
);
