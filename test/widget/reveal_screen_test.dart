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
                  'hint': entry.hint,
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
      theme: AppTheme.offCentre,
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
      theme: AppTheme.offCentre,
      home: const RevealScreen(),
    ),
  );
}

/// Presses and holds the reveal card. The returned gesture stays down until
/// the caller releases it with [_releaseCard].
Future<TestGesture> _holdCard(WidgetTester tester) async {
  final gesture = await tester
      .startGesture(tester.getCenter(find.byKey(const Key('reveal.tapCard'))));
  await tester.pumpAndSettle();
  return gesture;
}

Future<void> _releaseCard(WidgetTester tester, TestGesture gesture) async {
  await gesture.up();
  await tester.pumpAndSettle();
}

/// One full hold and release.
Future<void> _holdAndRelease(WidgetTester tester) async {
  final gesture = await _holdCard(tester);
  await _releaseCard(tester, gesture);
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
            assignedWord: WordEntry(word: 'Elephant', hint: 'trunk'),
          ),
          Player(
            id: 'p1',
            name: 'Bob',
            isImposter: true,
            assignedWord: null,
          ),
        ],
        secretWord: const WordEntry(word: 'Elephant', hint: 'trunk'),
        currentPlayerIndex: 0,
      );

      await tester.pumpWidget(_buildTestApp(gameState: gameState));
      await tester.pumpAndSettle();

      expect(find.textContaining('ALICE'), findsWidgets);
    });

    testWidgets('shows second player name after advancing',
        (WidgetTester tester) async {
      final gameState = _createGameState(
        players: const [
          Player(
            id: 'p0',
            name: 'Alice',
            isImposter: false,
            assignedWord: WordEntry(word: 'Elephant', hint: 'trunk'),
          ),
          Player(
            id: 'p1',
            name: 'Bob',
            isImposter: true,
            assignedWord: null,
          ),
        ],
        secretWord: const WordEntry(word: 'Elephant', hint: 'trunk'),
        currentPlayerIndex: 1,
      );

      await tester.pumpWidget(_buildTestApp(gameState: gameState));
      await tester.pumpAndSettle();

      expect(find.textContaining('BOB'), findsWidgets);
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
            assignedWord: WordEntry(word: 'Elephant', hint: 'trunk'),
          ),
        ],
        secretWord: const WordEntry(word: 'Elephant', hint: 'trunk'),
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
            assignedWord: WordEntry(word: 'Elephant', hint: 'trunk'),
          ),
        ],
        secretWord: const WordEntry(word: 'Elephant', hint: 'trunk'),
      );

      await tester.pumpWidget(_buildTestApp(gameState: gameState));
      await tester.pumpAndSettle();

      // Tap the card to reveal
      await _holdCard(tester);

      // Should show the secret word
      expect(find.byKey(const Key('reveal.wordText')), findsOneWidget);
      expect(find.text('ELEPHANT'), findsWidgets);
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
        secretWord: const WordEntry(word: 'Elephant', hint: 'trunk'),
      );

      await tester.pumpWidget(_buildTestApp(gameState: gameState));
      await tester.pumpAndSettle();

      // Tap the card to reveal
      await _holdCard(tester);

      // Should show imposter text
      expect(find.byKey(const Key('reveal.imposterText')), findsOneWidget);
    });
  });

  group('RevealScreen — hints', () {
    testWidgets('hint visible for imposter when hints enabled',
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
        secretWord: const WordEntry(word: 'Elephant', hint: 'trunk'),
        hintEnabled: true,
      );

      await tester.pumpWidget(_buildTestApp(gameState: gameState));
      await tester.pumpAndSettle();

      // Tap to reveal
      await _holdCard(tester);

      expect(find.byKey(const Key('reveal.hint')), findsOneWidget);
      expect(find.text('Hint:'), findsOneWidget);
      expect(find.text('TRUNK'), findsOneWidget);
    });

    testWidgets('hint hidden for imposter when hints disabled',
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
        secretWord: const WordEntry(word: 'Elephant', hint: 'trunk'),
        hintEnabled: false,
      );

      await tester.pumpWidget(_buildTestApp(gameState: gameState));
      await tester.pumpAndSettle();

      // Tap to reveal
      await _holdCard(tester);

      // Hint should not be visible
      expect(find.byKey(const Key('reveal.hint')), findsNothing);
    });

    testWidgets('hint not shown for crewmate (only sees word)',
        (WidgetTester tester) async {
      final gameState = _createGameState(
        players: const [
          Player(
            id: 'p0',
            name: 'Alice',
            isImposter: false,
            assignedWord: WordEntry(word: 'Elephant', hint: 'trunk'),
          ),
        ],
        secretWord: const WordEntry(word: 'Elephant', hint: 'trunk'),
        hintEnabled: true,
      );

      await tester.pumpWidget(_buildTestApp(gameState: gameState));
      await tester.pumpAndSettle();

      // Tap to reveal
      await _holdCard(tester);

      // Crewmate sees word, not hints
      expect(find.byKey(const Key('reveal.wordText')), findsOneWidget);
      expect(find.byKey(const Key('reveal.hint')), findsNothing);
    });

    testWidgets('hint not shown when custom word has no hint',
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
        secretWord: const WordEntry(word: 'CustomWord', hint: ''),
        hintEnabled: true,
      );

      await tester.pumpWidget(_buildTestApp(gameState: gameState));
      await tester.pumpAndSettle();

      // Tap to reveal
      await _holdCard(tester);

      // Hint should not be visible when hints are empty
      expect(find.byKey(const Key('reveal.hint')), findsNothing);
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
            assignedWord: WordEntry(word: 'Elephant', hint: 'trunk'),
          ),
          Player(
            id: 'p1',
            name: 'Bob',
            isImposter: true,
            assignedWord: null,
          ),
        ],
        secretWord: const WordEntry(word: 'Elephant', hint: 'trunk'),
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
            assignedWord: WordEntry(word: 'Elephant', hint: 'trunk'),
          ),
          Player(
            id: 'p1',
            name: 'Bob',
            isImposter: true,
            assignedWord: null,
          ),
        ],
        secretWord: const WordEntry(word: 'Elephant', hint: 'trunk'),
      );

      await tester.pumpWidget(_buildTestApp(gameState: gameState));
      await tester.pumpAndSettle();

      // Tap to reveal
      await _holdCard(tester);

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
            assignedWord: WordEntry(word: 'Elephant', hint: 'trunk'),
          ),
          Player(
            id: 'p1',
            name: 'Bob',
            isImposter: true,
            assignedWord: null,
          ),
        ],
        secretWord: const WordEntry(word: 'Elephant', hint: 'trunk'),
      );

      await tester.pumpWidget(_buildTestApp(gameState: gameState));
      await tester.pumpAndSettle();

      // Hold to read, then release to hide
      await _holdAndRelease(tester);

      // Now next player button should be visible
      expect(find.byKey(const Key('reveal.nextPlayer')), findsOneWidget);
    });

    testWidgets('releasing the hold hides the secret again',
        (WidgetTester tester) async {
      final gameState = _createGameState(
        players: const [
          Player(
            id: 'p0',
            name: 'Alice',
            isImposter: false,
            assignedWord: WordEntry(word: 'Elephant', hint: 'trunk'),
          ),
          Player(
            id: 'p1',
            name: 'Bob',
            isImposter: true,
            assignedWord: null,
          ),
        ],
        secretWord: const WordEntry(word: 'Elephant', hint: 'trunk'),
      );

      await tester.pumpWidget(_buildTestApp(gameState: gameState));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('reveal.wordText')), findsNothing);

      final gesture = await _holdCard(tester);
      expect(find.byKey(const Key('reveal.wordText')), findsOneWidget);

      await _releaseCard(tester, gesture);
      expect(find.byKey(const Key('reveal.wordText')), findsNothing);
    });

    testWidgets('card can be held again before passing on',
        (WidgetTester tester) async {
      final gameState = _createGameState(
        players: const [
          Player(
            id: 'p0',
            name: 'Alice',
            isImposter: false,
            assignedWord: WordEntry(word: 'Elephant', hint: 'trunk'),
          ),
          Player(
            id: 'p1',
            name: 'Bob',
            isImposter: true,
            assignedWord: null,
          ),
        ],
        secretWord: const WordEntry(word: 'Elephant', hint: 'trunk'),
      );

      await tester.pumpWidget(_buildTestApp(gameState: gameState));
      await tester.pumpAndSettle();

      await _holdAndRelease(tester);
      expect(find.byKey(const Key('reveal.nextPlayer')), findsOneWidget);

      final again = await _holdCard(tester);
      expect(find.byKey(const Key('reveal.wordText')), findsOneWidget);
      // The next action hides while the card is being read.
      expect(find.byKey(const Key('reveal.nextPlayer')), findsNothing);
      await _releaseCard(tester, again);
      expect(find.byKey(const Key('reveal.nextPlayer')), findsOneWidget);
    });

    testWidgets('next player gets a fresh hidden card that needs its own hold',
        (WidgetTester tester) async {
      final gameState = _createGameState(
        players: const [
          Player(
            id: 'p0',
            name: 'Alice',
            isImposter: false,
            assignedWord: WordEntry(word: 'Elephant', hint: 'trunk'),
          ),
          Player(
            id: 'p1',
            name: 'Bob',
            isImposter: true,
            assignedWord: null,
          ),
        ],
        secretWord: const WordEntry(word: 'Elephant', hint: 'trunk'),
      );

      await tester.pumpWidget(_buildTestApp(gameState: gameState));
      await tester.pumpAndSettle();

      await _holdAndRelease(tester);
      await tester.tap(find.byKey(const Key('reveal.nextPlayer')));
      await tester.pumpAndSettle();

      // Bob's card: hidden, no next action until Bob holds and releases.
      expect(find.textContaining('BOB'), findsWidgets);
      expect(find.byKey(const Key('reveal.imposterText')), findsNothing);
      expect(find.byKey(const Key('reveal.nextPlayer')), findsNothing);
    });

    testWidgets('screen readers can reveal with a semantic long press',
        (WidgetTester tester) async {
      final handle = tester.ensureSemantics();
      final gameState = _createGameState(
        players: const [
          Player(
            id: 'p0',
            name: 'Alice',
            isImposter: false,
            assignedWord: WordEntry(word: 'Elephant', hint: 'trunk'),
          ),
        ],
        secretWord: const WordEntry(word: 'Elephant', hint: 'trunk'),
      );

      await tester.pumpWidget(_buildTestApp(gameState: gameState));
      await tester.pumpAndSettle();

      final card = find.semantics.byLabel(
        RegExp('Press and hold to reveal your role'),
      );
      expect(card, findsOneWidget);

      tester.semantics.longPress(card);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('reveal.wordText')), findsOneWidget);

      // A second long press hides it and unlocks the next action.
      tester.semantics.longPress(card);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('reveal.wordText')), findsNothing);
      expect(find.byKey(const Key('reveal.nextPlayer')), findsOneWidget);
      handle.dispose();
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
            assignedWord: WordEntry(word: 'Elephant', hint: 'trunk'),
          ),
          Player(
            id: 'p1',
            name: 'Bob',
            isImposter: true,
            assignedWord: null,
          ),
        ],
        secretWord: const WordEntry(word: 'Elephant', hint: 'trunk'),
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
            theme: AppTheme.offCentre,
            home: const RevealScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Reveal and hide
      await _holdAndRelease(tester);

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
            assignedWord: WordEntry(word: 'Elephant', hint: 'trunk'),
          ),
        ],
        secretWord: const WordEntry(word: 'Elephant', hint: 'trunk'),
        currentPlayerIndex: 0,
      );

      await tester.pumpWidget(_buildTestAppWithRouter(gameState: gameState));
      await tester.pumpAndSettle();

      // Reveal and hide
      await _holdAndRelease(tester);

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
            assignedWord: WordEntry(word: 'Elephant', hint: 'trunk'),
          ),
        ],
        secretWord: const WordEntry(word: 'Elephant', hint: 'trunk'),
      );

      await tester.pumpWidget(_buildTestApp(gameState: gameState));
      await tester.pumpAndSettle();

      // Trigger back navigation via pop scope
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      // Should show quit dialog
      expect(find.text('LEAVE THIS GAME?'), findsOneWidget);
    });

    testWidgets('cancel stays on reveal screen', (WidgetTester tester) async {
      final gameState = _createGameState(
        players: const [
          Player(
            id: 'p0',
            name: 'Alice',
            isImposter: false,
            assignedWord: WordEntry(word: 'Elephant', hint: 'trunk'),
          ),
        ],
        secretWord: const WordEntry(word: 'Elephant', hint: 'trunk'),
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
