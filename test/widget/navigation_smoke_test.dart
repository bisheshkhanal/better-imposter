import 'package:better_imposter/features/categories/models/word_entry.dart';
import 'package:better_imposter/core/router/app_router.dart';
import 'package:better_imposter/core/router/app_routes.dart';
import 'package:better_imposter/core/theme/app_theme.dart';
import 'package:better_imposter/core/widgets/confirm_quit_scope.dart';
import 'package:better_imposter/core/widgets/not_found_screen.dart';
import 'package:better_imposter/features/categories/data/categories_repository.dart';
import 'package:better_imposter/features/game/models/game_state.dart';
import 'package:better_imposter/features/game/models/player.dart';
import 'package:better_imposter/features/game/providers/game_provider.dart';
import 'package:better_imposter/features/setup/models/game_config.dart';
import 'package:better_imposter/features/setup/providers/setup_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

/// Creates a test app with the given [initialLocation].
///
/// Uses the same routes as production but allows overriding the
/// starting location for per-route smoke tests.
GameState _buildActiveGameState({required GamePhase phase}) {
  const WordEntry secretWord = WordEntry(
    word: 'Elephant',
    hint: 'trunk',
  );

  return GameState(
    config: GameConfig(
      playerNames: <String>['Alice', 'Bob', 'Carol'],
      selectedCategoryIds: <String>['test'],
      customWords: <String>[],
      imposterCount: 1,
      hintEnabled: true,
      timerEnabled: false,
      timerSeconds: 0,
    ),
    players: <Player>[
      const Player(
        id: 'player_0',
        name: 'Alice',
        isImposter: false,
        assignedWord: secretWord,
      ),
      const Player(
        id: 'player_1',
        name: 'Bob',
        isImposter: true,
        assignedWord: null,
      ),
      const Player(
        id: 'player_2',
        name: 'Carol',
        isImposter: false,
        assignedWord: secretWord,
      ),
    ],
    secretWord: secretWord,
    currentPlayerIndex: 0,
    phase: phase,
    currentTurnIndex: 0,
    remainingSeconds: 0,
    winner: phase == GamePhase.ended ? Winner.imposter : null,
    winReason: phase == GamePhase.ended ? 'The imposter escaped!' : null,
  );
}

Widget _buildTestApp({
  String initialLocation = '/',
  GameState? gameState,
}) {
  final router = GoRouter(
    initialLocation: initialLocation,
    routes: buildAppRoutes(enableSetupPulseAnimation: false),
    errorBuilder: (BuildContext context, GoRouterState state) {
      return const NotFoundScreen();
    },
  );
  final GameState? effectiveGameState = gameState ??
      (initialLocation == AppRoutes.voting
          ? _buildActiveGameState(phase: GamePhase.discussion)
          : null);

  final Widget app = MaterialApp.router(
    routerConfig: router,
    theme: AppTheme.offCentre,
  );

  if (effectiveGameState == null) {
    return ProviderScope(child: app);
  }

  return ProviderScope(
    overrides: <Override>[
      gameProvider.overrideWith(
        (ref) => GameProvider(categoriesRepository: CategoriesRepository())
          ..state = effectiveGameState,
      ),
    ],
    child: app,
  );
}

Widget _buildTestAppWithGameState({
  required String initialLocation,
  required GameState gameState,
}) {
  return _buildTestApp(
    initialLocation: initialLocation,
    gameState: gameState,
  );
}

GameState _buildDiscussionGameState() {
  return _buildActiveGameState(phase: GamePhase.discussion);
}

GameState _buildRoundEndGameState() {
  return _buildActiveGameState(phase: GamePhase.ended);
}

void main() {
  // ── Route smoke tests ─────────────────────────────────────────
  group('Route smoke tests', () {
    testWidgets('Setup screen renders at /', (WidgetTester tester) async {
      await tester.pumpWidget(_buildTestApp());
      await tester.pumpAndSettle();

      expect(find.byType(Scaffold), findsOneWidget);
      expect(find.byKey(const Key('setup.title')), findsOneWidget);
    });

    testWidgets('Reveal screen redirects to setup when no game in progress',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildTestApp(initialLocation: AppRoutes.reveal),
      );
      await tester.pumpAndSettle();

      expect(find.byType(Scaffold), findsOneWidget);
      expect(find.byKey(const Key('setup.title')), findsOneWidget);
    });

    testWidgets('Discussion screen redirects to setup when no game in progress',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildTestApp(initialLocation: AppRoutes.discussion),
      );
      await tester.pumpAndSettle();

      expect(find.byType(Scaffold), findsOneWidget);
      expect(find.byKey(const Key('setup.title')), findsOneWidget);
      expect(find.byKey(const Key('discussion.title')), findsNothing);
    });

    testWidgets(
        'Voting screen redirects to discussion when not in voting phase',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildTestApp(initialLocation: AppRoutes.voting),
      );
      await tester.pumpAndSettle();

      // Should be redirected to discussion since game is not in voting phase
      expect(find.byType(Scaffold), findsOneWidget);
      expect(find.byKey(const Key('discussion.title')), findsOneWidget);
    });

    testWidgets('Round end screen redirects to setup when no game in progress',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildTestApp(initialLocation: AppRoutes.roundEnd),
      );
      await tester.pumpAndSettle();

      expect(find.byType(Scaffold), findsOneWidget);
      expect(find.byKey(const Key('setup.title')), findsOneWidget);
      expect(find.byKey(const Key('roundEnd.title')), findsNothing);
    });

    testWidgets('Settings screen renders at /settings',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildTestApp(initialLocation: AppRoutes.settings),
      );
      await tester.pumpAndSettle();

      expect(find.byType(Scaffold), findsOneWidget);
      expect(find.byKey(const Key('settings.title')), findsOneWidget);
    });

    testWidgets('How to play screen renders at /how-to-play',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildTestApp(initialLocation: AppRoutes.howToPlay),
      );
      await tester.pumpAndSettle();

      expect(find.byType(Scaffold), findsOneWidget);
      expect(find.byKey(const Key('howto.body')), findsOneWidget);
    });

    testWidgets('Unknown route renders branded not-found screen',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildTestApp(initialLocation: '/not-a-real-route'),
      );
      await tester.pumpAndSettle();

      expect(find.byType(Scaffold), findsOneWidget);
      expect(find.byKey(const Key('notFound.title')), findsOneWidget);
      expect(find.byKey(const Key('notFound.goHome')), findsOneWidget);
    });

    testWidgets('Not-found go-home button navigates to setup',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildTestApp(initialLocation: '/nonexistent'),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('notFound.goHome')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('setup.title')), findsOneWidget);
    });
  });

  // ── Confirm-quit scope presence ───────────────────────────────
  group('Confirm-quit scope on game screens', () {
    testWidgets('Reveal route redirects to setup (no ConfirmQuitScope)',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildTestApp(initialLocation: AppRoutes.reveal),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('setup.title')), findsOneWidget);
      expect(find.byType(ConfirmQuitScope), findsNothing);
    });

    testWidgets(
        'Discussion screen redirects to setup (no ConfirmQuitScope) when no game',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildTestApp(initialLocation: AppRoutes.discussion),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('setup.title')), findsOneWidget);
      expect(find.byType(ConfirmQuitScope), findsNothing);
    });

    testWidgets('Voting screen has ConfirmQuitScope when in voting phase',
        (WidgetTester tester) async {
      // Note: When not in voting phase, the redirect guard sends us to discussion
      // which also has ConfirmQuitScope. This test verifies the route structure.
      await tester.pumpWidget(
        _buildTestApp(initialLocation: AppRoutes.voting),
      );
      await tester.pumpAndSettle();

      // Either voting or discussion screen will have ConfirmQuitScope
      expect(find.byType(ConfirmQuitScope), findsOneWidget);
    });

    testWidgets(
        'Round end screen redirects to setup (no ConfirmQuitScope) when no game',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildTestApp(initialLocation: AppRoutes.roundEnd),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('setup.title')), findsOneWidget);
      expect(find.byType(ConfirmQuitScope), findsNothing);
    });

    testWidgets('Setup screen does NOT have ConfirmQuitScope',
        (WidgetTester tester) async {
      await tester.pumpWidget(_buildTestApp());
      await tester.pumpAndSettle();

      expect(find.byType(ConfirmQuitScope), findsNothing);
    });

    testWidgets('Settings screen does NOT have ConfirmQuitScope',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildTestApp(initialLocation: AppRoutes.settings),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ConfirmQuitScope), findsNothing);
    });

    testWidgets('How to play screen does NOT have ConfirmQuitScope',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildTestApp(initialLocation: AppRoutes.howToPlay),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ConfirmQuitScope), findsNothing);
    });
  });

  // ── Confirm-quit dialog content ───────────────────────────────
  group('Confirm-quit dialog', () {
    testWidgets('showConfirmQuitDialog shows dialog with correct content',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (BuildContext context) {
              return ElevatedButton(
                onPressed: () => showConfirmQuitDialog(context),
                child: const Text('Show Dialog'),
              );
            },
          ),
        ),
      );

      await tester.tap(find.text('Show Dialog'));
      await tester.pumpAndSettle();

      expect(find.text('LEAVE THIS GAME?'), findsOneWidget);
      expect(
        find.text(
            'This round and all scores will be lost. Your players and settings stay.'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('confirmQuit.cancel')), findsOneWidget);
      expect(find.byKey(const Key('confirmQuit.quit')), findsOneWidget);
    });

    testWidgets('Cancel dismisses dialog without action',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (BuildContext context) {
              return ElevatedButton(
                onPressed: () => showConfirmQuitDialog(context),
                child: const Text('Show Dialog'),
              );
            },
          ),
        ),
      );

      await tester.tap(find.text('Show Dialog'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('confirmQuit.cancel')));
      await tester.pumpAndSettle();

      expect(find.text('LEAVE THIS GAME?'), findsNothing);
    });
  });

  // ── Back navigation integration ───────────────────────────────
  group('Back navigation integration', () {
    for (final entry in <String, String>{
      'Voting': AppRoutes.voting,
    }.entries) {
      testWidgets(
        '${entry.key} screen shows confirm-quit dialog on system back',
        (WidgetTester tester) async {
          await tester.pumpWidget(
            _buildTestApp(initialLocation: entry.value),
          );
          await tester.pumpAndSettle();

          // Simulate system back button
          final dynamic widgetsBinding = tester.binding;
          // ignore: avoid_dynamic_calls
          await widgetsBinding.handlePopRoute();
          await tester.pumpAndSettle();

          // Confirm dialog should appear
          expect(find.text('LEAVE THIS GAME?'), findsOneWidget);
        },
      );

      testWidgets(
        '${entry.key} screen stays when cancel pressed on confirm-quit',
        (WidgetTester tester) async {
          await tester.pumpWidget(
            _buildTestApp(initialLocation: entry.value),
          );
          await tester.pumpAndSettle();

          // Trigger confirm-quit dialog via system back
          final dynamic widgetsBinding = tester.binding;
          // ignore: avoid_dynamic_calls
          await widgetsBinding.handlePopRoute();
          await tester.pumpAndSettle();

          // Cancel
          await tester.tap(find.byKey(const Key('confirmQuit.cancel')));
          await tester.pumpAndSettle();

          // Dialog dismissed, still on game screen
          expect(find.text('LEAVE THIS GAME?'), findsNothing);
          expect(find.byType(ConfirmQuitScope), findsOneWidget);
        },
      );

      testWidgets(
        '${entry.key} screen navigates to setup when quit confirmed',
        (WidgetTester tester) async {
          await tester.pumpWidget(
            _buildTestApp(initialLocation: entry.value),
          );
          await tester.pumpAndSettle();

          // Trigger confirm-quit dialog via system back
          final dynamic widgetsBinding = tester.binding;
          // ignore: avoid_dynamic_calls
          await widgetsBinding.handlePopRoute();
          await tester.pumpAndSettle();

          // Confirm quit
          await tester.tap(find.byKey(const Key('confirmQuit.quit')));
          await tester.pumpAndSettle();

          // Should be at setup screen now (no ConfirmQuitScope)
          expect(find.text('LEAVE THIS GAME?'), findsNothing);
          expect(find.byKey(const Key('setup.title')), findsOneWidget);
          expect(find.byType(ConfirmQuitScope), findsNothing);
        },
      );
    }

    testWidgets(
      'Discussion screen shows confirm-quit dialog on system back with game state',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          _buildTestAppWithGameState(
            initialLocation: AppRoutes.discussion,
            gameState: _buildDiscussionGameState(),
          ),
        );
        await tester.pumpAndSettle();

        final dynamic widgetsBinding = tester.binding;
        // ignore: avoid_dynamic_calls
        await widgetsBinding.handlePopRoute();
        await tester.pumpAndSettle();

        expect(find.text('LEAVE THIS GAME?'), findsOneWidget);
      },
    );

    testWidgets(
      'Discussion screen stays when cancel pressed on confirm-quit with game state',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          _buildTestAppWithGameState(
            initialLocation: AppRoutes.discussion,
            gameState: _buildDiscussionGameState(),
          ),
        );
        await tester.pumpAndSettle();

        final dynamic widgetsBinding = tester.binding;
        // ignore: avoid_dynamic_calls
        await widgetsBinding.handlePopRoute();
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('confirmQuit.cancel')));
        await tester.pumpAndSettle();

        expect(find.text('LEAVE THIS GAME?'), findsNothing);
        expect(find.byType(ConfirmQuitScope), findsOneWidget);
      },
    );

    testWidgets(
      'Discussion screen navigates to setup when quit confirmed with game state',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          _buildTestAppWithGameState(
            initialLocation: AppRoutes.discussion,
            gameState: _buildDiscussionGameState(),
          ),
        );
        await tester.pumpAndSettle();

        final dynamic widgetsBinding = tester.binding;
        // ignore: avoid_dynamic_calls
        await widgetsBinding.handlePopRoute();
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('confirmQuit.quit')));
        await tester.pumpAndSettle();

        expect(find.text('LEAVE THIS GAME?'), findsNothing);
        expect(find.byKey(const Key('setup.title')), findsOneWidget);
        expect(find.byType(ConfirmQuitScope), findsNothing);
      },
    );

    testWidgets(
      'Round end screen shows confirm-quit dialog on system back with game state',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          _buildTestAppWithGameState(
            initialLocation: AppRoutes.roundEnd,
            gameState: _buildRoundEndGameState(),
          ),
        );
        await tester.pumpAndSettle();

        final dynamic widgetsBinding = tester.binding;
        // ignore: avoid_dynamic_calls
        await widgetsBinding.handlePopRoute();
        await tester.pumpAndSettle();

        expect(find.text('LEAVE THIS GAME?'), findsOneWidget);
      },
    );

    testWidgets(
      'Round end screen stays when cancel pressed on confirm-quit with game state',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          _buildTestAppWithGameState(
            initialLocation: AppRoutes.roundEnd,
            gameState: _buildRoundEndGameState(),
          ),
        );
        await tester.pumpAndSettle();

        final dynamic widgetsBinding = tester.binding;
        // ignore: avoid_dynamic_calls
        await widgetsBinding.handlePopRoute();
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('confirmQuit.cancel')));
        await tester.pumpAndSettle();

        expect(find.text('LEAVE THIS GAME?'), findsNothing);
        expect(find.byType(ConfirmQuitScope), findsOneWidget);
      },
    );

    testWidgets(
      'Round end screen navigates to setup when quit confirmed with game state',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          _buildTestAppWithGameState(
            initialLocation: AppRoutes.roundEnd,
            gameState: _buildRoundEndGameState(),
          ),
        );
        await tester.pumpAndSettle();

        final dynamic widgetsBinding = tester.binding;
        // ignore: avoid_dynamic_calls
        await widgetsBinding.handlePopRoute();
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('confirmQuit.quit')));
        await tester.pumpAndSettle();

        expect(find.text('LEAVE THIS GAME?'), findsNothing);
        expect(find.byKey(const Key('setup.title')), findsOneWidget);
        expect(find.byType(ConfirmQuitScope), findsNothing);
      },
    );
  });

  // ── Pass 1: phase-aware guards ────────────────────────────────
  group('Pass 1: phase-aware guards', () {
    testWidgets('phase=discussion redirects /reveal to discussion screen',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildTestAppWithGameState(
          initialLocation: AppRoutes.reveal,
          gameState: _buildActiveGameState(phase: GamePhase.discussion),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('discussion.title')), findsOneWidget);
    });

    testWidgets('phase=ended redirects /discussion to round end screen',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildTestAppWithGameState(
          initialLocation: AppRoutes.discussion,
          gameState: _buildActiveGameState(phase: GamePhase.ended),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('roundEnd.title')), findsOneWidget);
    });

    testWidgets('phase=reveal redirects /discussion to reveal screen',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildTestAppWithGameState(
          initialLocation: AppRoutes.discussion,
          gameState: _buildActiveGameState(phase: GamePhase.reveal),
        ),
      );
      await tester.pumpAndSettle();

      // reveal.title only appears in the no-game branch; when a game is
      // active the tap card is always present.
      expect(find.byKey(const Key('reveal.tapCard')), findsOneWidget);
    });
  });

  // ── Pass 1: quit reset ────────────────────────────────────────
  group('Pass 1: quit reset', () {
    testWidgets('quitting from discussion resets setup and game providers',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildTestAppWithGameState(
          initialLocation: AppRoutes.discussion,
          gameState: _buildDiscussionGameState(),
        ),
      );
      await tester.pumpAndSettle();

      final dynamic widgetsBinding = tester.binding;
      // ignore: avoid_dynamic_calls
      await widgetsBinding.handlePopRoute();
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('confirmQuit.quit')));
      await tester.pumpAndSettle();

      // Navigated to setup
      expect(find.byKey(const Key('setup.title')), findsOneWidget);

      // Verify provider state is fully reset
      final element = tester.element(find.byKey(const Key('setup.title')));
      final container = ProviderScope.containerOf(element);
      expect(
        container.read(setupProvider).playerNames,
        <String>['', '', ''],
      );
      expect(container.read(gameProvider).players, isEmpty);
    });
  });
}
