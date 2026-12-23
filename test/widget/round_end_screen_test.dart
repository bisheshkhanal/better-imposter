import 'package:better_imposter/core/router/app_routes.dart';
import 'package:better_imposter/core/theme/app_theme.dart';
import 'package:better_imposter/features/categories/data/categories_repository.dart';
import 'package:better_imposter/features/categories/models/word_entry.dart';
import 'package:better_imposter/features/game/models/game_state.dart';
import 'package:better_imposter/features/game/models/player.dart';
import 'package:better_imposter/features/game/presentation/round_end_screen.dart';
import 'package:better_imposter/features/game/providers/game_provider.dart';
import 'package:better_imposter/features/setup/models/game_config.dart';
import 'package:better_imposter/features/setup/providers/setup_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'dart:async';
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
                  'hint': entry.hint,
                })
            .toList(growable: false),
      });
    },
  );
}

/// Creates a GameState for testing round end phase.
GameState _createEndedState({
  required List<Player> players,
  required WordEntry secretWord,
  required Winner winner,
  String? winReason,
  String? imposterGuess,
}) {
  return GameState(
    config: GameConfig(
      playerNames: players.map((p) => p.name).toList(),
      selectedCategoryIds: const <String>['test'],
      customWords: const <String>[],
      imposterCount: players.where((p) => p.isImposter).length,
      hintEnabled: true,
      timerEnabled: false,
      timerSeconds: 60,
    ),
    players: players,
    secretWord: secretWord,
    currentPlayerIndex: 0,
    phase: GamePhase.ended,
    currentTurnIndex: 0,
    remainingSeconds: 0,
    winner: winner,
    winReason: winReason,
    imposterGuess: imposterGuess,
  );
}

/// Test app wrapper with GoRouter for navigation tests.
Widget _buildTestAppWithRouter({
  required GameState gameState,
  String initialLocation = AppRoutes.roundEnd,
}) {
  final repository = _buildRepository(
    wordsByCategory: <String, List<WordEntry>>{
      'test': <WordEntry>[
        gameState.secretWord,
        const WordEntry(word: 'Banana', hint: 'Yellow'),
      ],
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
      theme: AppTheme.offCentre,
      routerConfig: GoRouter(
        initialLocation: initialLocation,
        routes: [
          GoRoute(
            path: AppRoutes.roundEnd,
            builder: (context, state) => const RoundEndScreen(),
          ),
          GoRoute(
            path: AppRoutes.reveal,
            builder: (context, state) => const Scaffold(
              body: Center(
                child: Text('Reveal Screen'),
              ),
            ),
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

// ── Spy classes for Pass 2 restart-method tests ─────────────────

class _SpyGameProvider extends GameProvider {
  _SpyGameProvider({
    required super.categoriesRepository,
    this.restartSameConfigCompleter,
    this.restartSameConfigError,
  });

  int restartSameConfigCalls = 0;
  int restartSamePlayersCalls = 0;
  int restartFullCalls = 0;
  final Completer<void>? restartSameConfigCompleter;
  final Object? restartSameConfigError;

  @override
  Future<void> restartSameConfig() async {
    restartSameConfigCalls++;
    if (restartSameConfigError != null) {
      throw restartSameConfigError!;
    }
    if (restartSameConfigCompleter != null) {
      await restartSameConfigCompleter!.future;
    }
  }

  @override
  void restartSamePlayers() {
    restartSamePlayersCalls++;
  }

  @override
  void restartFull() {
    restartFullCalls++;
  }
}

class _SpySetupNotifier extends SetupNotifier {
  int resetForNewGameCalls = 0;
  List<String>? lastResetForSamePlayersArg;

  @override
  void resetForNewGame() {
    resetForNewGameCalls++;
    super.resetForNewGame();
  }

  @override
  void resetForSamePlayers(List<String> playerNames) {
    lastResetForSamePlayersArg = List<String>.from(playerNames);
    super.resetForSamePlayers(playerNames);
  }
}

/// Test app builder that injects spy notifier instances via overrides.
Widget _buildSpyTestApp({
  required _SpyGameProvider spyGame,
  required _SpySetupNotifier spySetup,
}) {
  return ProviderScope(
    overrides: <Override>[
      gameProvider.overrideWith((ref) => spyGame),
      setupProvider.overrideWith((ref) => spySetup),
    ],
    child: MaterialApp.router(
      theme: AppTheme.offCentre,
      routerConfig: GoRouter(
        initialLocation: AppRoutes.roundEnd,
        routes: [
          GoRoute(
            path: AppRoutes.roundEnd,
            builder: (context, state) => const RoundEndScreen(),
          ),
          GoRoute(
            path: AppRoutes.reveal,
            builder: (context, state) => const Scaffold(
              body: Center(
                child: Text('Reveal Screen'),
              ),
            ),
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
  group('RoundEndScreen — UI rendering', () {
    testWidgets('shows ranked scoreboard rows and round number',
        (WidgetTester tester) async {
      final state = _createEndedState(
        players: const [
          Player(
              id: 'p0',
              name: 'Alice',
              isImposter: false,
              assignedWord: WordEntry(word: 'Apple', hint: '')),
          Player(id: 'p1', name: 'Bob', isImposter: true, assignedWord: null),
          Player(
              id: 'p2',
              name: 'Charlie',
              isImposter: false,
              assignedWord: WordEntry(word: 'Apple', hint: '')),
        ],
        secretWord: const WordEntry(word: 'Apple', hint: ''),
        winner: Winner.imposter,
      ).copyWith(
        roundsPlayed: 3,
        sessionScores: <String, int>{'Alice': 1, 'Bob': 4, 'Charlie': 2},
      );

      await tester.pumpWidget(_buildTestAppWithRouter(gameState: state));

      expect(find.byKey(const Key('roundEnd.scoreboard')), findsOneWidget);
      expect(find.text('SCORES AFTER ROUND 3'), findsOneWidget);
      expect(find.byKey(const Key('roundEnd.score.0')), findsOneWidget);
      expect(find.byKey(const Key('roundEnd.score.2')), findsOneWidget);
      expect(
          find.descendant(
            of: find.byKey(const Key('roundEnd.score.0')),
            matching: find.text('Bob'),
          ),
          findsOneWidget);
    });

    testWidgets('shows crew win correctly', (WidgetTester tester) async {
      final gameState = _createEndedState(
        players: const [
          Player(
              id: 'p0',
              name: 'Alex',
              isImposter: false,
              assignedWord: WordEntry(word: 'Apple', hint: 'Red')),
          Player(id: 'p1', name: 'Bob', isImposter: true, assignedWord: null),
          Player(
              id: 'p2',
              name: 'Carol',
              isImposter: false,
              assignedWord: WordEntry(word: 'Apple', hint: 'Red')),
        ],
        secretWord: const WordEntry(word: 'Apple', hint: 'Red'),
        winner: Winner.crew,
        winReason: 'Crew identified the imposter!',
        imposterGuess: 'wrong', // Prevent modal from showing
      );

      await tester.pumpWidget(_buildTestAppWithRouter(gameState: gameState));
      await tester.pumpAndSettle();

      expect(find.text('CREW WINS!'), findsOneWidget);
      expect(find.text('Crew identified the imposter!'), findsOneWidget);
      expect(find.text('APPLE'), findsOneWidget);
      expect(find.text('BOB'), findsOneWidget);
      expect(find.text('The imposter'), findsOneWidget);
    });

    testWidgets('shows imposter win correctly', (WidgetTester tester) async {
      final gameState = _createEndedState(
        players: const [
          Player(
              id: 'p0',
              name: 'Alex',
              isImposter: false,
              assignedWord: WordEntry(word: 'Apple', hint: 'Red')),
          Player(id: 'p1', name: 'Bob', isImposter: true, assignedWord: null),
          Player(
              id: 'p2',
              name: 'Carol',
              isImposter: false,
              assignedWord: WordEntry(word: 'Apple', hint: 'Red')),
        ],
        secretWord: const WordEntry(word: 'Apple', hint: 'Red'),
        winner: Winner.imposter,
        winReason: 'Imposter escaped detection!',
      );

      await tester.pumpWidget(_buildTestAppWithRouter(gameState: gameState));
      await tester.pumpAndSettle();

      expect(find.text('IMPOSTER WINS!'), findsOneWidget);
      expect(find.text('Imposter escaped detection!'), findsOneWidget);
      expect(find.text('APPLE'), findsOneWidget);
      expect(find.text('BOB'), findsOneWidget);
      expect(find.text('The imposter'), findsOneWidget);
    });

    testWidgets('shows multiple imposters correctly',
        (WidgetTester tester) async {
      final gameState = _createEndedState(
        players: const [
          Player(
              id: 'p0',
              name: 'Alex',
              isImposter: false,
              assignedWord: WordEntry(word: 'Apple', hint: 'Red')),
          Player(id: 'p1', name: 'Bob', isImposter: true, assignedWord: null),
          Player(id: 'p2', name: 'Carol', isImposter: true, assignedWord: null),
          Player(
              id: 'p3',
              name: 'Dave',
              isImposter: false,
              assignedWord: WordEntry(word: 'Apple', hint: 'Red')),
        ],
        secretWord: const WordEntry(word: 'Apple', hint: 'Red'),
        winner: Winner.crew,
      );

      await tester.pumpWidget(_buildTestAppWithRouter(gameState: gameState));
      await tester.pumpAndSettle();

      expect(find.text('The imposters'), findsOneWidget);
      expect(find.text('BOB, CAROL'), findsOneWidget);
    });

    testWidgets('shows imposter guess as correct if it matches secret word',
        (WidgetTester tester) async {
      final gameState = _createEndedState(
        players: const [
          Player(
              id: 'p0',
              name: 'Alex',
              isImposter: false,
              assignedWord: WordEntry(word: 'Apple', hint: 'Red')),
          Player(id: 'p1', name: 'Bob', isImposter: true, assignedWord: null),
          Player(
              id: 'p2',
              name: 'Carol',
              isImposter: false,
              assignedWord: WordEntry(word: 'Apple', hint: 'Red')),
        ],
        secretWord: const WordEntry(word: 'Apple', hint: 'Red'),
        winner: Winner.imposter,
        winReason: 'Imposter guessed the word!',
        imposterGuess: 'apple',
      );

      await tester.pumpWidget(_buildTestAppWithRouter(gameState: gameState));
      await tester.pumpAndSettle();

      expect(find.text('The imposter’s guess'), findsOneWidget);
      expect(find.text('apple (Correct)'), findsOneWidget);
    });

    testWidgets(
        'shows imposter guess as incorrect if it does not match secret word',
        (WidgetTester tester) async {
      final gameState = _createEndedState(
        players: const [
          Player(
              id: 'p0',
              name: 'Alex',
              isImposter: false,
              assignedWord: WordEntry(word: 'Apple', hint: 'Red')),
          Player(id: 'p1', name: 'Bob', isImposter: true, assignedWord: null),
          Player(
              id: 'p2',
              name: 'Carol',
              isImposter: false,
              assignedWord: WordEntry(word: 'Apple', hint: 'Red')),
        ],
        secretWord: const WordEntry(word: 'Apple', hint: 'Red'),
        winner: Winner.crew,
        winReason: 'Crew identified the imposter!',
        imposterGuess: 'banana',
      );

      await tester.pumpWidget(_buildTestAppWithRouter(gameState: gameState));
      await tester.pumpAndSettle();

      expect(find.text('The imposter’s guess'), findsOneWidget);
      expect(find.text('banana (Incorrect)'), findsOneWidget);
    });
  });

  group('RoundEndScreen — Imposter Guess Modal', () {
    testWidgets('shows modal when crew wins, 1 imposter, no guess',
        (WidgetTester tester) async {
      final gameState = _createEndedState(
        players: const [
          Player(
              id: 'p0',
              name: 'Alex',
              isImposter: false,
              assignedWord: WordEntry(word: 'Apple', hint: 'Red')),
          Player(id: 'p1', name: 'Bob', isImposter: true, assignedWord: null),
          Player(
              id: 'p2',
              name: 'Carol',
              isImposter: false,
              assignedWord: WordEntry(word: 'Apple', hint: 'Red')),
        ],
        secretWord: const WordEntry(word: 'Apple', hint: 'Red'),
        winner: Winner.crew,
      );

      await tester.pumpWidget(_buildTestAppWithRouter(gameState: gameState));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('imposterGuess.title')), findsOneWidget);
      expect(find.byKey(const Key('imposterGuess.input')), findsOneWidget);
      expect(find.byKey(const Key('imposterGuess.submit')), findsOneWidget);
    });

    testWidgets('does not show modal when imposter wins',
        (WidgetTester tester) async {
      final gameState = _createEndedState(
        players: const [
          Player(
              id: 'p0',
              name: 'Alex',
              isImposter: false,
              assignedWord: WordEntry(word: 'Apple', hint: 'Red')),
          Player(id: 'p1', name: 'Bob', isImposter: true, assignedWord: null),
          Player(
              id: 'p2',
              name: 'Carol',
              isImposter: false,
              assignedWord: WordEntry(word: 'Apple', hint: 'Red')),
        ],
        secretWord: const WordEntry(word: 'Apple', hint: 'Red'),
        winner: Winner.imposter,
      );

      await tester.pumpWidget(_buildTestAppWithRouter(gameState: gameState));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('imposterGuess.title')), findsNothing);
    });

    testWidgets('does not show modal when multiple imposters',
        (WidgetTester tester) async {
      final gameState = _createEndedState(
        players: const [
          Player(
              id: 'p0',
              name: 'Alex',
              isImposter: false,
              assignedWord: WordEntry(word: 'Apple', hint: 'Red')),
          Player(id: 'p1', name: 'Bob', isImposter: true, assignedWord: null),
          Player(id: 'p2', name: 'Carol', isImposter: true, assignedWord: null),
          Player(
              id: 'p3',
              name: 'Dave',
              isImposter: false,
              assignedWord: WordEntry(word: 'Apple', hint: 'Red')),
        ],
        secretWord: const WordEntry(word: 'Apple', hint: 'Red'),
        winner: Winner.crew,
      );

      await tester.pumpWidget(_buildTestAppWithRouter(gameState: gameState));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('imposterGuess.title')), findsNothing);
    });

    testWidgets(
        'submitting correct guess updates state and shows correct result',
        (WidgetTester tester) async {
      final gameState = _createEndedState(
        players: const [
          Player(
              id: 'p0',
              name: 'Alex',
              isImposter: false,
              assignedWord: WordEntry(word: 'Apple', hint: 'Red')),
          Player(id: 'p1', name: 'Bob', isImposter: true, assignedWord: null),
          Player(
              id: 'p2',
              name: 'Carol',
              isImposter: false,
              assignedWord: WordEntry(word: 'Apple', hint: 'Red')),
        ],
        secretWord: const WordEntry(word: 'Apple', hint: 'Red'),
        winner: Winner.crew,
      );

      await tester.pumpWidget(_buildTestAppWithRouter(gameState: gameState));
      await tester.pumpAndSettle();

      // Enter correct guess
      await tester.enterText(
          find.byKey(const Key('imposterGuess.input')), 'apple');
      await tester.tap(find.byKey(const Key('imposterGuess.submit')));
      await tester.pumpAndSettle();

      // Should show correct result
      expect(find.text('NAILED IT'), findsOneWidget);
      expect(find.byKey(const Key('imposterGuess.continue')), findsOneWidget);

      // Tap continue
      await tester.tap(find.byKey(const Key('imposterGuess.continue')));
      await tester.pumpAndSettle();

      // Modal should be gone, main screen should show Imposter Wins
      expect(find.byKey(const Key('imposterGuess.title')), findsNothing);
      expect(find.text('IMPOSTER WINS!'), findsOneWidget);
      expect(find.text('apple (Correct)'), findsOneWidget);
    });

    testWidgets(
        'submitting incorrect guess updates state and shows incorrect result',
        (WidgetTester tester) async {
      final gameState = _createEndedState(
        players: const [
          Player(
              id: 'p0',
              name: 'Alex',
              isImposter: false,
              assignedWord: WordEntry(word: 'Apple', hint: 'Red')),
          Player(id: 'p1', name: 'Bob', isImposter: true, assignedWord: null),
          Player(
              id: 'p2',
              name: 'Carol',
              isImposter: false,
              assignedWord: WordEntry(word: 'Apple', hint: 'Red')),
        ],
        secretWord: const WordEntry(word: 'Apple', hint: 'Red'),
        winner: Winner.crew,
      );

      await tester.pumpWidget(_buildTestAppWithRouter(gameState: gameState));
      await tester.pumpAndSettle();

      // Enter incorrect guess
      await tester.enterText(
          find.byKey(const Key('imposterGuess.input')), 'banana');
      await tester.tap(find.byKey(const Key('imposterGuess.submit')));
      await tester.pumpAndSettle();

      // Should show incorrect result
      expect(find.text('WRONG'), findsOneWidget);
      expect(find.byKey(const Key('imposterGuess.continue')), findsOneWidget);

      // Tap continue
      await tester.tap(find.byKey(const Key('imposterGuess.continue')));
      await tester.pumpAndSettle();

      // Modal should be gone, main screen should show Crew Wins
      expect(find.byKey(const Key('imposterGuess.title')), findsNothing);
      expect(find.text('CREW WINS!'), findsOneWidget);
      expect(find.text('banana (Incorrect)'), findsOneWidget);
    });

    testWidgets('empty guess is ignored', (WidgetTester tester) async {
      final gameState = _createEndedState(
        players: const [
          Player(
              id: 'p0',
              name: 'Alex',
              isImposter: false,
              assignedWord: WordEntry(word: 'Apple', hint: 'Red')),
          Player(id: 'p1', name: 'Bob', isImposter: true, assignedWord: null),
          Player(
              id: 'p2',
              name: 'Carol',
              isImposter: false,
              assignedWord: WordEntry(word: 'Apple', hint: 'Red')),
        ],
        secretWord: const WordEntry(word: 'Apple', hint: 'Red'),
        winner: Winner.crew,
      );

      await tester.pumpWidget(_buildTestAppWithRouter(gameState: gameState));
      await tester.pumpAndSettle();

      // Enter empty guess
      await tester.enterText(
          find.byKey(const Key('imposterGuess.input')), '   ');
      await tester.tap(find.byKey(const Key('imposterGuess.submit')));
      await tester.pumpAndSettle();

      // Should still be on guess screen
      expect(find.byKey(const Key('imposterGuess.title')), findsOneWidget);
      expect(find.byKey(const Key('imposterGuess.continue')), findsNothing);
    });
  });

  group('RoundEndScreen — navigation actions', () {
    testWidgets('Play Again (Same Setup) restarts and navigates to reveal',
        (WidgetTester tester) async {
      final gameState = _createEndedState(
        players: const [
          Player(
              id: 'p0',
              name: 'Alex',
              isImposter: false,
              assignedWord: WordEntry(word: 'Apple', hint: 'Red')),
          Player(id: 'p1', name: 'Bob', isImposter: true, assignedWord: null),
          Player(
              id: 'p2',
              name: 'Carol',
              isImposter: false,
              assignedWord: WordEntry(word: 'Apple', hint: 'Red')),
        ],
        secretWord: const WordEntry(word: 'Apple', hint: 'Red'),
        winner: Winner.crew,
        imposterGuess: 'wrong', // Prevent modal
      );

      await tester.pumpWidget(_buildTestAppWithRouter(gameState: gameState));
      await tester.pumpAndSettle();

      await tester
          .ensureVisible(find.byKey(const Key('roundEnd.playAgainSameSetup')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('roundEnd.playAgainSameSetup')));
      await tester.pumpAndSettle();

      expect(find.text('Reveal Screen'), findsOneWidget);
    });

    testWidgets('Play Again (New Categories) restarts and navigates to setup',
        (WidgetTester tester) async {
      final gameState = _createEndedState(
        players: const [
          Player(
              id: 'p0',
              name: 'Alex',
              isImposter: false,
              assignedWord: WordEntry(word: 'Apple', hint: 'Red')),
          Player(id: 'p1', name: 'Bob', isImposter: true, assignedWord: null),
          Player(
              id: 'p2',
              name: 'Carol',
              isImposter: false,
              assignedWord: WordEntry(word: 'Apple', hint: 'Red')),
        ],
        secretWord: const WordEntry(word: 'Apple', hint: 'Red'),
        winner: Winner.crew,
        imposterGuess: 'wrong', // Prevent modal
      );

      await tester.pumpWidget(_buildTestAppWithRouter(gameState: gameState));
      await tester.pumpAndSettle();

      await tester.ensureVisible(
          find.byKey(const Key('roundEnd.playAgainNewCategories')));
      await tester.pumpAndSettle();
      await tester
          .tap(find.byKey(const Key('roundEnd.playAgainNewCategories')));
      await tester.pumpAndSettle();

      expect(find.text('Setup Screen'), findsOneWidget);
    });

    testWidgets('New Game restarts and navigates to setup',
        (WidgetTester tester) async {
      final gameState = _createEndedState(
        players: const [
          Player(
              id: 'p0',
              name: 'Alex',
              isImposter: false,
              assignedWord: WordEntry(word: 'Apple', hint: 'Red')),
          Player(id: 'p1', name: 'Bob', isImposter: true, assignedWord: null),
          Player(
              id: 'p2',
              name: 'Carol',
              isImposter: false,
              assignedWord: WordEntry(word: 'Apple', hint: 'Red')),
        ],
        secretWord: const WordEntry(word: 'Apple', hint: 'Red'),
        winner: Winner.crew,
        imposterGuess: 'wrong', // Prevent modal
      );

      await tester.pumpWidget(_buildTestAppWithRouter(gameState: gameState));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.byKey(const Key('roundEnd.newGame')),
        500,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.byKey(const Key('roundEnd.newGame')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('roundEnd.newGame')));
      await tester.pumpAndSettle();

      expect(find.text('Setup Screen'), findsOneWidget);
    });
  });

  // ── Pass 1: round-end restart-reset ───────────────────────────
  group('Pass 1: round-end restart-reset', () {
    testWidgets(
        '"New Categories" resets setup with same players, empty categories',
        (WidgetTester tester) async {
      final gameState = _createEndedState(
        players: const [
          Player(
              id: 'p0',
              name: 'Alice',
              isImposter: false,
              assignedWord: WordEntry(word: 'Apple', hint: 'Red')),
          Player(id: 'p1', name: 'Bob', isImposter: true, assignedWord: null),
          Player(
              id: 'p2',
              name: 'Charlie',
              isImposter: false,
              assignedWord: WordEntry(word: 'Apple', hint: 'Red')),
        ],
        secretWord: const WordEntry(word: 'Apple', hint: 'Red'),
        winner: Winner.imposter,
      );

      await tester.pumpWidget(_buildTestAppWithRouter(gameState: gameState));
      await tester.pumpAndSettle();

      await tester.ensureVisible(
          find.byKey(const Key('roundEnd.playAgainNewCategories')));
      await tester.pumpAndSettle();
      await tester
          .tap(find.byKey(const Key('roundEnd.playAgainNewCategories')));
      await tester.pumpAndSettle();

      expect(find.text('Setup Screen'), findsOneWidget);

      final element = tester.element(find.text('Setup Screen'));
      final container = ProviderScope.containerOf(element);
      expect(
        container.read(setupProvider).playerNames,
        <String>['Alice', 'Bob', 'Charlie'],
      );
      expect(container.read(setupProvider).selectedCategoryIds, isEmpty);
    });

    testWidgets('"New Game" retains remembered setup',
        (WidgetTester tester) async {
      final gameState = _createEndedState(
        players: const [
          Player(
              id: 'p0',
              name: 'Alice',
              isImposter: false,
              assignedWord: WordEntry(word: 'Apple', hint: 'Red')),
          Player(id: 'p1', name: 'Bob', isImposter: true, assignedWord: null),
          Player(
              id: 'p2',
              name: 'Charlie',
              isImposter: false,
              assignedWord: WordEntry(word: 'Apple', hint: 'Red')),
        ],
        secretWord: const WordEntry(word: 'Apple', hint: 'Red'),
        winner: Winner.imposter,
      );

      await tester.pumpWidget(_buildTestAppWithRouter(gameState: gameState));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.byKey(const Key('roundEnd.newGame')),
        500,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.byKey(const Key('roundEnd.newGame')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('roundEnd.newGame')));
      await tester.pumpAndSettle();

      expect(find.text('Setup Screen'), findsOneWidget);

      final element = tester.element(find.text('Setup Screen'));
      final container = ProviderScope.containerOf(element);
      expect(
        container.read(setupProvider).playerNames,
        <String>['', '', ''],
      );
    });
  });

  // ── Pass 2: restart method spies ────────────────────────────────
  group('Pass 2: restart method spies', () {
    GameState buildSpyGameState() {
      return _createEndedState(
        players: const <Player>[
          Player(
            id: 'p0',
            name: 'Alice',
            isImposter: false,
            assignedWord: WordEntry(word: 'Apple', hint: 'Red'),
          ),
          Player(id: 'p1', name: 'Bob', isImposter: true, assignedWord: null),
          Player(
            id: 'p2',
            name: 'Charlie',
            isImposter: false,
            assignedWord: WordEntry(word: 'Apple', hint: 'Red'),
          ),
        ],
        secretWord: const WordEntry(word: 'Apple', hint: 'Red'),
        winner: Winner.imposter,
      );
    }

    testWidgets('"Same Setup" spy: calls restartSameConfig exactly once',
        (WidgetTester tester) async {
      final spyGame = _SpyGameProvider(
        categoriesRepository: CategoriesRepository(),
      )..state = buildSpyGameState();
      final spySetup = _SpySetupNotifier();

      await tester.pumpWidget(_buildSpyTestApp(
        spyGame: spyGame,
        spySetup: spySetup,
      ));
      await tester.pumpAndSettle();

      await tester
          .ensureVisible(find.byKey(const Key('roundEnd.playAgainSameSetup')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('roundEnd.playAgainSameSetup')));
      await tester.pumpAndSettle();

      expect(spyGame.restartSameConfigCalls, 1);
      expect(spyGame.restartSamePlayersCalls, 0);
      expect(spyGame.restartFullCalls, 0);
      expect(find.text('Reveal Screen'), findsOneWidget);
    });

    testWidgets('"Same Setup" shows an error and stays on round end',
        (WidgetTester tester) async {
      final spyGame = _SpyGameProvider(
        categoriesRepository: CategoriesRepository(),
        restartSameConfigError: StateError('asset unavailable'),
      )..state = buildSpyGameState();
      final spySetup = _SpySetupNotifier();

      await tester.pumpWidget(_buildSpyTestApp(
        spyGame: spyGame,
        spySetup: spySetup,
      ));
      await tester.pumpAndSettle();

      await tester
          .ensureVisible(find.byKey(const Key('roundEnd.playAgainSameSetup')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('roundEnd.playAgainSameSetup')));
      await tester.pumpAndSettle();

      expect(spyGame.restartSameConfigCalls, 1);
      expect(find.byType(SnackBar), findsOneWidget);
      expect(find.byKey(const Key('roundEnd.title')), findsOneWidget);
      expect(find.text('Reveal Screen'), findsNothing);
    });

    testWidgets(
        '"New Categories" spy: calls restartSamePlayers + resetForSamePlayers',
        (WidgetTester tester) async {
      final spyGame = _SpyGameProvider(
        categoriesRepository: CategoriesRepository(),
      )..state = buildSpyGameState();
      final spySetup = _SpySetupNotifier();

      await tester.pumpWidget(_buildSpyTestApp(
        spyGame: spyGame,
        spySetup: spySetup,
      ));
      await tester.pumpAndSettle();

      await tester.ensureVisible(
          find.byKey(const Key('roundEnd.playAgainNewCategories')));
      await tester.pumpAndSettle();
      await tester
          .tap(find.byKey(const Key('roundEnd.playAgainNewCategories')));
      await tester.pumpAndSettle();

      expect(spyGame.restartSamePlayersCalls, 1);
      expect(spySetup.lastResetForSamePlayersArg,
          <String>['Alice', 'Bob', 'Charlie']);
      expect(spyGame.restartFullCalls, 0);
      expect(spyGame.restartSameConfigCalls, 0);
    });

    testWidgets('"New Game" spy: calls restartFull + resetForNewGame',
        (WidgetTester tester) async {
      final spyGame = _SpyGameProvider(
        categoriesRepository: CategoriesRepository(),
      )..state = buildSpyGameState();
      final spySetup = _SpySetupNotifier();

      await tester.pumpWidget(_buildSpyTestApp(
        spyGame: spyGame,
        spySetup: spySetup,
      ));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byKey(const Key('roundEnd.newGame')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('roundEnd.newGame')));
      await tester.pumpAndSettle();

      expect(spyGame.restartFullCalls, 1);
      expect(spySetup.resetForNewGameCalls, 1);
      expect(spyGame.restartSameConfigCalls, 0);
      expect(spyGame.restartSamePlayersCalls, 0);
    });

    testWidgets(
        'Async ordering: navigation waits for restartSameConfig to complete',
        (WidgetTester tester) async {
      final completer = Completer<void>();
      final spyGame = _SpyGameProvider(
        categoriesRepository: CategoriesRepository(),
        restartSameConfigCompleter: completer,
      )..state = buildSpyGameState();
      final spySetup = _SpySetupNotifier();

      await tester.pumpWidget(_buildSpyTestApp(
        spyGame: spyGame,
        spySetup: spySetup,
      ));
      await tester.pumpAndSettle();

      // Tap the button but do NOT pumpAndSettle — the async method is blocked
      await tester
          .ensureVisible(find.byKey(const Key('roundEnd.playAgainSameSetup')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('roundEnd.playAgainSameSetup')));
      await tester.pump();

      // While restartSameConfig is pending, still on RoundEndScreen
      expect(find.byKey(const Key('roundEnd.title')), findsOneWidget);
      expect(find.text('Reveal Screen'), findsNothing);

      // Release the blocked future
      completer.complete();
      await tester.pumpAndSettle();

      // Now navigation should have completed
      expect(find.text('Reveal Screen'), findsOneWidget);
    });
  });

  List<Player> threePlayers() => const <Player>[
        Player(id: 'p0', name: 'Ann', isImposter: true, assignedWord: null),
        Player(id: 'p1', name: 'Ben', isImposter: false, assignedWord: null),
        Player(id: 'p2', name: 'Cat', isImposter: false, assignedWord: null),
      ];

  testWidgets('the word is not in the tree while the imposter guesses',
      (WidgetTester tester) async {
    await tester.pumpWidget(_buildTestAppWithRouter(
      gameState: _createEndedState(
        players: threePlayers(),
        secretWord: const WordEntry(word: 'Apple', hint: 'Fruit'),
        winner: Winner.crew,
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('imposterGuess.input')), findsOneWidget);
    expect(find.text('APPLE'), findsNothing);

    await tester.enterText(find.byKey(const Key('imposterGuess.input')), 'x');
    await tester.tap(find.byKey(const Key('imposterGuess.submit')));
    await tester.pumpAndSettle();
    expect(find.text('APPLE'), findsOneWidget);
  });

  testWidgets('a final tie names every tied player',
      (WidgetTester tester) async {
    await tester.pumpWidget(_buildTestAppWithRouter(
      gameState: _createEndedState(
        players: threePlayers(),
        secretWord: const WordEntry(word: 'Apple', hint: 'Fruit'),
        winner: Winner.imposter,
      ).copyWith(
        votes: const <String, String>{'p0': 'p1', 'p1': 'p2', 'p2': 'p0'},
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Tied'), findsOneWidget);
    expect(find.text('Ann, Ben, Cat'), findsOneWidget);
    expect(find.text('Accused'), findsNothing);
  });
}
