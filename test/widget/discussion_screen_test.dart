import 'package:better_imposter/core/router/app_routes.dart';
import 'package:better_imposter/core/theme/app_theme.dart';
import 'package:better_imposter/features/categories/data/categories_repository.dart';
import 'package:better_imposter/features/categories/models/word_entry.dart';
import 'package:better_imposter/features/game/models/game_state.dart';
import 'package:better_imposter/features/game/models/player.dart';
import 'package:better_imposter/features/game/presentation/discussion_screen.dart';
import 'package:better_imposter/features/game/providers/game_provider.dart';
import 'package:better_imposter/features/setup/models/game_config.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'dart:convert';

/// Creates a test repository with configurable word data.
CategoriesRepository _buildRepository({
  Map<String, List<WordEntry>> wordsByCategory = const {},
}) {
  final Set<String> categoryIds = wordsByCategory.keys.toSet();
  return CategoriesRepository(
    categoryIds: categoryIds.toList(growable: false),
    assetLoader: (String assetPath) async {
      final String id = assetPath.split('/').last.replaceAll('.json', '');
      final List<WordEntry>? words = wordsByCategory[id];
      if (words == null) {
        throw StateError('Missing test category: $id');
      }
      return jsonEncode(<String, dynamic>{
        'id': id,
        'displayName': id,
        'words': words
            .map((WordEntry entry) => <String, dynamic>{
                  'word': entry.word,
                  'hints': entry.hints,
                })
            .toList(growable: false),
      });
    },
  );
}

/// Creates a GameState with specified players for testing discussion phase.
GameState _createDiscussionState({
  required List<Player> players,
  required WordEntry secretWord,
  int currentTurnIndex = 0,
  bool timerEnabled = false,
  int timerSeconds = 60,
  int remainingSeconds = 60,
}) {
  return GameState(
    config: GameConfig(
      playerNames: players.map((p) => p.name).toList(),
      selectedCategoryIds: const <String>['test'],
      customWords: const <String>[],
      imposterCount: players.where((p) => p.isImposter).length,
      hintEnabled: true,
      timerEnabled: timerEnabled,
      timerSeconds: timerSeconds,
    ),
    players: players,
    secretWord: secretWord,
    currentPlayerIndex: 0,
    phase: GamePhase.discussion,
    currentTurnIndex: currentTurnIndex,
    remainingSeconds: remainingSeconds,
  );
}

/// Test app wrapper for discussion screen tests.
Widget _buildTestApp({
  required GameState gameState,
}) {
  final repository = _buildRepository(
    wordsByCategory: <String, List<WordEntry>>{
      'test': <WordEntry>[gameState.secretWord],
    },
  );

  return ProviderScope(
    overrides: [
      gameProvider.overrideWith(
        (ref) => GameProvider(
          categoriesRepository: repository,
        )..state = gameState,
      ),
    ],
    child: MaterialApp(
      theme: AppTheme.dark,
      home: const DiscussionScreen(),
    ),
  );
}

/// Test app wrapper with GoRouter for navigation tests.
Widget _buildTestAppWithRouter({
  required GameState gameState,
  String initialLocation = AppRoutes.discussion,
}) {
  final repository = _buildRepository(
    wordsByCategory: <String, List<WordEntry>>{
      'test': <WordEntry>[gameState.secretWord],
    },
  );

  return ProviderScope(
    overrides: [
      gameProvider.overrideWith(
        (ref) => GameProvider(
          categoriesRepository: repository,
        )..state = gameState,
      ),
    ],
    child: MaterialApp.router(
      theme: AppTheme.dark,
      routerConfig: GoRouter(
        initialLocation: initialLocation,
        routes: [
          GoRoute(
            path: AppRoutes.discussion,
            builder: (context, state) => const DiscussionScreen(),
          ),
          GoRoute(
            path: AppRoutes.setup,
            builder: (context, state) => const Scaffold(
              body: Center(
                child: Text('Setup Screen'),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

void main() {
  group('DiscussionScreen — turn display', () {
    testWidgets('shows current turn label with player name',
        (WidgetTester tester) async {
      final gameState = _createDiscussionState(
        players: const [
          Player(
            id: 'p0',
            name: 'Alex',
            isImposter: false,
            assignedWord: WordEntry(word: 'Apple', hints: ['fruit', 'red']),
          ),
          Player(
            id: 'p1',
            name: 'Bob',
            isImposter: true,
            assignedWord: null,
          ),
          Player(
            id: 'p2',
            name: 'Carol',
            isImposter: false,
            assignedWord: WordEntry(word: 'Apple', hints: ['fruit', 'red']),
          ),
        ],
        secretWord: const WordEntry(word: 'Apple', hints: ['fruit', 'red']),
        currentTurnIndex: 0,
      );

      await tester.pumpWidget(_buildTestApp(gameState: gameState));
      await tester.pumpAndSettle();

      // Should show turn label with player name
      expect(find.byKey(const Key('discussion.turnLabel')), findsOneWidget);
      expect(find.textContaining('Turn 1'), findsOneWidget);
      expect(find.textContaining('Alex'), findsOneWidget);
      expect(find.textContaining('goes first'), findsOneWidget);
    });

    testWidgets('shows turn 3 with third player name',
        (WidgetTester tester) async {
      final gameState = _createDiscussionState(
        players: const [
          Player(
            id: 'p0',
            name: 'Alex',
            isImposter: false,
            assignedWord: WordEntry(word: 'Apple', hints: ['fruit', 'red']),
          ),
          Player(
            id: 'p1',
            name: 'Bob',
            isImposter: true,
            assignedWord: null,
          ),
          Player(
            id: 'p2',
            name: 'Carol',
            isImposter: false,
            assignedWord: WordEntry(word: 'Apple', hints: ['fruit', 'red']),
          ),
        ],
        secretWord: const WordEntry(word: 'Apple', hints: ['fruit', 'red']),
        currentTurnIndex: 2,
      );

      await tester.pumpWidget(_buildTestApp(gameState: gameState));
      await tester.pumpAndSettle();

      expect(find.textContaining('Turn 3'), findsOneWidget);
      expect(find.textContaining('Carol'), findsOneWidget);
    });
  });

  group('DiscussionScreen — next turn', () {
    testWidgets('next turn button advances to next player',
        (WidgetTester tester) async {
      final gameState = _createDiscussionState(
        players: const [
          Player(
            id: 'p0',
            name: 'Alex',
            isImposter: false,
            assignedWord: WordEntry(word: 'Apple', hints: ['fruit', 'red']),
          ),
          Player(
            id: 'p1',
            name: 'Bob',
            isImposter: true,
            assignedWord: null,
          ),
        ],
        secretWord: const WordEntry(word: 'Apple', hints: ['fruit', 'red']),
        currentTurnIndex: 0,
      );

      final repository = _buildRepository(
        wordsByCategory: <String, List<WordEntry>>{
          'test': <WordEntry>[gameState.secretWord],
        },
      );

      final container = ProviderContainer(
        overrides: [
          gameProvider.overrideWith(
            (ref) => GameProvider(
              categoriesRepository: repository,
            )..state = gameState,
          ),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.dark,
            home: const DiscussionScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap next turn button
      await tester.tap(find.byKey(const Key('discussion.nextTurn')));
      await tester.pumpAndSettle();

      // Provider state should advance
      final newState = container.read(gameProvider);
      expect(newState.currentTurnIndex, 1);
    });

    testWidgets('next turn wraps to player 0 after last player',
        (WidgetTester tester) async {
      final gameState = _createDiscussionState(
        players: const [
          Player(
            id: 'p0',
            name: 'Alex',
            isImposter: false,
            assignedWord: WordEntry(word: 'Apple', hints: ['fruit', 'red']),
          ),
          Player(
            id: 'p1',
            name: 'Bob',
            isImposter: true,
            assignedWord: null,
          ),
        ],
        secretWord: const WordEntry(word: 'Apple', hints: ['fruit', 'red']),
        currentTurnIndex: 1, // Last player
      );

      final repository = _buildRepository(
        wordsByCategory: <String, List<WordEntry>>{
          'test': <WordEntry>[gameState.secretWord],
        },
      );

      final container = ProviderContainer(
        overrides: [
          gameProvider.overrideWith(
            (ref) => GameProvider(
              categoriesRepository: repository,
            )..state = gameState,
          ),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.dark,
            home: const DiscussionScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap next turn button
      await tester.tap(find.byKey(const Key('discussion.nextTurn')));
      await tester.pumpAndSettle();

      // Should wrap to player 0
      final newState = container.read(gameProvider);
      expect(newState.currentTurnIndex, 0);
    });
  });

  group('DiscussionScreen — timer visibility', () {
    testWidgets('timer visible when enabled in config',
        (WidgetTester tester) async {
      final gameState = _createDiscussionState(
        players: const [
          Player(
            id: 'p0',
            name: 'Alex',
            isImposter: false,
            assignedWord: WordEntry(word: 'Apple', hints: ['fruit', 'red']),
          ),
        ],
        secretWord: const WordEntry(word: 'Apple', hints: ['fruit', 'red']),
        timerEnabled: true,
        timerSeconds: 60,
        remainingSeconds: 60,
      );

      await tester.pumpWidget(_buildTestApp(gameState: gameState));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('discussion.timer')), findsOneWidget);
    });

    testWidgets('timer hidden when disabled in config',
        (WidgetTester tester) async {
      final gameState = _createDiscussionState(
        players: const [
          Player(
            id: 'p0',
            name: 'Alex',
            isImposter: false,
            assignedWord: WordEntry(word: 'Apple', hints: ['fruit', 'red']),
          ),
        ],
        secretWord: const WordEntry(word: 'Apple', hints: ['fruit', 'red']),
        timerEnabled: false,
      );

      await tester.pumpWidget(_buildTestApp(gameState: gameState));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('discussion.timer')), findsNothing);
    });
  });

  group('DiscussionScreen — timer at zero', () {
    testWidgets('shows "Time\'s Up" indicator when timer hits zero',
        (WidgetTester tester) async {
      final gameState = _createDiscussionState(
        players: const [
          Player(
            id: 'p0',
            name: 'Alex',
            isImposter: false,
            assignedWord: WordEntry(word: 'Apple', hints: ['fruit', 'red']),
          ),
        ],
        secretWord: const WordEntry(word: 'Apple', hints: ['fruit', 'red']),
        timerEnabled: true,
        timerSeconds: 60,
        remainingSeconds: 0, // Timer at zero
      );

      await tester.pumpWidget(_buildTestApp(gameState: gameState));
      await tester.pumpAndSettle();

      expect(find.textContaining("Time's Up"), findsOneWidget);
    });

    testWidgets('game does NOT end automatically when timer hits zero',
        (WidgetTester tester) async {
      final gameState = _createDiscussionState(
        players: const [
          Player(
            id: 'p0',
            name: 'Alex',
            isImposter: false,
            assignedWord: WordEntry(word: 'Apple', hints: ['fruit', 'red']),
          ),
        ],
        secretWord: const WordEntry(word: 'Apple', hints: ['fruit', 'red']),
        timerEnabled: true,
        timerSeconds: 60,
        remainingSeconds: 0,
      );

      final repository = _buildRepository(
        wordsByCategory: <String, List<WordEntry>>{
          'test': <WordEntry>[gameState.secretWord],
        },
      );

      final container = ProviderContainer(
        overrides: [
          gameProvider.overrideWith(
            (ref) => GameProvider(
              categoriesRepository: repository,
            )..state = gameState,
          ),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.dark,
            home: const DiscussionScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Pump some extra time to ensure no auto-end happens
      await tester.pump(const Duration(seconds: 5));

      // Game should still be in discussion phase
      final state = container.read(gameProvider);
      expect(state.phase, GamePhase.discussion);
    });
  });

  group('DiscussionScreen — timer pause/resume', () {
    testWidgets('tapping timer toggles pause state in provider',
        (WidgetTester tester) async {
      final gameState = _createDiscussionState(
        players: const [
          Player(
            id: 'p0',
            name: 'Alex',
            isImposter: false,
            assignedWord: WordEntry(word: 'Apple', hints: ['fruit', 'red']),
          ),
        ],
        secretWord: const WordEntry(word: 'Apple', hints: ['fruit', 'red']),
        timerEnabled: true,
        timerSeconds: 60,
        remainingSeconds: 60,
      );

      final repository = _buildRepository(
        wordsByCategory: <String, List<WordEntry>>{
          'test': <WordEntry>[gameState.secretWord],
        },
      );

      final container = ProviderContainer(
        overrides: [
          gameProvider.overrideWith(
            (ref) => GameProvider(
              categoriesRepository: repository,
            )..state = gameState,
          ),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.dark,
            home: const DiscussionScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Initially timer should be running (not paused)
      expect(container.read(gameProvider).isTimerPaused, isFalse);
      expect(find.byKey(const Key('discussion.timer')), findsOneWidget);

      // Tap timer to pause
      await tester.tap(find.byKey(const Key('discussion.timer')));
      await tester.pumpAndSettle();

      // Provider state should now show paused
      expect(container.read(gameProvider).isTimerPaused, isTrue);
      // UI should show pause icon
      expect(find.byIcon(Icons.pause), findsOneWidget);
    });

    testWidgets('tapping paused timer resumes it in provider',
        (WidgetTester tester) async {
      final gameState = _createDiscussionState(
        players: const [
          Player(
            id: 'p0',
            name: 'Alex',
            isImposter: false,
            assignedWord: WordEntry(word: 'Apple', hints: ['fruit', 'red']),
          ),
        ],
        secretWord: const WordEntry(word: 'Apple', hints: ['fruit', 'red']),
        timerEnabled: true,
        timerSeconds: 60,
        remainingSeconds: 60,
      );

      final repository = _buildRepository(
        wordsByCategory: <String, List<WordEntry>>{
          'test': <WordEntry>[gameState.secretWord],
        },
      );

      final container = ProviderContainer(
        overrides: [
          gameProvider.overrideWith(
            (ref) => GameProvider(
              categoriesRepository: repository,
            )..state = gameState,
          ),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.dark,
            home: const DiscussionScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap to pause
      await tester.tap(find.byKey(const Key('discussion.timer')));
      await tester.pumpAndSettle();
      expect(container.read(gameProvider).isTimerPaused, isTrue);

      // Tap again to resume
      await tester.tap(find.byKey(const Key('discussion.timer')));
      await tester.pumpAndSettle();

      // Provider state should show resumed
      expect(container.read(gameProvider).isTimerPaused, isFalse);
      // UI should show play icon (resumed)
      expect(find.byIcon(Icons.play_arrow), findsOneWidget);
    });
  });

  group('DiscussionScreen — reveal word', () {
    testWidgets('reveal word button exists but does not show word immediately',
        (WidgetTester tester) async {
      final gameState = _createDiscussionState(
        players: const [
          Player(
            id: 'p0',
            name: 'Alex',
            isImposter: false,
            assignedWord: WordEntry(word: 'Apple', hints: ['fruit', 'red']),
          ),
        ],
        secretWord: const WordEntry(word: 'Apple', hints: ['fruit', 'red']),
      );

      await tester.pumpWidget(_buildTestApp(gameState: gameState));
      await tester.pumpAndSettle();

      // Reveal word button should exist
      expect(find.byKey(const Key('discussion.revealWord')), findsOneWidget);

      // Secret word should NOT be visible yet
      expect(find.text('Apple'), findsNothing);
    });

    testWidgets('reveal word requires confirmation dialog',
        (WidgetTester tester) async {
      final gameState = _createDiscussionState(
        players: const [
          Player(
            id: 'p0',
            name: 'Alex',
            isImposter: false,
            assignedWord: WordEntry(word: 'Apple', hints: ['fruit', 'red']),
          ),
        ],
        secretWord: const WordEntry(word: 'Apple', hints: ['fruit', 'red']),
      );

      await tester.pumpWidget(_buildTestApp(gameState: gameState));
      await tester.pumpAndSettle();

      // Tap reveal word button
      await tester.tap(find.byKey(const Key('discussion.revealWord')));
      await tester.pumpAndSettle();

      // Confirmation dialog should appear
      expect(find.text('Reveal Secret Word?'), findsOneWidget);
    });

    testWidgets('canceling reveal dialog does not show word',
        (WidgetTester tester) async {
      final gameState = _createDiscussionState(
        players: const [
          Player(
            id: 'p0',
            name: 'Alex',
            isImposter: false,
            assignedWord: WordEntry(word: 'Apple', hints: ['fruit', 'red']),
          ),
        ],
        secretWord: const WordEntry(word: 'Apple', hints: ['fruit', 'red']),
      );

      await tester.pumpWidget(_buildTestApp(gameState: gameState));
      await tester.pumpAndSettle();

      // Tap reveal word button
      await tester.tap(find.byKey(const Key('discussion.revealWord')));
      await tester.pumpAndSettle();

      // Cancel the dialog
      await tester.tap(find.byKey(const Key('discussion.revealCancel')));
      await tester.pumpAndSettle();

      // Secret word should still not be visible
      expect(find.text('Apple'), findsNothing);
    });

    testWidgets('confirming reveal dialog shows secret word',
        (WidgetTester tester) async {
      final gameState = _createDiscussionState(
        players: const [
          Player(
            id: 'p0',
            name: 'Alex',
            isImposter: false,
            assignedWord: WordEntry(word: 'Apple', hints: ['fruit', 'red']),
          ),
        ],
        secretWord: const WordEntry(word: 'Apple', hints: ['fruit', 'red']),
      );

      await tester.pumpWidget(_buildTestApp(gameState: gameState));
      await tester.pumpAndSettle();

      // Tap reveal word button
      await tester.tap(find.byKey(const Key('discussion.revealWord')));
      await tester.pumpAndSettle();

      // Confirm the reveal
      await tester.tap(find.byKey(const Key('discussion.revealConfirm')));
      await tester.pumpAndSettle();

      // Secret word should now be visible
      expect(find.text('Apple'), findsOneWidget);
    });
  });

  group('DiscussionScreen — start voting', () {
    testWidgets(
        'start voting button exists and triggers phase transition and navigation',
        (WidgetTester tester) async {
      final gameState = _createDiscussionState(
        players: const [
          Player(
            id: 'p0',
            name: 'Alex',
            isImposter: false,
            assignedWord: WordEntry(word: 'Apple', hints: ['fruit', 'red']),
          ),
          Player(
            id: 'p1',
            name: 'Bob',
            isImposter: true,
            assignedWord: null,
          ),
        ],
        secretWord: const WordEntry(word: 'Apple', hints: ['fruit', 'red']),
      );

      final repository = _buildRepository(
        wordsByCategory: <String, List<WordEntry>>{
          'test': <WordEntry>[gameState.secretWord],
        },
      );

      final container = ProviderContainer(
        overrides: [
          gameProvider.overrideWith(
            (ref) => GameProvider(
              categoriesRepository: repository,
            )..state = gameState,
          ),
        ],
      );
      addTearDown(container.dispose);

      // Keep provider alive during navigation to prevent autoDispose
      final subscription = container.listen(gameProvider, (_, __) {});
      addTearDown(subscription.close);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(
            theme: AppTheme.dark,
            routerConfig: GoRouter(
              initialLocation: AppRoutes.discussion,
              routes: [
                GoRoute(
                  path: AppRoutes.discussion,
                  builder: (context, state) => const DiscussionScreen(),
                ),
                GoRoute(
                  path: AppRoutes.voting,
                  builder: (context, state) => const Scaffold(
                    body: Center(
                      child: Text('Voting Screen'),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Start voting button should exist
      expect(find.byKey(const Key('discussion.startVoting')), findsOneWidget);
      expect(find.text('Start Voting'), findsOneWidget);

      // Tap start voting button
      await tester.tap(find.byKey(const Key('discussion.startVoting')));
      await tester.pumpAndSettle();

      // Provider state should transition to voting phase
      final newState = container.read(gameProvider);
      expect(newState.phase, GamePhase.voting);

      // Should navigate to voting screen
      expect(find.text('Voting Screen'), findsOneWidget);
    });
  });

  group('DiscussionScreen — confirm quit behavior', () {
    testWidgets('back button shows confirm quit dialog',
        (WidgetTester tester) async {
      final gameState = _createDiscussionState(
        players: const [
          Player(
            id: 'p0',
            name: 'Alex',
            isImposter: false,
            assignedWord: WordEntry(word: 'Apple', hints: ['fruit', 'red']),
          ),
        ],
        secretWord: const WordEntry(word: 'Apple', hints: ['fruit', 'red']),
      );

      await tester.pumpWidget(_buildTestApp(gameState: gameState));
      await tester.pumpAndSettle();

      // Trigger back navigation via pop scope
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      // Should show quit dialog
      expect(find.text('Quit Game?'), findsOneWidget);
    });

    testWidgets('cancel stays on discussion screen',
        (WidgetTester tester) async {
      final gameState = _createDiscussionState(
        players: const [
          Player(
            id: 'p0',
            name: 'Alex',
            isImposter: false,
            assignedWord: WordEntry(word: 'Apple', hints: ['fruit', 'red']),
          ),
        ],
        secretWord: const WordEntry(word: 'Apple', hints: ['fruit', 'red']),
      );

      await tester.pumpWidget(_buildTestApp(gameState: gameState));
      await tester.pumpAndSettle();

      // Trigger back
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      // Tap cancel
      await tester.tap(find.byKey(const Key('confirmQuit.cancel')));
      await tester.pumpAndSettle();

      // Should still be on discussion screen
      expect(find.byKey(const Key('discussion.title')), findsOneWidget);
    });

    testWidgets('confirm quit navigates to setup', (WidgetTester tester) async {
      final gameState = _createDiscussionState(
        players: const [
          Player(
            id: 'p0',
            name: 'Alex',
            isImposter: false,
            assignedWord: WordEntry(word: 'Apple', hints: ['fruit', 'red']),
          ),
        ],
        secretWord: const WordEntry(word: 'Apple', hints: ['fruit', 'red']),
      );

      await tester.pumpWidget(_buildTestAppWithRouter(gameState: gameState));
      await tester.pumpAndSettle();

      // Trigger back
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      // Confirm quit
      await tester.tap(find.byKey(const Key('confirmQuit.quit')));
      await tester.pumpAndSettle();

      // Should be on setup screen
      expect(find.text('Setup Screen'), findsOneWidget);
    });
  });
}
