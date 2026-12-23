import 'package:better_imposter/core/router/app_routes.dart';
import 'package:better_imposter/core/theme/app_theme.dart';
import 'package:better_imposter/features/categories/data/categories_repository.dart';
import 'package:better_imposter/features/categories/models/word_entry.dart';
import 'package:better_imposter/features/game/models/game_state.dart';
import 'package:better_imposter/features/game/models/player.dart';
import 'package:better_imposter/features/game/presentation/voting_screen.dart';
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

/// Creates a GameState with specified players for testing voting phase.
GameState _createVotingState({
  required List<Player> players,
  required WordEntry secretWord,
  int currentVoterIndex = 0,
  int voteRound = 1,
  Map<String, String> votes = const {},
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
    phase: GamePhase.voting,
    currentTurnIndex: 0,
    remainingSeconds: 0,
    currentVoterIndex: currentVoterIndex,
    voteRound: voteRound,
    votes: votes,
  );
}

/// Test app wrapper with GoRouter for navigation tests.
Widget _buildTestAppWithRouter({
  required GameState gameState,
  String initialLocation = AppRoutes.voting,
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
            path: AppRoutes.voting,
            builder: (context, state) => const VotingScreen(),
          ),
          GoRoute(
            path: AppRoutes.roundEnd,
            builder: (context, state) => const Scaffold(
              body: Center(
                child: Text('Round End Screen'),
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
  group('VotingScreen — UI and selection', () {
    testWidgets('shows current voter name and disables their card',
        (WidgetTester tester) async {
      final gameState = _createVotingState(
        players: const [
          Player(
              id: 'p0',
              name: 'Alex',
              isImposter: false,
              assignedWord: WordEntry(word: 'Apple', hint: '')),
          Player(id: 'p1', name: 'Bob', isImposter: true, assignedWord: null),
          Player(
              id: 'p2',
              name: 'Carol',
              isImposter: false,
              assignedWord: WordEntry(word: 'Apple', hint: '')),
        ],
        secretWord: const WordEntry(word: 'Apple', hint: ''),
        currentVoterIndex: 0,
      );

      await tester.pumpWidget(_buildTestAppWithRouter(gameState: gameState));
      await tester.pumpAndSettle();

      // Current voter is Alex
      expect(find.byKey(const Key('voting.currentVoterName')), findsOneWidget);
      expect(find.text('ALEX'), findsWidgets);

      // Options should be Bob and Carol, NOT Alex
      expect(find.byKey(const Key('voting.playerCard.p1')), findsOneWidget);
      expect(find.byKey(const Key('voting.playerCard.p2')), findsOneWidget);
      expect(find.byKey(const Key('voting.playerCard.p0')), findsOneWidget);
      final ownCard =
          tester.widget<InkWell>(find.byKey(const Key('voting.playerCard.p0')));
      expect(ownCard.onTap, isNull);
    });

    testWidgets('submit button is disabled until a player is selected',
        (WidgetTester tester) async {
      final gameState = _createVotingState(
        players: const [
          Player(
              id: 'p0',
              name: 'Alex',
              isImposter: false,
              assignedWord: WordEntry(word: 'Apple', hint: '')),
          Player(id: 'p1', name: 'Bob', isImposter: true, assignedWord: null),
          Player(
              id: 'p2',
              name: 'Carol',
              isImposter: false,
              assignedWord: WordEntry(word: 'Apple', hint: '')),
        ],
        secretWord: const WordEntry(word: 'Apple', hint: ''),
      );

      await tester.pumpWidget(_buildTestAppWithRouter(gameState: gameState));
      await tester.pumpAndSettle();

      final submitButton = tester
          .widget<ElevatedButton>(find.byKey(const Key('voting.submitVote')));
      expect(submitButton.onPressed, isNull);

      // Select Bob
      await tester.tap(find.byKey(const Key('voting.playerCard.p1')));
      await tester.pumpAndSettle();

      final submitButtonEnabled = tester
          .widget<ElevatedButton>(find.byKey(const Key('voting.submitVote')));
      expect(submitButtonEnabled.onPressed, isNotNull);
    });
  });

  group('VotingScreen — progression and submission', () {
    testWidgets('submitting vote advances to next voter',
        (WidgetTester tester) async {
      final gameState = _createVotingState(
        players: const [
          Player(
              id: 'p0',
              name: 'Alex',
              isImposter: false,
              assignedWord: WordEntry(word: 'Apple', hint: '')),
          Player(id: 'p1', name: 'Bob', isImposter: true, assignedWord: null),
          Player(
              id: 'p2',
              name: 'Carol',
              isImposter: false,
              assignedWord: WordEntry(word: 'Apple', hint: '')),
        ],
        secretWord: const WordEntry(word: 'Apple', hint: ''),
        currentVoterIndex: 0,
      );

      await tester.pumpWidget(_buildTestAppWithRouter(gameState: gameState));
      await tester.pumpAndSettle();

      // Select Bob and submit
      await tester.tap(find.byKey(const Key('voting.playerCard.p1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('voting.submitVote')));
      await tester.pumpAndSettle();

      // Should now show Bob as current voter
      expect(find.byKey(const Key('voting.currentVoterName')), findsOneWidget);
      // Options should be Alex and Carol
      expect(find.byKey(const Key('voting.playerCard.p0')), findsOneWidget);
      expect(find.byKey(const Key('voting.playerCard.p2')), findsOneWidget);
      expect(find.byKey(const Key('voting.playerCard.p1')), findsOneWidget);
      final ownCard =
          tester.widget<InkWell>(find.byKey(const Key('voting.playerCard.p1')));
      expect(ownCard.onTap, isNull);
    });

    testWidgets('submitting last vote navigates to round end if majority',
        (WidgetTester tester) async {
      final gameState = _createVotingState(
        players: const [
          Player(
              id: 'p0',
              name: 'Alex',
              isImposter: false,
              assignedWord: WordEntry(word: 'Apple', hint: '')),
          Player(id: 'p1', name: 'Bob', isImposter: true, assignedWord: null),
          Player(
              id: 'p2',
              name: 'Carol',
              isImposter: false,
              assignedWord: WordEntry(word: 'Apple', hint: '')),
        ],
        secretWord: const WordEntry(word: 'Apple', hint: ''),
        currentVoterIndex: 2, // Last voter
        votes: {'p0': 'p1', 'p1': 'p0'}, // Alex voted Bob, Bob voted Alex
      );

      await tester.pumpWidget(_buildTestAppWithRouter(gameState: gameState));
      await tester.pumpAndSettle();

      // Carol votes Bob (majority for Bob)
      await tester.tap(find.byKey(const Key('voting.playerCard.p1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('voting.submitVote')));
      await tester.pump(); // Pump once to trigger setState for confirmation

      // Should show brief confirmation
      expect(find.byKey(const Key('voting.allVotesSubmitted')), findsOneWidget);
      expect(find.text('Round End Screen'), findsNothing);

      // Wait for delayed navigation
      await tester.pump(AppDurations.tally);
      await tester.pumpAndSettle();

      // Should navigate to round end
      expect(find.text('Round End Screen'), findsOneWidget);
    });

    testWidgets('quitting during delay does not navigate to round end',
        (WidgetTester tester) async {
      final gameState = _createVotingState(
        players: const [
          Player(
              id: 'p0',
              name: 'Alex',
              isImposter: false,
              assignedWord: WordEntry(word: 'Apple', hint: '')),
          Player(id: 'p1', name: 'Bob', isImposter: true, assignedWord: null),
          Player(
              id: 'p2',
              name: 'Carol',
              isImposter: false,
              assignedWord: WordEntry(word: 'Apple', hint: '')),
        ],
        secretWord: const WordEntry(word: 'Apple', hint: ''),
        currentVoterIndex: 2,
        votes: {'p0': 'p1', 'p1': 'p0'},
      );

      await tester.pumpWidget(_buildTestAppWithRouter(gameState: gameState));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('voting.playerCard.p1')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('voting.submitVote')));
      await tester.pump();

      // Settling here would run the count to its end, so step past the dialog
      // animations by hand and stay inside the delay.
      await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.byKey(const Key('confirmQuit.quit')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
      await tester.pump(AppDurations.tally * 2);

      expect(find.text('Setup Screen'), findsOneWidget);
      expect(find.text('Round End Screen'), findsNothing);
    });

    testWidgets('submitting last vote shows tie re-vote notice',
        (WidgetTester tester) async {
      final gameState = _createVotingState(
        players: const [
          Player(
              id: 'p0',
              name: 'Alex',
              isImposter: false,
              assignedWord: WordEntry(word: 'Apple', hint: '')),
          Player(id: 'p1', name: 'Bob', isImposter: true, assignedWord: null),
          Player(
              id: 'p2',
              name: 'Carol',
              isImposter: false,
              assignedWord: WordEntry(word: 'Apple', hint: '')),
          Player(
              id: 'p3',
              name: 'Dave',
              isImposter: false,
              assignedWord: WordEntry(word: 'Apple', hint: '')),
        ],
        secretWord: const WordEntry(word: 'Apple', hint: ''),
        currentVoterIndex: 3, // Last voter
        votes: {
          'p0': 'p1',
          'p1': 'p0',
          'p2': 'p1'
        }, // Alex->Bob, Bob->Alex, Carol->Bob
      );

      await tester.pumpWidget(_buildTestAppWithRouter(gameState: gameState));
      await tester.pumpAndSettle();

      // Dave votes Alex (tie: 2 for Bob, 2 for Alex)
      await tester.tap(find.byKey(const Key('voting.playerCard.p0')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('voting.submitVote')));
      await tester.pumpAndSettle();

      // Should be back to first voter without explicit re-vote UI
      expect(find.byKey(const Key('voting.revoteLabel')), findsOneWidget);
      expect(find.text('It’s a tie. Vote 2 of 3.'), findsOneWidget);
      expect(find.text('ALEX'), findsWidgets); // Back to first voter
    });
  });

  group('VotingScreen — confirm quit behavior', () {
    testWidgets('back button shows confirm quit dialog',
        (WidgetTester tester) async {
      final gameState = _createVotingState(
        players: const [
          Player(
              id: 'p0',
              name: 'Alex',
              isImposter: false,
              assignedWord: WordEntry(word: 'Apple', hint: '')),
          Player(id: 'p1', name: 'Bob', isImposter: true, assignedWord: null),
          Player(
              id: 'p2',
              name: 'Carol',
              isImposter: false,
              assignedWord: WordEntry(word: 'Apple', hint: '')),
        ],
        secretWord: const WordEntry(word: 'Apple', hint: ''),
      );

      await tester.pumpWidget(_buildTestAppWithRouter(gameState: gameState));
      await tester.pumpAndSettle();

      // Trigger back navigation via pop scope
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      // Should show quit dialog
      expect(find.text('LEAVE THIS GAME?'), findsOneWidget);
    });

    testWidgets('confirm quit navigates to setup', (WidgetTester tester) async {
      final gameState = _createVotingState(
        players: const [
          Player(
              id: 'p0',
              name: 'Alex',
              isImposter: false,
              assignedWord: WordEntry(word: 'Apple', hint: '')),
          Player(id: 'p1', name: 'Bob', isImposter: true, assignedWord: null),
          Player(
              id: 'p2',
              name: 'Carol',
              isImposter: false,
              assignedWord: WordEntry(word: 'Apple', hint: '')),
        ],
        secretWord: const WordEntry(word: 'Apple', hint: ''),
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
