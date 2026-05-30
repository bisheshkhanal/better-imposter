import 'package:better_imposter/core/router/app_routes.dart';
import 'package:better_imposter/core/theme/app_theme.dart';
import 'package:better_imposter/features/categories/data/categories_repository.dart';
import 'package:better_imposter/features/categories/models/word_entry.dart';
import 'package:better_imposter/features/game/models/game_state.dart';
import 'package:better_imposter/features/game/models/player.dart';
import 'package:better_imposter/features/game/presentation/reveal_screen.dart';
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

/// Creates a GameState with specified players for testing.
GameState _createGameState({
  required List<Player> players,
  required WordEntry secretWord,
  int currentPlayerIndex = 0,
  bool hintEnabled = true,
}) {
  return GameState(
    config: GameConfig(
      playerNames: players.map((p) => p.name).toList(),
      selectedCategoryIds: const <String>['test'],
      customWords: const <String>[],
      imposterCount: players.where((p) => p.isImposter).length,
      hintEnabled: hintEnabled,
      timerEnabled: false,
      timerSeconds: 0,
    ),
    players: players,
    secretWord: secretWord,
    currentPlayerIndex: currentPlayerIndex,
    phase: GamePhase.reveal,
    currentTurnIndex: 0,
    remainingSeconds: 0,
  );
}

/// Test app wrapper with GoRouter for navigation tests.
Widget _buildTestAppWithRouter({
  required GameState gameState,
  String initialLocation = AppRoutes.reveal,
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
            path: AppRoutes.reveal,
            builder: (context, state) => const RevealScreen(),
          ),
          GoRoute(
            path: AppRoutes.discussion,
            builder: (context, state) => const Scaffold(
              body: Center(
                child: Text('Discussion Screen'),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// Simple test app without GoRouter for basic widget tests.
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
      home: const RevealScreen(),
    ),
  );
}

void main() {
  group('RevealScreen — handoff text', () {
    testWidgets('shows current player name in handoff text',
        (WidgetTester tester) async {
      final gameState = _createGameState(
        players: const [
          Player(
            id: 'p0',
            name: 'Alice',
            isImposter: false,
            assignedWord:
                WordEntry(word: 'Elephant', hints: ['trunk', 'gray', 'tusk']),
          ),
          Player(
            id: 'p1',
            name: 'Bob',
            isImposter: true,
            assignedWord: null,
          ),
        ],
        secretWord:
            const WordEntry(word: 'Elephant', hints: ['trunk', 'gray', 'tusk']),
        currentPlayerIndex: 0,
      );

      await tester.pumpWidget(_buildTestApp(gameState: gameState));
      await tester.pumpAndSettle();

      expect(find.textContaining('Alice'), findsWidgets);
    });

    testWidgets('shows second player name after advancing',
        (WidgetTester tester) async {
      final gameState = _createGameState(
        players: const [
          Player(
            id: 'p0',
            name: 'Alice',
            isImposter: false,
            assignedWord:
                WordEntry(word: 'Elephant', hints: ['trunk', 'gray', 'tusk']),
          ),
          Player(
            id: 'p1',
            name: 'Bob',
            isImposter: true,
            assignedWord: null,
          ),
        ],
        secretWord:
            const WordEntry(word: 'Elephant', hints: ['trunk', 'gray', 'tusk']),
        currentPlayerIndex: 1,
      );

      await tester.pumpWidget(_buildTestApp(gameState: gameState));
      await tester.pumpAndSettle();

      expect(find.textContaining('Bob'), findsWidgets);
    });
  });

  group('RevealScreen — tap card', () {
    testWidgets('shows tap-to-reveal card initially',
        (WidgetTester tester) async {
      final gameState = _createGameState(
        players: const [
          Player(
            id: 'p0',
            name: 'Alice',
            isImposter: false,
            assignedWord:
                WordEntry(word: 'Elephant', hints: ['trunk', 'gray', 'tusk']),
          ),
        ],
        secretWord:
            const WordEntry(word: 'Elephant', hints: ['trunk', 'gray', 'tusk']),
      );

      await tester.pumpWidget(_buildTestApp(gameState: gameState));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('reveal.tapCard')), findsOneWidget);
    });

    testWidgets('crewmate sees secret word after tap',
        (WidgetTester tester) async {
      final gameState = _createGameState(
        players: const [
          Player(
            id: 'p0',
            name: 'Alice',
            isImposter: false,
            assignedWord:
                WordEntry(word: 'Elephant', hints: ['trunk', 'gray', 'tusk']),
          ),
        ],
        secretWord:
            const WordEntry(word: 'Elephant', hints: ['trunk', 'gray', 'tusk']),
      );

      await tester.pumpWidget(_buildTestApp(gameState: gameState));
      await tester.pumpAndSettle();

      // Tap the card to reveal
      await tester.tap(find.byKey(const Key('reveal.tapCard')));
      await tester.pumpAndSettle();

      // Should show the secret word
      expect(find.byKey(const Key('reveal.wordText')), findsOneWidget);
      expect(find.text('Elephant'), findsWidgets);
    });

    testWidgets('imposter sees imposter text after tap',
        (WidgetTester tester) async {
      final gameState = _createGameState(
        players: const [
          Player(
            id: 'p0',
            name: 'Alice',
            isImposter: true,
            assignedWord: null,
          ),
        ],
        secretWord:
            const WordEntry(word: 'Elephant', hints: ['trunk', 'gray', 'tusk']),
      );

      await tester.pumpWidget(_buildTestApp(gameState: gameState));
      await tester.pumpAndSettle();

      // Tap the card to reveal
      await tester.tap(find.byKey(const Key('reveal.tapCard')));
      await tester.pumpAndSettle();

      // Should show imposter text
      expect(find.byKey(const Key('reveal.imposterText')), findsOneWidget);
    });
  });

  group('RevealScreen — hints', () {
    testWidgets('hints visible for imposter when hints enabled',
        (WidgetTester tester) async {
      final gameState = _createGameState(
        players: const [
          Player(
            id: 'p0',
            name: 'Alice',
            isImposter: true,
            assignedWord: null,
          ),
        ],
        secretWord:
            const WordEntry(word: 'Elephant', hints: ['trunk', 'gray', 'tusk']),
        hintEnabled: true,
      );

      await tester.pumpWidget(_buildTestApp(gameState: gameState));
      await tester.pumpAndSettle();

      // Tap to reveal
      await tester.tap(find.byKey(const Key('reveal.tapCard')));
      await tester.pumpAndSettle();

      // Hints container should be visible
      expect(find.byKey(const Key('reveal.hints')), findsOneWidget);
      expect(find.text('trunk'), findsWidgets);
      expect(find.text('gray'), findsWidgets);
      expect(find.text('tusk'), findsWidgets);
    });

    testWidgets('hints hidden for imposter when hints disabled',
        (WidgetTester tester) async {
      final gameState = _createGameState(
        players: const [
          Player(
            id: 'p0',
            name: 'Alice',
            isImposter: true,
            assignedWord: null,
          ),
        ],
        secretWord:
            const WordEntry(word: 'Elephant', hints: ['trunk', 'gray', 'tusk']),
        hintEnabled: false,
      );

      await tester.pumpWidget(_buildTestApp(gameState: gameState));
      await tester.pumpAndSettle();

      // Tap to reveal
      await tester.tap(find.byKey(const Key('reveal.tapCard')));
      await tester.pumpAndSettle();

      // Hints container should NOT be visible
      expect(find.byKey(const Key('reveal.hints')), findsNothing);
    });

    testWidgets('hints not shown for crewmate (only sees word)',
        (WidgetTester tester) async {
      final gameState = _createGameState(
        players: const [
          Player(
            id: 'p0',
            name: 'Alice',
            isImposter: false,
            assignedWord:
                WordEntry(word: 'Elephant', hints: ['trunk', 'gray', 'tusk']),
          ),
        ],
        secretWord:
            const WordEntry(word: 'Elephant', hints: ['trunk', 'gray', 'tusk']),
        hintEnabled: true,
      );

      await tester.pumpWidget(_buildTestApp(gameState: gameState));
      await tester.pumpAndSettle();

      // Tap to reveal
      await tester.tap(find.byKey(const Key('reveal.tapCard')));
      await tester.pumpAndSettle();

      // Crewmate sees word, not hints
      expect(find.byKey(const Key('reveal.wordText')), findsOneWidget);
      expect(find.byKey(const Key('reveal.hints')), findsNothing);
    });

    testWidgets('hints not shown when word has no hints (custom word)',
        (WidgetTester tester) async {
      final gameState = _createGameState(
        players: const [
          Player(
            id: 'p0',
            name: 'Alice',
            isImposter: true,
            assignedWord: null,
          ),
        ],
        secretWord: const WordEntry(word: 'CustomWord', hints: <String>[]),
        hintEnabled: true,
      );

      await tester.pumpWidget(_buildTestApp(gameState: gameState));
      await tester.pumpAndSettle();

      // Tap to reveal
      await tester.tap(find.byKey(const Key('reveal.tapCard')));
      await tester.pumpAndSettle();

      // Hints container should NOT be visible when hints are empty
      expect(find.byKey(const Key('reveal.hints')), findsNothing);
    });
  });

  group('RevealScreen — re-hide and next player gating', () {
    testWidgets('next player button not visible before reveal',
        (WidgetTester tester) async {
      final gameState = _createGameState(
        players: const [
          Player(
            id: 'p0',
            name: 'Alice',
            isImposter: false,
            assignedWord:
                WordEntry(word: 'Elephant', hints: ['trunk', 'gray', 'tusk']),
          ),
          Player(
            id: 'p1',
            name: 'Bob',
            isImposter: true,
            assignedWord: null,
          ),
        ],
        secretWord:
            const WordEntry(word: 'Elephant', hints: ['trunk', 'gray', 'tusk']),
      );

      await tester.pumpWidget(_buildTestApp(gameState: gameState));
      await tester.pumpAndSettle();

      // Initially, next player button should not be visible
      expect(find.byKey(const Key('reveal.nextPlayer')), findsNothing);
    });

    testWidgets('next player button not visible immediately after reveal',
        (WidgetTester tester) async {
      final gameState = _createGameState(
        players: const [
          Player(
            id: 'p0',
            name: 'Alice',
            isImposter: false,
            assignedWord:
                WordEntry(word: 'Elephant', hints: ['trunk', 'gray', 'tusk']),
          ),
          Player(
            id: 'p1',
            name: 'Bob',
            isImposter: true,
            assignedWord: null,
          ),
        ],
        secretWord:
            const WordEntry(word: 'Elephant', hints: ['trunk', 'gray', 'tusk']),
      );

      await tester.pumpWidget(_buildTestApp(gameState: gameState));
      await tester.pumpAndSettle();

      // Tap to reveal
      await tester.tap(find.byKey(const Key('reveal.tapCard')));
      await tester.pumpAndSettle();

      // After reveal, next player button still should not be visible
      expect(find.byKey(const Key('reveal.nextPlayer')), findsNothing);
    });

    testWidgets('next player button visible after reveal and re-hide',
        (WidgetTester tester) async {
      final gameState = _createGameState(
        players: const [
          Player(
            id: 'p0',
            name: 'Alice',
            isImposter: false,
            assignedWord:
                WordEntry(word: 'Elephant', hints: ['trunk', 'gray', 'tusk']),
          ),
          Player(
            id: 'p1',
            name: 'Bob',
            isImposter: true,
            assignedWord: null,
          ),
        ],
        secretWord:
            const WordEntry(word: 'Elephant', hints: ['trunk', 'gray', 'tusk']),
      );

      await tester.pumpWidget(_buildTestApp(gameState: gameState));
      await tester.pumpAndSettle();

      // Tap to reveal
      await tester.tap(find.byKey(const Key('reveal.tapCard')));
      await tester.pumpAndSettle();

      // Tap again to hide
      await tester.tap(find.byKey(const Key('reveal.tapCard')));
      await tester.pumpAndSettle();

      // Now next player button should be visible
      expect(find.byKey(const Key('reveal.nextPlayer')), findsOneWidget);
    });

    testWidgets('card cannot be revealed again after hiding (locked)',
        (WidgetTester tester) async {
      final gameState = _createGameState(
        players: const [
          Player(
            id: 'p0',
            name: 'Alice',
            isImposter: false,
            assignedWord:
                WordEntry(word: 'Elephant', hints: ['trunk', 'gray', 'tusk']),
          ),
          Player(
            id: 'p1',
            name: 'Bob',
            isImposter: true,
            assignedWord: null,
          ),
        ],
        secretWord:
            const WordEntry(word: 'Elephant', hints: ['trunk', 'gray', 'tusk']),
      );

      await tester.pumpWidget(_buildTestApp(gameState: gameState));
      await tester.pumpAndSettle();

      // Tap to reveal
      await tester.tap(find.byKey(const Key('reveal.tapCard')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('reveal.wordText')), findsOneWidget);

      // Tap to hide - animation takes 300ms
      await tester.tap(find.byKey(const Key('reveal.tapCard')));
      await tester.pump(); // start animation
      await tester
          .pump(const Duration(milliseconds: 400)); // complete animation
      expect(find.byKey(const Key('reveal.wordText')), findsNothing);

      // Card is now locked - lock icon visible, tapping does NOT reveal
      expect(find.byKey(const Key('reveal.lockIcon')), findsOneWidget);
      await tester.tap(find.byKey(const Key('reveal.tapCard')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('reveal.wordText')), findsNothing);
    });
  });

  group('RevealScreen — navigation to next player/discussion', () {
    testWidgets('advancing from non-last player shows next player handoff',
        (WidgetTester tester) async {
      final gameState = _createGameState(
        players: const [
          Player(
            id: 'p0',
            name: 'Alice',
            isImposter: false,
            assignedWord:
                WordEntry(word: 'Elephant', hints: ['trunk', 'gray', 'tusk']),
          ),
          Player(
            id: 'p1',
            name: 'Bob',
            isImposter: true,
            assignedWord: null,
          ),
        ],
        secretWord:
            const WordEntry(word: 'Elephant', hints: ['trunk', 'gray', 'tusk']),
      );

      final repository = _buildRepository(
        wordsByCategory: <String, List<WordEntry>>{
          'test': <WordEntry>[gameState.secretWord],
        },
      );

      // Create container with override from the start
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
            home: const RevealScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Reveal and hide
      await tester.tap(find.byKey(const Key('reveal.tapCard')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('reveal.tapCard')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      // Tap next player
      await tester.tap(find.byKey(const Key('reveal.nextPlayer')));
      await tester.pumpAndSettle();

      // Provider state should advance
      final newState = container.read(gameProvider);
      expect(newState.currentPlayerIndex, 1);
    });

    testWidgets('last player advances to discussion screen',
        (WidgetTester tester) async {
      final gameState = _createGameState(
        players: const [
          Player(
            id: 'p0',
            name: 'Alice',
            isImposter: false,
            assignedWord:
                WordEntry(word: 'Elephant', hints: ['trunk', 'gray', 'tusk']),
          ),
        ],
        secretWord:
            const WordEntry(word: 'Elephant', hints: ['trunk', 'gray', 'tusk']),
        currentPlayerIndex: 0,
      );

      await tester.pumpWidget(_buildTestAppWithRouter(gameState: gameState));
      await tester.pumpAndSettle();

      // Reveal and hide
      await tester.tap(find.byKey(const Key('reveal.tapCard')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('reveal.tapCard')));
      await tester.pumpAndSettle();

      // Tap next player (should navigate to discussion)
      await tester.tap(find.byKey(const Key('reveal.nextPlayer')));
      await tester.pumpAndSettle();

      // Should now be on discussion screen
      expect(find.text('Discussion Screen'), findsOneWidget);
    });
  });

  group('RevealScreen — confirm quit behavior', () {
    testWidgets('back button shows confirm quit dialog',
        (WidgetTester tester) async {
      final gameState = _createGameState(
        players: const [
          Player(
            id: 'p0',
            name: 'Alice',
            isImposter: false,
            assignedWord:
                WordEntry(word: 'Elephant', hints: ['trunk', 'gray', 'tusk']),
          ),
        ],
        secretWord:
            const WordEntry(word: 'Elephant', hints: ['trunk', 'gray', 'tusk']),
      );

      await tester.pumpWidget(_buildTestApp(gameState: gameState));
      await tester.pumpAndSettle();

      // Trigger back navigation via pop scope
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      // Should show quit dialog
      expect(find.text('Quit Game?'), findsOneWidget);
    });

    testWidgets('cancel stays on reveal screen', (WidgetTester tester) async {
      final gameState = _createGameState(
        players: const [
          Player(
            id: 'p0',
            name: 'Alice',
            isImposter: false,
            assignedWord:
                WordEntry(word: 'Elephant', hints: ['trunk', 'gray', 'tusk']),
          ),
        ],
        secretWord:
            const WordEntry(word: 'Elephant', hints: ['trunk', 'gray', 'tusk']),
      );

      await tester.pumpWidget(_buildTestApp(gameState: gameState));
      await tester.pumpAndSettle();

      // Trigger back
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      // Tap cancel
      await tester.tap(find.byKey(const Key('confirmQuit.cancel')));
      await tester.pumpAndSettle();

      // Should still be on reveal screen
      expect(find.byKey(const Key('reveal.tapCard')), findsOneWidget);
    });
  });
}
