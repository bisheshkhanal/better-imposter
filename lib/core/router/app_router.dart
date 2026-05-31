import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:better_imposter/core/router/app_routes.dart';
import 'package:better_imposter/core/widgets/not_found_screen.dart';
import 'package:better_imposter/features/game/models/game_state.dart';
import 'package:better_imposter/features/game/presentation/discussion_screen.dart';
import 'package:better_imposter/features/game/providers/game_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:better_imposter/features/game/presentation/reveal_screen.dart';
import 'package:better_imposter/features/game/presentation/round_end_screen.dart';
import 'package:better_imposter/features/game/presentation/voting_screen.dart';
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
      redirect: (BuildContext context, GoRouterState state) {
        final container = ProviderScope.containerOf(context);
        final gameState = container.read(gameProvider);
        if (gameState.players.isEmpty) {
          return AppRoutes.setup;
        }
        if (gameState.phase != GamePhase.reveal) {
          return _routeForPhase(gameState.phase);
        }
        return null;
      },
      builder: (BuildContext context, GoRouterState state) {
        return const RevealScreen();
      },
    ),
    GoRoute(
      path: AppRoutes.discussion,
      redirect: (BuildContext context, GoRouterState state) {
        final container = ProviderScope.containerOf(context);
        final gameState = container.read(gameProvider);
        if (gameState.players.isEmpty) {
          return AppRoutes.setup;
        }
        if (gameState.phase != GamePhase.discussion) {
          return _routeForPhase(gameState.phase);
        }
        return null;
      },
      builder: (BuildContext context, GoRouterState state) {
        return const DiscussionScreen();
      },
    ),
    GoRoute(
      path: AppRoutes.voting,
      redirect: (BuildContext context, GoRouterState state) {
        final container = ProviderScope.containerOf(context);
        final gameState = container.read(gameProvider);
        if (gameState.phase != GamePhase.voting) {
          return AppRoutes.discussion;
        }
        return null;
      },
      builder: (BuildContext context, GoRouterState state) {
        return const VotingScreen();
      },
    ),
    GoRoute(
      path: AppRoutes.roundEnd,
      redirect: (BuildContext context, GoRouterState state) {
        final container = ProviderScope.containerOf(context);
        final gameState = container.read(gameProvider);
        if (gameState.players.isEmpty) {
          return AppRoutes.setup;
        }
        if (gameState.phase != GamePhase.ended) {
          return _routeForPhase(gameState.phase);
        }
        return null;
      },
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
  errorBuilder: (BuildContext context, GoRouterState state) {
    return const NotFoundScreen();
  },
);

String? _routeForPhase(GamePhase phase) {
  switch (phase) {
    case GamePhase.reveal:
      return AppRoutes.reveal;
    case GamePhase.discussion:
      return AppRoutes.discussion;
    case GamePhase.voting:
      return AppRoutes.voting;
    case GamePhase.ended:
      return AppRoutes.roundEnd;
  }
}
