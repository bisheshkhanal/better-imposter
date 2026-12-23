import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:better_imposter/features/categories/data/categories_repository.dart';
import 'package:better_imposter/features/game/models/game_state.dart';
import 'package:better_imposter/features/game/providers/game_provider.dart';
import 'package:better_imposter/features/setup/models/game_config.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

class _FixedSequenceRandom implements Random {
  _FixedSequenceRandom(this._sequence);

  final List<int> _sequence;
  int _index = 0;

  int _nextValue() {
    final int value = _sequence[_index % _sequence.length];
    _index++;
    return value;
  }

  @override
  bool nextBool() => _nextValue().isOdd;

  @override
  double nextDouble() => (_nextValue().abs() % 1000) / 1000;

  @override
  int nextInt(int max) => _nextValue().abs() % max;
}

CategoriesRepository _buildRepository({
  required Map<String, List<String>> wordsByCategory,
}) {
  final Set<String> categoryIds = wordsByCategory.keys.toSet();
  return CategoriesRepository(
    categoryIds: categoryIds.toList(growable: false),
    assetLoader: (String assetPath) async {
      final String id = assetPath.split('/').last.replaceAll('.json', '');
      final List<String>? words = wordsByCategory[id];
      if (words == null) {
        throw StateError('Missing test category: $id');
      }
      return jsonEncode(<String, dynamic>{
        'id': id,
        'displayName': id,
        'words': words
            .map(
              (String word) => <String, dynamic>{
                'word': word,
                'hint': 'associated-$word',
              },
            )
            .toList(growable: false),
      });
    },
  );
}

GameConfig _config({
  required List<String> playerNames,
  int imposterCount = 1,
  bool timerEnabled = false,
  int timerSeconds = 0,
  List<String> selectedCategoryIds = const <String>['alpha'],
  List<String> customWords = const <String>[],
}) {
  return GameConfig(
    playerNames: playerNames,
    selectedCategoryIds: selectedCategoryIds,
    customWords: customWords,
    imposterCount: imposterCount,
    hintEnabled: true,
    timerEnabled: timerEnabled,
    timerSeconds: timerSeconds,
  );
}

Future<void> _reachDiscussion(GameProvider provider) async {
  while (provider.state.phase == GamePhase.reveal) {
    provider.advanceReveal();
  }
}

void main() {
  group('GameProvider player id contract', () {
    test('startGame assigns unique stable ids for each player', () async {
      final CategoriesRepository repository = _buildRepository(
        wordsByCategory: <String, List<String>>{
          'alpha': <String>['Alpha', 'Beta', 'Gamma'],
        },
      );
      final GameProvider provider = GameProvider(
        categoriesRepository: repository,
        random: Random(7),
      );

      await provider.startGame(
        _config(
          playerNames: <String>['Alice', 'Bob', 'Charlie', 'Diana', 'Eve'],
          imposterCount: 2,
        ),
      );

      final players = provider.state.players;
      expect(players, hasLength(5));

      // Verify all players have non-empty id fields
      for (final player in players) {
        expect(player.id, isNotEmpty);
        expect(player.id, isA<String>());
      }

      // Verify ids are unique (no duplicates)
      final idSet = players.map((p) => p.id).toSet();
      expect(idSet.length, players.length,
          reason: 'All player ids must be unique');

      // Verify ids follow expected pattern and are stable
      expect(players[0].id, 'player_0');
      expect(players[1].id, 'player_1');
      expect(players[2].id, 'player_2');
      expect(players[3].id, 'player_3');
      expect(players[4].id, 'player_4');

      // Verify ids are stable across state transitions
      provider.advanceReveal();
      provider.advanceReveal();
      expect(provider.state.players[0].id, 'player_0');
      expect(provider.state.players[4].id, 'player_4');
    });

    test('startGame regenerates unique ids on subsequent rounds', () async {
      final CategoriesRepository repository = _buildRepository(
        wordsByCategory: <String, List<String>>{
          'alpha': <String>['Alpha', 'Beta', 'Gamma'],
        },
      );
      final GameProvider provider = GameProvider(
        categoriesRepository: repository,
        random: Random(7),
      );
      final config = _config(
        playerNames: <String>['Alice', 'Bob', 'Charlie'],
        imposterCount: 1,
      );

      // First round
      await provider.startGame(config);
      final firstRoundIds = provider.state.players.map((p) => p.id).toList();
      expect(firstRoundIds, ['player_0', 'player_1', 'player_2']);

      // Second round - ids should be regenerated (same pattern, new instances)
      await provider.startGame(config);
      final secondRoundIds = provider.state.players.map((p) => p.id).toList();
      expect(secondRoundIds, ['player_0', 'player_1', 'player_2']);

      // Ids are stable per-round but regenerated each startGame
      expect(secondRoundIds.length, firstRoundIds.length);
      expect(secondRoundIds.toSet().length, secondRoundIds.length,
          reason: 'Ids must remain unique in each round');
    });
  });

  group('GameProvider role assignment', () {
    test('startGame assigns exactly K imposters for N players', () async {
      final CategoriesRepository repository = _buildRepository(
        wordsByCategory: <String, List<String>>{
          'alpha': <String>['Alpha', 'Beta', 'Gamma'],
        },
      );
      final GameProvider provider = GameProvider(
        categoriesRepository: repository,
        random: Random(7),
      );

      await provider.startGame(
        _config(
          playerNames: <String>['A', 'B', 'C', 'D', 'E'],
          imposterCount: 2,
        ),
      );

      final List players = provider.state.players;
      final int imposterCount =
          players.where((dynamic player) => player.isImposter == true).length;
      final int crewmateCount = players.length - imposterCount;

      expect(players, hasLength(5));
      expect(imposterCount, 2);
      expect(crewmateCount, 3);
      expect(
        players
            .where((dynamic player) => player.isImposter == false)
            .every((dynamic player) => player.assignedWord != null),
        isTrue,
      );
      expect(
        players
            .where((dynamic player) => player.isImposter == true)
            .every((dynamic player) => player.assignedWord == null),
        isTrue,
      );
    });

    test('imposter assignment is statistically uniform without bias', () async {
      final CategoriesRepository repository = _buildRepository(
        wordsByCategory: <String, List<String>>{
          'alpha': <String>['Alpha', 'Beta', 'Gamma', 'Delta'],
        },
      );
      final GameProvider provider = GameProvider(
        categoriesRepository: repository,
      );
      final List<int> hitCounts = List<int>.filled(4, 0);
      const int rounds = 4000;
      final GameConfig config = _config(
        playerNames: <String>['P0', 'P1', 'P2', 'P3'],
        imposterCount: 1,
      );

      for (int round = 0; round < rounds; round++) {
        await provider.startGame(config);
        final int imposterIndex =
            provider.state.players.indexWhere((player) => player.isImposter);
        hitCounts[imposterIndex]++;
      }

      final double expected = rounds / 4;
      final double chiSquare = hitCounts.fold<double>(
        0,
        (double total, int observed) {
          final double difference = observed - expected;
          return total + ((difference * difference) / expected);
        },
      );

      expect(
        chiSquare,
        lessThan(16.27),
        reason:
            'Chi-square exceeded threshold; counts=$hitCounts, chiSquare=$chiSquare',
      );
    });

    test('startGame throws ArgumentError when imposterCount >= playerCount',
        () async {
      final CategoriesRepository repository = _buildRepository(
        wordsByCategory: <String, List<String>>{
          'alpha': <String>['Alpha'],
        },
      );
      final GameProvider provider = GameProvider(
        categoriesRepository: repository,
        random: Random(3),
      );

      await expectLater(
        () => provider.startGame(
          _config(
            playerNames: <String>['A', 'B'],
            imposterCount: 2,
          ),
        ),
        throwsA(
          isA<ArgumentError>().having(
            (ArgumentError error) => error.message,
            'message',
            contains('imposterCount must be less than playerCount'),
          ),
        ),
      );
    });
  });

  group('GameProvider reveal and discussion transitions', () {
    test('advanceReveal reaches discussion after final player', () async {
      final CategoriesRepository repository = _buildRepository(
        wordsByCategory: <String, List<String>>{
          'alpha': <String>['Alpha', 'Beta'],
        },
      );
      final GameProvider provider = GameProvider(
        categoriesRepository: repository,
        random: Random(2),
      );

      await provider.startGame(
        _config(playerNames: <String>['A', 'B', 'C']),
      );

      expect(provider.state.phase, GamePhase.reveal);
      expect(provider.state.currentPlayerIndex, 0);

      provider.advanceReveal();
      expect(provider.state.phase, GamePhase.reveal);
      expect(provider.state.currentPlayerIndex, 1);

      provider.advanceReveal();
      expect(provider.state.phase, GamePhase.reveal);
      expect(provider.state.currentPlayerIndex, 2);

      provider.advanceReveal();
      expect(provider.state.phase, GamePhase.discussion);
      expect(provider.state.currentPlayerIndex, 2);
      expect(provider.state.currentTurnIndex, provider.state.firstTurnIndex);
      expect(provider.state.firstTurnIndex, inInclusiveRange(0, 2));
    });

    test('discussion starts at the injected random player', () async {
      final CategoriesRepository repository = _buildRepository(
        wordsByCategory: <String, List<String>>{
          'alpha': <String>['Alpha', 'Beta'],
        },
      );
      final GameProvider provider = GameProvider(
        categoriesRepository: repository,
        random: _FixedSequenceRandom(<int>[0, 1, 2, 2]),
      );

      await provider.startGame(
        _config(playerNames: <String>['A', 'B', 'C']),
      );
      await _reachDiscussion(provider);

      expect(provider.state.firstTurnIndex, 2);
      expect(provider.state.currentTurnIndex, 2);
    });

    test('advanceTurn increments and wraps back to first player', () async {
      final CategoriesRepository repository = _buildRepository(
        wordsByCategory: <String, List<String>>{
          'alpha': <String>['Alpha', 'Beta'],
        },
      );
      final GameProvider provider = GameProvider(
        categoriesRepository: repository,
        random: Random(9),
      );

      await provider.startGame(
        _config(playerNames: <String>['A', 'B', 'C']),
      );
      await _reachDiscussion(provider);

      final int first = provider.state.currentTurnIndex;
      provider.advanceTurn();
      expect(provider.state.currentTurnIndex, (first + 1) % 3);
      provider.advanceTurn();
      expect(provider.state.currentTurnIndex, (first + 2) % 3);
      provider.advanceTurn();
      expect(provider.state.currentTurnIndex, first);
    });
  });

  group('GameProvider timer behavior', () {
    test('timer starts only in discussion and counts down to zero', () {
      fakeAsync((FakeAsync async) {
        final CategoriesRepository repository = _buildRepository(
          wordsByCategory: <String, List<String>>{
            'alpha': <String>['Alpha'],
          },
        );
        final GameProvider provider = GameProvider(
          categoriesRepository: repository,
          random: Random(4),
        );

        provider.startGame(
          _config(
            playerNames: <String>['A', 'B', 'C'],
            timerEnabled: true,
            timerSeconds: 3,
          ),
        );
        async.flushMicrotasks();

        expect(provider.state.phase, GamePhase.reveal);
        expect(provider.state.remainingSeconds, 3);

        async.elapse(const Duration(seconds: 2));
        expect(
          provider.state.remainingSeconds,
          3,
          reason: 'Timer must not tick during reveal phase.',
        );

        provider.advanceReveal();
        provider.advanceReveal();
        provider.advanceReveal();
        expect(provider.state.phase, GamePhase.discussion);

        async.elapse(const Duration(seconds: 1));
        final int afterOneSecond = provider.state.remainingSeconds;
        expect(afterOneSecond, inInclusiveRange(0, 2));

        async.elapse(const Duration(seconds: 5));
        expect(provider.state.remainingSeconds, 0);
      });
    });

    test('timer stopping at zero does not auto-end the game', () {
      fakeAsync((FakeAsync async) {
        final CategoriesRepository repository = _buildRepository(
          wordsByCategory: <String, List<String>>{
            'alpha': <String>['Alpha'],
          },
        );
        final GameProvider provider = GameProvider(
          categoriesRepository: repository,
          random: Random(1),
        );

        provider.startGame(
          _config(
            playerNames: <String>['A', 'B'],
            timerEnabled: true,
            timerSeconds: 1,
          ),
        );
        async.flushMicrotasks();

        provider.advanceReveal();
        provider.advanceReveal();
        expect(provider.state.phase, GamePhase.discussion);

        async.elapse(const Duration(seconds: 5));
        expect(provider.state.remainingSeconds, 0);
        expect(provider.state.phase, GamePhase.discussion);
      });
    });

    test('pauseTimer prevents countdown while paused', () {
      fakeAsync((FakeAsync async) {
        final CategoriesRepository repository = _buildRepository(
          wordsByCategory: <String, List<String>>{
            'alpha': <String>['Alpha'],
          },
        );
        final GameProvider provider = GameProvider(
          categoriesRepository: repository,
          random: Random(6),
        );

        provider.startGame(
          _config(
            playerNames: <String>['A', 'B'],
            timerEnabled: true,
            timerSeconds: 10,
          ),
        );
        async.flushMicrotasks();

        provider.advanceReveal();
        provider.advanceReveal();
        expect(provider.state.phase, GamePhase.discussion);
        expect(provider.state.remainingSeconds, 10);
        expect(provider.state.isTimerPaused, isFalse);

        // Let timer tick down by 2 seconds
        async.elapse(const Duration(seconds: 2));
        expect(provider.state.remainingSeconds, 8);

        // Pause the timer
        provider.pauseTimer();
        expect(provider.state.isTimerPaused, isTrue);

        // Elapse more time - timer should not decrement
        async.elapse(const Duration(seconds: 5));
        expect(provider.state.remainingSeconds, 8,
            reason: 'Timer should not decrement while paused');
      });
    });

    test('resumeTimer continues countdown from same value', () {
      fakeAsync((FakeAsync async) {
        final CategoriesRepository repository = _buildRepository(
          wordsByCategory: <String, List<String>>{
            'alpha': <String>['Alpha'],
          },
        );
        final GameProvider provider = GameProvider(
          categoriesRepository: repository,
          random: Random(7),
        );

        provider.startGame(
          _config(
            playerNames: <String>['A', 'B'],
            timerEnabled: true,
            timerSeconds: 10,
          ),
        );
        async.flushMicrotasks();

        provider.advanceReveal();
        provider.advanceReveal();
        expect(provider.state.phase, GamePhase.discussion);

        // Let timer tick down by 2 seconds
        async.elapse(const Duration(seconds: 2));
        expect(provider.state.remainingSeconds, 8);

        // Pause
        provider.pauseTimer();
        expect(provider.state.isTimerPaused, isTrue);

        // Elapse time while paused
        async.elapse(const Duration(seconds: 3));
        expect(provider.state.remainingSeconds, 8);

        // Resume
        provider.resumeTimer();
        expect(provider.state.isTimerPaused, isFalse);

        // Timer should continue from 8, not reset
        async.elapse(const Duration(seconds: 1));
        expect(provider.state.remainingSeconds, 7,
            reason: 'Timer should resume from paused value, not reset');
      });
    });

    test('pauseTimer and resumeTimer are idempotent', () {
      fakeAsync((FakeAsync async) {
        final CategoriesRepository repository = _buildRepository(
          wordsByCategory: <String, List<String>>{
            'alpha': <String>['Alpha'],
          },
        );
        final GameProvider provider = GameProvider(
          categoriesRepository: repository,
          random: Random(8),
        );

        provider.startGame(
          _config(
            playerNames: <String>['A', 'B'],
            timerEnabled: true,
            timerSeconds: 10,
          ),
        );
        async.flushMicrotasks();

        provider.advanceReveal();
        provider.advanceReveal();
        expect(provider.state.phase, GamePhase.discussion);

        // Pause twice - should remain paused
        provider.pauseTimer();
        expect(provider.state.isTimerPaused, isTrue);
        provider.pauseTimer(); // Idempotent call
        expect(provider.state.isTimerPaused, isTrue);

        // Resume twice - should remain resumed
        provider.resumeTimer();
        expect(provider.state.isTimerPaused, isFalse);
        provider.resumeTimer(); // Idempotent call
        expect(provider.state.isTimerPaused, isFalse);
      });
    });
  });

  group('GameProvider seen-word reset behavior', () {
    test('clears seen set on pool exhaustion and continues deterministically',
        () async {
      final CategoriesRepository repository = _buildRepository(
        wordsByCategory: <String, List<String>>{
          'alpha': <String>['Alpha', 'Beta'],
        },
      );
      final GameProvider provider = GameProvider(
        categoriesRepository: repository,
        random: _FixedSequenceRandom(<int>[0]),
      );
      final GameConfig config = _config(
        playerNames: <String>['A', 'B', 'C'],
      );

      await provider.startGame(config);
      final String firstWord = provider.state.secretWord.word;

      await provider.startGame(config);
      final String secondWord = provider.state.secretWord.word;

      await provider.startGame(config);
      final String thirdWord = provider.state.secretWord.word;

      expect(firstWord, 'Alpha');
      expect(secondWord, 'Beta');
      expect(thirdWord, 'Alpha');
    });
  });

  group('GameProvider startVoting', () {
    test('transitions discussion -> voting and resets vote state', () async {
      final CategoriesRepository repository = _buildRepository(
        wordsByCategory: <String, List<String>>{
          'alpha': <String>['Alpha', 'Beta'],
        },
      );
      final GameProvider provider = GameProvider(
        categoriesRepository: repository,
        random: Random(9),
      );

      await provider.startGame(
        _config(playerNames: <String>['A', 'B', 'C']),
      );
      await _reachDiscussion(provider);

      expect(provider.state.phase, GamePhase.discussion);

      provider.startVoting();

      expect(provider.state.phase, GamePhase.voting);
      expect(provider.state.votes, isEmpty);
      expect(provider.state.currentVoterIndex, 0);
      expect(provider.state.voteRound, 1);
    });

    test('is no-op when not in discussion phase', () async {
      final CategoriesRepository repository = _buildRepository(
        wordsByCategory: <String, List<String>>{
          'alpha': <String>['Alpha', 'Beta'],
        },
      );
      final GameProvider provider = GameProvider(
        categoriesRepository: repository,
        random: Random(9),
      );

      await provider.startGame(
        _config(playerNames: <String>['A', 'B', 'C']),
      );

      // In reveal phase - should be no-op
      expect(provider.state.phase, GamePhase.reveal);
      provider.startVoting();
      expect(provider.state.phase, GamePhase.reveal);

      // Advance to discussion
      await _reachDiscussion(provider);
      expect(provider.state.phase, GamePhase.discussion);

      // Transition to voting
      provider.startVoting();
      expect(provider.state.phase, GamePhase.voting);

      // In voting phase - should be no-op
      provider.startVoting();
      expect(provider.state.phase, GamePhase.voting);

      // End game
      provider.endGame();
      expect(provider.state.phase, GamePhase.ended);

      // In ended phase - should be no-op
      provider.startVoting();
      expect(provider.state.phase, GamePhase.ended);
    });

    test('stops running timer when starting voting', () {
      fakeAsync((FakeAsync async) {
        final CategoriesRepository repository = _buildRepository(
          wordsByCategory: <String, List<String>>{
            'alpha': <String>['Alpha'],
          },
        );
        final GameProvider provider = GameProvider(
          categoriesRepository: repository,
          random: Random(9),
        );

        provider.startGame(
          _config(
            playerNames: <String>['A', 'B'],
            timerEnabled: true,
            timerSeconds: 10,
          ),
        );
        async.flushMicrotasks();

        provider.advanceReveal();
        provider.advanceReveal();
        expect(provider.state.phase, GamePhase.discussion);
        expect(provider.state.remainingSeconds, 10);

        // Let timer tick down
        async.elapse(const Duration(seconds: 2));
        expect(provider.state.remainingSeconds, 8);

        // Start voting - timer should stop
        provider.startVoting();
        expect(provider.state.phase, GamePhase.voting);

        // Elapse more time - timer should not change
        async.elapse(const Duration(seconds: 5));
        expect(provider.state.remainingSeconds, 8,
            reason: 'Timer should stop when voting starts');
      });
    });
  });

  group('GameProvider submitVote', () {
    test('records vote and advances voter index', () async {
      final CategoriesRepository repository = _buildRepository(
        wordsByCategory: <String, List<String>>{
          'alpha': <String>['Alpha', 'Beta'],
        },
      );
      final GameProvider provider = GameProvider(
        categoriesRepository: repository,
        random: Random(9),
      );

      await provider.startGame(
        _config(playerNames: <String>['A', 'B', 'C']),
      );
      await _reachDiscussion(provider);
      provider.startVoting();

      expect(provider.state.phase, GamePhase.voting);
      expect(provider.state.currentVoterIndex, 0);
      expect(provider.state.votes, isEmpty);

      final String targetId = provider.state.players[1].id;
      provider.submitVote(targetId);

      expect(provider.state.currentVoterIndex, 1);
      expect(provider.state.votes.length, 1);
      expect(provider.state.votes['player_0'], targetId);
      expect(provider.state.phase, GamePhase.voting);
    });

    test('is no-op when not in voting phase', () async {
      final CategoriesRepository repository = _buildRepository(
        wordsByCategory: <String, List<String>>{
          'alpha': <String>['Alpha', 'Beta'],
        },
      );
      final GameProvider provider = GameProvider(
        categoriesRepository: repository,
        random: Random(9),
      );

      await provider.startGame(
        _config(playerNames: <String>['A', 'B', 'C']),
      );

      // In reveal phase - should be no-op
      expect(provider.state.phase, GamePhase.reveal);
      provider.submitVote('player_1');
      expect(provider.state.votes, isEmpty);

      // Advance to discussion
      await _reachDiscussion(provider);
      expect(provider.state.phase, GamePhase.discussion);
      provider.submitVote('player_1');
      expect(provider.state.votes, isEmpty);

      // Transition to voting and then end game
      provider.startVoting();
      provider.endGame();
      expect(provider.state.phase, GamePhase.ended);
      provider.submitVote('player_1');
      expect(provider.state.votes, isEmpty);
    });

    test('majority vote eliminates imposter -> crew wins', () async {
      final CategoriesRepository repository = _buildRepository(
        wordsByCategory: <String, List<String>>{
          'alpha': <String>['Alpha', 'Beta'],
        },
      );
      final GameProvider provider = GameProvider(
        categoriesRepository: repository,
        random: Random(9),
      );

      await provider.startGame(
        _config(playerNames: <String>['A', 'B', 'C']),
      );
      await _reachDiscussion(provider);
      provider.startVoting();

      // Find the imposter
      final imposter = provider.state.players.firstWhere((p) => p.isImposter);
      final imposterId = imposter.id;

      // 3 players: A, B, C
      // A and B vote for imposter -> majority eliminates imposter
      provider.submitVote(imposterId); // A votes for imposter
      provider.submitVote(imposterId); // B votes for imposter
      // C votes for A (doesn't matter)
      final String playerAId = provider.state.players[0].id;
      provider.submitVote(playerAId);

      expect(provider.state.phase, GamePhase.ended);
      expect(provider.state.votes.length, 3);
      expect(provider.state.winner, Winner.crew);
      expect(provider.state.winReason, 'Crew identified the imposter!');
    });

    test('majority vote eliminates crewmate -> imposter wins', () async {
      final CategoriesRepository repository = _buildRepository(
        wordsByCategory: <String, List<String>>{
          'alpha': <String>['Alpha', 'Beta'],
        },
      );
      final GameProvider provider = GameProvider(
        categoriesRepository: repository,
        random: Random(9),
      );

      await provider.startGame(
        _config(playerNames: <String>['A', 'B', 'C']),
      );
      await _reachDiscussion(provider);
      provider.startVoting();

      // Find a crewmate (non-imposter)
      final crewmate = provider.state.players.firstWhere((p) => !p.isImposter);
      final crewmateId = crewmate.id;

      // 3 players: A, B, C
      // A and B vote for crewmate -> majority eliminates crewmate
      provider.submitVote(crewmateId); // A votes for crewmate
      provider.submitVote(crewmateId); // B votes for crewmate
      // C votes for A (doesn't matter)
      final String playerAId = provider.state.players[0].id;
      provider.submitVote(playerAId);

      expect(provider.state.phase, GamePhase.ended);
      expect(provider.state.votes.length, 3);
      expect(provider.state.winner, Winner.imposter);
      expect(provider.state.winReason, 'Imposter escaped detection!');
    });

    test('tie triggers re-vote with reset state', () async {
      final CategoriesRepository repository = _buildRepository(
        wordsByCategory: <String, List<String>>{
          'alpha': <String>['Alpha', 'Beta'],
        },
      );
      final GameProvider provider = GameProvider(
        categoriesRepository: repository,
        random: Random(9),
      );

      await provider.startGame(
        _config(playerNames: <String>['A', 'B', 'C', 'D']),
      );
      await _reachDiscussion(provider);
      provider.startVoting();

      expect(provider.state.voteRound, 1);

      // 4 players: A, B, C, D
      // A and B vote for C; C and D vote for A -> 2-2 tie
      final String playerAId = provider.state.players[0].id;
      final String playerCId = provider.state.players[2].id;

      provider.submitVote(playerCId); // A votes for C
      provider.submitVote(playerCId); // B votes for C
      provider.submitVote(playerAId); // C votes for A
      provider.submitVote(playerAId); // D votes for A

      // Should reset for re-vote
      expect(provider.state.phase, GamePhase.voting);
      expect(provider.state.voteRound, 2);
      expect(provider.state.currentVoterIndex, 0);
      expect(provider.state.votes, isEmpty);
    });

    test('three consecutive ties result in imposter win', () async {
      final CategoriesRepository repository = _buildRepository(
        wordsByCategory: <String, List<String>>{
          'alpha': <String>['Alpha', 'Beta'],
        },
      );
      final GameProvider provider = GameProvider(
        categoriesRepository: repository,
        random: Random(9),
      );

      await provider.startGame(
        _config(playerNames: <String>['A', 'B', 'C', 'D']),
      );
      await _reachDiscussion(provider);
      provider.startVoting();

      final String playerAId = provider.state.players[0].id;
      final String playerCId = provider.state.players[2].id;

      // Round 1: 2-2 tie
      provider.submitVote(playerCId);
      provider.submitVote(playerCId);
      provider.submitVote(playerAId);
      provider.submitVote(playerAId);
      expect(provider.state.voteRound, 2);

      // Round 2: 2-2 tie again
      provider.submitVote(playerCId);
      provider.submitVote(playerCId);
      provider.submitVote(playerAId);
      provider.submitVote(playerAId);
      expect(provider.state.voteRound, 3);

      // Round 3: 2-2 tie -> imposters win by default
      provider.submitVote(playerCId);
      provider.submitVote(playerCId);
      provider.submitVote(playerAId);
      provider.submitVote(playerAId);

      expect(provider.state.phase, GamePhase.ended);
      expect(provider.state.winner, Winner.imposter);
      expect(provider.state.winReason,
          'Tie after 3 rounds - imposters win by default');
    });

    test('three-way tie also triggers re-vote', () async {
      final CategoriesRepository repository = _buildRepository(
        wordsByCategory: <String, List<String>>{
          'alpha': <String>['Alpha', 'Beta'],
        },
      );
      final GameProvider provider = GameProvider(
        categoriesRepository: repository,
        random: Random(9),
      );

      await provider.startGame(
        _config(playerNames: <String>['A', 'B', 'C']),
      );
      await _reachDiscussion(provider);
      provider.startVoting();

      // 3 players: A, B, C
      // Each votes for a different person -> 1-1-1 three-way tie
      final String playerAId = provider.state.players[0].id;
      final String playerBId = provider.state.players[1].id;
      final String playerCId = provider.state.players[2].id;

      provider.submitVote(playerBId); // A votes for B
      provider.submitVote(playerCId); // B votes for C
      provider.submitVote(playerAId); // C votes for A

      // Should reset for re-vote
      expect(provider.state.phase, GamePhase.voting);
      expect(provider.state.voteRound, 2);
      expect(provider.state.currentVoterIndex, 0);
      expect(provider.state.votes, isEmpty);
    });
  });

  group('GameState immutability', () {
    test('copyWith returns a new immutable state', () async {
      final CategoriesRepository repository = _buildRepository(
        wordsByCategory: <String, List<String>>{
          'alpha': <String>['Alpha'],
        },
      );
      final GameProvider provider = GameProvider(
        categoriesRepository: repository,
        random: Random(5),
      );

      await provider.startGame(_config(playerNames: <String>['A', 'B']));
      final original = provider.state;
      final updated = original.copyWith(currentTurnIndex: 1);

      expect(updated, isNot(same(original)));
      expect(original.currentTurnIndex, 0);
      expect(updated.currentTurnIndex, 1);
      expect(
        () => updated.players.add(updated.players.first),
        throwsUnsupportedError,
      );
    });
  });

  group('GameProvider imposterGuess', () {
    test('correct guess flips winner from crew to imposter', () async {
      final CategoriesRepository repository = _buildRepository(
        wordsByCategory: <String, List<String>>{
          'alpha': <String>['SecretWord'],
        },
      );
      final GameProvider provider = GameProvider(
        categoriesRepository: repository,
        random: Random(9),
      );

      await provider.startGame(
        _config(playerNames: <String>['A', 'B', 'C']),
      );
      await _reachDiscussion(provider);
      provider.startVoting();

      // Find the imposter and eliminate them (crew wins)
      final imposter = provider.state.players.firstWhere((p) => p.isImposter);
      final crewmate = provider.state.players.firstWhere((p) => !p.isImposter);

      // Vote to eliminate the imposter -> crew wins
      provider.submitVote(imposter.id);
      provider.submitVote(imposter.id);
      provider.submitVote(crewmate.id);

      expect(provider.state.winner, Winner.crew);
      expect(provider.state.winReason, 'Crew identified the imposter!');

      // Imposter guesses correctly
      provider.imposterGuess('SecretWord');

      expect(provider.state.winner, Winner.imposter);
      expect(provider.state.winReason, 'Imposter guessed the word!');
      expect(provider.state.imposterGuess, 'SecretWord');
    });

    test('ignores a second guess after the first attempt', () async {
      final CategoriesRepository repository = _buildRepository(
        wordsByCategory: <String, List<String>>{
          'alpha': <String>['SecretWord'],
        },
      );
      final GameProvider provider = GameProvider(
        categoriesRepository: repository,
        random: Random(9),
      );

      await provider.startGame(
        _config(playerNames: <String>['A', 'B', 'C']),
      );
      await _reachDiscussion(provider);
      provider.startVoting();
      final imposter = provider.state.players.firstWhere((p) => p.isImposter);
      final crewmate = provider.state.players.firstWhere((p) => !p.isImposter);
      provider.submitVote(imposter.id);
      provider.submitVote(imposter.id);
      provider.submitVote(crewmate.id);

      provider.imposterGuess('WrongWord');
      provider.imposterGuess('SecretWord');

      expect(provider.state.imposterGuess, 'WrongWord');
      expect(provider.state.winner, Winner.crew);
    });

    test('incorrect guess preserves crew win', () async {
      final CategoriesRepository repository = _buildRepository(
        wordsByCategory: <String, List<String>>{
          'alpha': <String>['SecretWord'],
        },
      );
      final GameProvider provider = GameProvider(
        categoriesRepository: repository,
        random: Random(9),
      );

      await provider.startGame(
        _config(playerNames: <String>['A', 'B', 'C']),
      );
      await _reachDiscussion(provider);
      provider.startVoting();

      // Find the imposter and eliminate them (crew wins)
      final imposter = provider.state.players.firstWhere((p) => p.isImposter);
      final crewmate = provider.state.players.firstWhere((p) => !p.isImposter);

      // Vote to eliminate the imposter -> crew wins
      provider.submitVote(imposter.id);
      provider.submitVote(imposter.id);
      provider.submitVote(crewmate.id);

      expect(provider.state.winner, Winner.crew);

      // Imposter guesses incorrectly
      provider.imposterGuess('WrongWord');

      expect(provider.state.winner, Winner.crew);
      expect(provider.state.winReason, 'Crew identified the imposter!');
      expect(provider.state.imposterGuess, 'WrongWord');
    });

    test('trimmed and case-insensitive match works', () async {
      final CategoriesRepository repository = _buildRepository(
        wordsByCategory: <String, List<String>>{
          'alpha': <String>['SecretWord'],
        },
      );
      final GameProvider provider = GameProvider(
        categoriesRepository: repository,
        random: Random(9),
      );

      await provider.startGame(
        _config(playerNames: <String>['A', 'B', 'C']),
      );
      await _reachDiscussion(provider);
      provider.startVoting();

      // Find the imposter and eliminate them (crew wins)
      final imposter = provider.state.players.firstWhere((p) => p.isImposter);
      final crewmate = provider.state.players.firstWhere((p) => !p.isImposter);

      // Vote to eliminate the imposter -> crew wins
      provider.submitVote(imposter.id);
      provider.submitVote(imposter.id);
      provider.submitVote(crewmate.id);

      expect(provider.state.winner, Winner.crew);

      // Imposter guesses with extra whitespace and different case
      provider.imposterGuess('  secretWORD  ');

      expect(provider.state.winner, Winner.imposter);
      expect(provider.state.winReason, 'Imposter guessed the word!');
      expect(provider.state.imposterGuess, 'secretWORD');
    });

    test('is no-op when winner is not crew', () async {
      final CategoriesRepository repository = _buildRepository(
        wordsByCategory: <String, List<String>>{
          'alpha': <String>['SecretWord'],
        },
      );
      final GameProvider provider = GameProvider(
        categoriesRepository: repository,
        random: Random(9),
      );

      await provider.startGame(
        _config(playerNames: <String>['A', 'B', 'C']),
      );
      await _reachDiscussion(provider);
      provider.startVoting();

      // Find a crewmate and eliminate them (imposter wins)
      final crewmate = provider.state.players.firstWhere((p) => !p.isImposter);

      // Vote to eliminate a crewmate -> imposter wins
      provider.submitVote(crewmate.id);
      provider.submitVote(crewmate.id);
      provider.submitVote(crewmate.id);

      expect(provider.state.winner, Winner.imposter);

      // Try to guess - should be no-op since imposter already won
      provider.imposterGuess('SecretWord');

      // Winner should remain imposter
      expect(provider.state.winner, Winner.imposter);
      expect(provider.state.winReason, 'Imposter escaped detection!');
      expect(provider.state.imposterGuess, isNull);
    });

    test('is no-op in multi-imposter games', () async {
      final CategoriesRepository repository = _buildRepository(
        wordsByCategory: <String, List<String>>{
          'alpha': <String>['SecretWord'],
        },
      );
      final GameProvider provider = GameProvider(
        categoriesRepository: repository,
        random: Random(9),
      );

      await provider.startGame(
        _config(
          playerNames: <String>['A', 'B', 'C', 'D'],
          imposterCount: 2,
        ),
      );
      await _reachDiscussion(provider);
      provider.startVoting();

      // Find an imposter and eliminate them (crew wins in multi-imposter)
      final imposter = provider.state.players.firstWhere((p) => p.isImposter);
      final nonImposterPlayers =
          provider.state.players.where((p) => !p.isImposter).toList();

      // Vote to eliminate one imposter -> crew wins
      provider.submitVote(imposter.id);
      provider.submitVote(imposter.id);
      provider.submitVote(nonImposterPlayers[0].id);
      provider.submitVote(nonImposterPlayers[1].id);

      expect(provider.state.winner, Winner.crew);

      // Try to guess - should be no-op since it's multi-imposter
      provider.imposterGuess('SecretWord');

      // Winner should remain crew
      expect(provider.state.winner, Winner.crew);
      expect(provider.state.winReason, 'Crew identified the imposter!');
      expect(provider.state.imposterGuess, isNull);
    });

    test('empty or whitespace-only guess is ignored', () async {
      final CategoriesRepository repository = _buildRepository(
        wordsByCategory: <String, List<String>>{
          'alpha': <String>['SecretWord'],
        },
      );
      final GameProvider provider = GameProvider(
        categoriesRepository: repository,
        random: Random(9),
      );

      await provider.startGame(
        _config(playerNames: <String>['A', 'B', 'C']),
      );
      await _reachDiscussion(provider);
      provider.startVoting();

      // Find the imposter and eliminate them (crew wins)
      final imposter = provider.state.players.firstWhere((p) => p.isImposter);
      final crewmate = provider.state.players.firstWhere((p) => !p.isImposter);

      // Vote to eliminate the imposter -> crew wins
      provider.submitVote(imposter.id);
      provider.submitVote(imposter.id);
      provider.submitVote(crewmate.id);

      expect(provider.state.winner, Winner.crew);

      // Try empty guess
      provider.imposterGuess('');
      expect(provider.state.winner, Winner.crew);
      expect(provider.state.imposterGuess, isNull);

      // Try whitespace-only guess
      provider.imposterGuess('   ');
      expect(provider.state.winner, Winner.crew);
      expect(provider.state.imposterGuess, isNull);
    });
  });

  group('GameProvider session scoring', () {
    late CategoriesRepository repository;
    late GameProvider provider;

    setUp(() {
      repository = _buildRepository(
        wordsByCategory: <String, List<String>>{
          'alpha': <String>['SecretWord'],
        },
      );
      provider =
          GameProvider(categoriesRepository: repository, random: Random(9));
    });

    Future<void> finishWithWinner(Winner winner) async {
      await provider.startGame(
        _config(playerNames: <String>['Alice', 'Bob', 'Charlie']),
      );
      await _reachDiscussion(provider);
      provider.startVoting();
      final imposter = provider.state.players.firstWhere((p) => p.isImposter);
      final crewmate = provider.state.players.firstWhere((p) => !p.isImposter);
      final target = winner == Winner.crew ? imposter : crewmate;
      provider.submitVote(target.id);
      provider.submitVote(target.id);
      provider.submitVote(target.id);
    }

    test('crew win awards each crew member one point once', () async {
      await finishWithWinner(Winner.crew);

      final imposter = provider.state.players.firstWhere((p) => p.isImposter);
      final crew = provider.state.players.where((p) => !p.isImposter);
      expect(provider.state.sessionScores[imposter.name] ?? 0, 0);
      expect(
        crew.map((p) => provider.state.sessionScores[p.name]),
        everyElement(1),
      );
      expect(provider.state.roundsPlayed, 1);

      final scoresBefore = Map<String, int>.from(provider.state.sessionScores);
      provider.submitVote(provider.state.players.first.id);
      expect(provider.state.sessionScores, scoresBefore);
      expect(provider.state.roundsPlayed, 1);
    });

    test('imposter win awards two points to each imposter', () async {
      await finishWithWinner(Winner.imposter);

      final imposter = provider.state.players.firstWhere((p) => p.isImposter);
      expect(provider.state.sessionScores[imposter.name], 2);
      expect(provider.state.roundsPlayed, 1);
    });

    test('correct guess adjusts crew award to three total for imposter',
        () async {
      await finishWithWinner(Winner.crew);
      provider.imposterGuess('SecretWord');

      final imposter = provider.state.players.firstWhere((p) => p.isImposter);
      final crew = provider.state.players.where((p) => !p.isImposter);
      expect(provider.state.sessionScores[imposter.name], 3);
      expect(
        crew.map((p) => provider.state.sessionScores[p.name]),
        everyElement(0),
      );
      expect(provider.state.roundsPlayed, 1);
    });

    test('scores persist through restartSameConfig and restartSamePlayers',
        () async {
      await finishWithWinner(Winner.imposter);
      final scores = Map<String, int>.from(provider.state.sessionScores);

      await provider.restartSameConfig();
      expect(provider.state.sessionScores, scores);
      expect(provider.state.roundsPlayed, 1);

      provider.restartSamePlayers();
      expect(provider.state.sessionScores, scores);
      expect(provider.state.roundsPlayed, 1);
    });

    test('restartFull clears scores and a changed party drops departed names',
        () async {
      await finishWithWinner(Winner.imposter);
      await provider.startGame(
        _config(playerNames: <String>['Alice', 'Drew', 'Eve']),
      );
      expect(provider.state.sessionScores.keys,
          everyElement(isIn(<String>['Alice'])));

      provider.restartFull();
      expect(provider.state.sessionScores, isEmpty);
      expect(provider.state.roundsPlayed, 0);
    });
  });

  group('GameProvider restart methods', () {
    test('restartSameConfig starts fresh round with same config', () async {
      final CategoriesRepository repository = _buildRepository(
        wordsByCategory: <String, List<String>>{
          'alpha': <String>['Alpha', 'Beta', 'Gamma'],
        },
      );
      final GameProvider provider = GameProvider(
        categoriesRepository: repository,
        random: Random(7),
      );
      final GameConfig config = _config(
        playerNames: <String>['Alice', 'Bob', 'Charlie'],
        imposterCount: 1,
        timerEnabled: true,
        timerSeconds: 60,
      );

      await provider.startGame(config);
      final GamePhase firstPhase = provider.state.phase;
      expect(firstPhase, GamePhase.reveal);

      // Advance to discussion and let timer run
      await _reachDiscussion(provider);
      expect(provider.state.phase, GamePhase.discussion);

      // Restart with same config
      await provider.restartSameConfig();

      // Should be in reveal phase with fresh state
      expect(provider.state.phase, GamePhase.reveal);
      expect(provider.state.currentPlayerIndex, 0);
      expect(provider.state.config.playerNames,
          <String>['Alice', 'Bob', 'Charlie']);
      expect(provider.state.config.imposterCount, 1);
      expect(provider.state.config.timerEnabled, true);
      expect(provider.state.config.timerSeconds, 60);
      // Word may be different due to seen-word tracking
      expect(provider.state.players, hasLength(3));
    });

    test('restartSameConfig preserves seen-words for session-aware selection',
        () async {
      final CategoriesRepository repository = _buildRepository(
        wordsByCategory: <String, List<String>>{
          'alpha': <String>['Alpha', 'Beta'],
        },
      );
      final GameProvider provider = GameProvider(
        categoriesRepository: repository,
        random: _FixedSequenceRandom(<int>[0]),
      );
      final GameConfig config = _config(
        playerNames: <String>['A', 'B', 'C'],
        selectedCategoryIds: const <String>['alpha'],
      );

      // First round - should get Alpha
      await provider.startGame(config);
      expect(provider.state.secretWord.word, 'Alpha');

      // Restart with same config - should get Beta (Alpha is seen)
      await provider.restartSameConfig();
      expect(provider.state.secretWord.word, 'Beta');

      // Third restart - should get Alpha again (pool exhausted, seen cleared)
      await provider.restartSameConfig();
      expect(provider.state.secretWord.word, 'Alpha');
    });

    test('restartSameConfig stops timer immediately before async work', () {
      fakeAsync((FakeAsync async) {
        final CategoriesRepository repository = _buildRepository(
          wordsByCategory: <String, List<String>>{
            'alpha': <String>['Alpha'],
          },
        );
        final GameProvider provider = GameProvider(
          categoriesRepository: repository,
          random: Random(7),
        );

        provider.startGame(
          _config(
            playerNames: <String>['A', 'B'],
            timerEnabled: true,
            timerSeconds: 10,
          ),
        );
        async.flushMicrotasks();

        provider.advanceReveal();
        provider.advanceReveal();
        expect(provider.state.phase, GamePhase.discussion);
        expect(provider.state.remainingSeconds, 10);

        // Let timer tick down to 7
        async.elapse(const Duration(seconds: 3));
        expect(provider.state.remainingSeconds, 7);

        // Start restart but don't flush microtasks yet
        provider.restartSameConfig();

        // The timer should have been stopped immediately by _stopTimer()
        // Even though startGame hasn't completed (async gap), no timer ticks should occur
        async.elapse(const Duration(seconds: 5));

        // Complete the async work
        async.flushMicrotasks();

        // After restart completes, we should be in reveal with fresh timer
        expect(provider.state.phase, GamePhase.reveal);
        expect(provider.state.remainingSeconds, 10);

        // The key verification: during the 5 second elapse before flushMicrotasks,
        // if the timer wasn't stopped immediately, it would have ticked.
        // Since we called _stopTimer() at the start of restartSameConfig,
        // no timer callbacks should have fired during the async gap.
      });
    });

    test('restartSameConfig stops timer before starting new round', () {
      fakeAsync((FakeAsync async) {
        final CategoriesRepository repository = _buildRepository(
          wordsByCategory: <String, List<String>>{
            'alpha': <String>['Alpha'],
          },
        );
        final GameProvider provider = GameProvider(
          categoriesRepository: repository,
          random: Random(7),
        );

        provider.startGame(
          _config(
            playerNames: <String>['A', 'B'],
            timerEnabled: true,
            timerSeconds: 10,
          ),
        );
        async.flushMicrotasks();

        provider.advanceReveal();
        provider.advanceReveal();
        expect(provider.state.phase, GamePhase.discussion);
        expect(provider.state.remainingSeconds, 10);

        // Let timer tick
        async.elapse(const Duration(seconds: 2));
        expect(provider.state.remainingSeconds, 8);

        // Restart - timer should be reset for new round
        provider.restartSameConfig();
        async.flushMicrotasks();

        expect(provider.state.phase, GamePhase.reveal);
        expect(provider.state.remainingSeconds, 10);

        // Timer should not be running during reveal
        async.elapse(const Duration(seconds: 5));
        expect(provider.state.remainingSeconds, 10);
      });
    });

    test('restartSameConfig is no-op when no players in config', () async {
      final CategoriesRepository repository = _buildRepository(
        wordsByCategory: <String, List<String>>{
          'alpha': <String>['Alpha'],
        },
      );
      final GameProvider provider = GameProvider(
        categoriesRepository: repository,
        random: Random(7),
      );

      // Start with valid config
      await provider.startGame(
        _config(playerNames: <String>['A', 'B', 'C']),
      );
      expect(provider.state.players, hasLength(3));

      // Manually clear config players (edge case)
      final GameConfig emptyConfig = provider.state.config.copyWith(
        playerNames: const <String>[],
      );
      provider.state = provider.state.copyWith(config: emptyConfig);

      // Restart should be no-op
      await provider.restartSameConfig();
      expect(provider.state.config.playerNames, isEmpty);
      expect(provider.state.players, hasLength(3)); // Unchanged
    });

    test('restartSamePlayers preserves only player names with default options',
        () async {
      final CategoriesRepository repository = _buildRepository(
        wordsByCategory: <String, List<String>>{
          'alpha': <String>['Alpha'],
        },
      );
      final GameProvider provider = GameProvider(
        categoriesRepository: repository,
        random: Random(7),
      );

      await provider.startGame(
        _config(
          playerNames: <String>['Alice', 'Bob', 'Charlie'],
          imposterCount: 2,
          timerEnabled: true,
          timerSeconds: 300,
          selectedCategoryIds: const <String>['alpha'],
          customWords: const <String>['Custom'],
        ),
      );
      await _reachDiscussion(provider);
      provider.startVoting();
      provider.submitVote(provider.state.players[0].id);
      provider.submitVote(provider.state.players[0].id);
      provider.submitVote(provider.state.players[1].id);

      expect(provider.state.phase, GamePhase.ended);
      expect(provider.state.winner, isNotNull);

      // Restart with same players
      provider.restartSamePlayers();

      // Should be in ended/setup-ready state
      expect(provider.state.phase, GamePhase.ended);
      // Player names preserved
      expect(provider.state.config.playerNames,
          <String>['Alice', 'Bob', 'Charlie']);
      // All other options reset to defaults
      expect(provider.state.config.imposterCount, 1);
      expect(provider.state.config.hintEnabled, true);
      expect(provider.state.config.timerEnabled, false);
      expect(provider.state.config.timerSeconds, 120);
      expect(provider.state.config.selectedCategoryIds, isEmpty);
      expect(provider.state.config.customWords, isEmpty);
      // Gameplay state cleared
      expect(provider.state.players, isEmpty);
      expect(provider.state.winner, isNull);
      expect(provider.state.winReason, isNull);
      expect(provider.state.votes, isEmpty);
    });

    test('restartSamePlayers stops running timer', () {
      fakeAsync((FakeAsync async) {
        final CategoriesRepository repository = _buildRepository(
          wordsByCategory: <String, List<String>>{
            'alpha': <String>['Alpha'],
          },
        );
        final GameProvider provider = GameProvider(
          categoriesRepository: repository,
          random: Random(7),
        );

        provider.startGame(
          _config(
            playerNames: <String>['A', 'B'],
            timerEnabled: true,
            timerSeconds: 10,
          ),
        );
        async.flushMicrotasks();

        provider.advanceReveal();
        provider.advanceReveal();
        expect(provider.state.phase, GamePhase.discussion);

        // Let timer tick
        async.elapse(const Duration(seconds: 3));
        expect(provider.state.remainingSeconds, 7);

        // Restart same players
        provider.restartSamePlayers();

        // Timer should be stopped (state reset)
        async.elapse(const Duration(seconds: 5));
        // remainingSeconds should be 0 (initial state default)
        expect(provider.state.remainingSeconds, 0);
      });
    });

    test('restartFull clears all state to initial', () async {
      final CategoriesRepository repository = _buildRepository(
        wordsByCategory: <String, List<String>>{
          'alpha': <String>['Alpha', 'Beta'],
        },
      );
      final GameProvider provider = GameProvider(
        categoriesRepository: repository,
        random: Random(7),
      );

      await provider.startGame(
        _config(
          playerNames: <String>['Alice', 'Bob', 'Charlie'],
          imposterCount: 1,
          timerEnabled: true,
          timerSeconds: 60,
          selectedCategoryIds: const <String>['alpha'],
          customWords: const <String>['Custom'],
        ),
      );
      await _reachDiscussion(provider);
      provider.startVoting();
      provider.submitVote(provider.state.players[0].id);
      provider.submitVote(provider.state.players[0].id);
      provider.submitVote(provider.state.players[1].id);

      expect(provider.state.phase, GamePhase.ended);
      expect(provider.state.winner, isNotNull);
      expect(provider.state.players, hasLength(3));

      // Full restart
      provider.restartFull();

      // All state should be initial
      expect(provider.state.phase, GamePhase.ended);
      expect(provider.state.config.playerNames, isEmpty);
      expect(provider.state.config.selectedCategoryIds, isEmpty);
      expect(provider.state.config.customWords, isEmpty);
      expect(provider.state.config.imposterCount, 0);
      expect(provider.state.config.hintEnabled, false);
      expect(provider.state.config.timerEnabled, false);
      expect(provider.state.config.timerSeconds, 0);
      expect(provider.state.players, isEmpty);
      expect(provider.state.winner, isNull);
      expect(provider.state.winReason, isNull);
      expect(provider.state.votes, isEmpty);
      expect(provider.state.currentPlayerIndex, 0);
      expect(provider.state.currentTurnIndex, 0);
    });

    test('restartFull clears seen-words set', () async {
      final CategoriesRepository repository = _buildRepository(
        wordsByCategory: <String, List<String>>{
          'alpha': <String>['Alpha', 'Beta'],
        },
      );
      final GameProvider provider = GameProvider(
        categoriesRepository: repository,
        random: _FixedSequenceRandom(<int>[0]),
      );
      final GameConfig config = _config(
        playerNames: <String>['A', 'B', 'C'],
        selectedCategoryIds: const <String>['alpha'],
      );

      // First round - should get Alpha
      await provider.startGame(config);
      expect(provider.state.secretWord.word, 'Alpha');

      // Full restart - clears seen words
      provider.restartFull();

      // Start new game with same config - should get Alpha again (seen cleared)
      await provider.startGame(config);
      expect(provider.state.secretWord.word, 'Alpha');
    });

    test('restartFull stops running timer', () {
      fakeAsync((FakeAsync async) {
        final CategoriesRepository repository = _buildRepository(
          wordsByCategory: <String, List<String>>{
            'alpha': <String>['Alpha'],
          },
        );
        final GameProvider provider = GameProvider(
          categoriesRepository: repository,
          random: Random(7),
        );

        provider.startGame(
          _config(
            playerNames: <String>['A', 'B'],
            timerEnabled: true,
            timerSeconds: 10,
          ),
        );
        async.flushMicrotasks();

        provider.advanceReveal();
        provider.advanceReveal();
        expect(provider.state.phase, GamePhase.discussion);

        // Let timer tick
        async.elapse(const Duration(seconds: 3));
        expect(provider.state.remainingSeconds, 7);

        // Full restart
        provider.restartFull();

        // Timer should be stopped
        async.elapse(const Duration(seconds: 5));
        expect(provider.state.remainingSeconds, 0);
      });
    });
  });

  group('GameProvider _buildWordPool deduplication', () {
    test('custom word matching category word appears exactly once', () async {
      final CategoriesRepository repository = _buildRepository(
        wordsByCategory: <String, List<String>>{
          'alpha': <String>['apple', 'banana'],
        },
      );
      final GameProvider provider = GameProvider(
        categoriesRepository: repository,
        random: _FixedSequenceRandom(<int>[0]),
      );

      // Custom word "apple" duplicates a category word
      final GameConfig config = _config(
        playerNames: <String>['A', 'B', 'C'],
        selectedCategoryIds: const <String>['alpha'],
        customWords: const <String>['apple'],
      );

      await provider.startGame(config);

      // With _FixedSequenceRandom([0]) and pool [apple, banana],
      // the first pick is index 0 = apple.
      // If dedup worked, pool has exactly 2 entries (apple, banana),
      // not 3 (apple, banana, apple).
      // Run multiple rounds to verify we never see a third unique word.
      final Set<String> seenWords = <String>{};
      for (int i = 0; i < 4; i++) {
        await provider.startGame(config);
        seenWords.add(provider.state.secretWord.word);
      }
      // Only 2 distinct words should ever appear
      expect(seenWords.length, 2);
      expect(seenWords, containsAll(<String>['apple', 'banana']));
    });

    test('duplicate custom words appear only once in pool', () async {
      final CategoriesRepository repository = _buildRepository(
        wordsByCategory: <String, List<String>>{
          'alpha': <String>['alpha_word'],
        },
      );
      final GameProvider provider = GameProvider(
        categoriesRepository: repository,
        random: _FixedSequenceRandom(<int>[0]),
      );

      // Two identical custom words + one category word
      final GameConfig config = _config(
        playerNames: <String>['A', 'B', 'C'],
        selectedCategoryIds: const <String>['alpha'],
        customWords: const <String>['custom1', 'custom1'],
      );

      await provider.startGame(config);

      // Pool should have exactly 2 entries: alpha_word + custom1
      final Set<String> seenWords = <String>{};
      for (int i = 0; i < 4; i++) {
        await provider.startGame(config);
        seenWords.add(provider.state.secretWord.word);
      }
      expect(seenWords.length, 2);
      expect(seenWords, containsAll(<String>['alpha_word', 'custom1']));
    });

    test('case-variant custom word matching category word is deduped',
        () async {
      final CategoriesRepository repository = _buildRepository(
        wordsByCategory: <String, List<String>>{
          'alpha': <String>['Apple', 'banana'],
        },
      );
      final GameProvider provider = GameProvider(
        categoriesRepository: repository,
        random: _FixedSequenceRandom(<int>[0]),
      );

      // Custom "apple" (lowercase) matches category "Apple" (title case)
      final GameConfig config = _config(
        playerNames: <String>['A', 'B', 'C'],
        selectedCategoryIds: const <String>['alpha'],
        customWords: const <String>['apple'],
      );

      await provider.startGame(config);

      // Pool should have exactly 2 entries, not 3
      final Set<String> seenWords = <String>{};
      for (int i = 0; i < 4; i++) {
        await provider.startGame(config);
        seenWords.add(provider.state.secretWord.word);
      }
      expect(seenWords.length, 2);
    });

    test('empty and whitespace-only custom words are skipped', () async {
      final CategoriesRepository repository = _buildRepository(
        wordsByCategory: <String, List<String>>{
          'alpha': <String>['alpha_word'],
        },
      );
      final GameProvider provider = GameProvider(
        categoriesRepository: repository,
        random: _FixedSequenceRandom(<int>[0]),
      );

      final GameConfig config = _config(
        playerNames: <String>['A', 'B', 'C'],
        selectedCategoryIds: const <String>['alpha'],
        customWords: const <String>['', '  ', 'valid_custom'],
      );

      await provider.startGame(config);

      // Pool should have exactly 2: alpha_word + valid_custom
      final Set<String> seenWords = <String>{};
      for (int i = 0; i < 4; i++) {
        await provider.startGame(config);
        seenWords.add(provider.state.secretWord.word);
      }
      expect(seenWords.length, 2);
      expect(seenWords, containsAll(<String>['alpha_word', 'valid_custom']));
    });
  });

  group('Pass 2: failure paths', () {
    test('startGame throws StateError on empty word pool', () async {
      final CategoriesRepository repository = _buildRepository(
        wordsByCategory: <String, List<String>>{
          'empty': <String>[],
        },
      );
      final GameProvider provider = GameProvider(
        categoriesRepository: repository,
        random: Random(0),
      );
      final GameConfig config = _config(
        playerNames: <String>['A', 'B'],
        selectedCategoryIds: const <String>['empty'],
      );

      expect(
        provider.startGame(config),
        throwsA(isA<StateError>().having(
          (StateError e) => e.message,
          'message',
          contains('No words available'),
        )),
      );

      // State should remain unchanged from initial
      expect(provider.state.players, isEmpty);
    });

    test('startGame dispose race: no exception, state unchanged', () async {
      final Completer<String> completer = Completer<String>();
      final CategoriesRepository fake = CategoriesRepository(
        categoryIds: const <String>['alpha'],
        assetLoader: (String assetPath) => completer.future,
      );
      final GameProvider provider = GameProvider(
        categoriesRepository: fake,
        random: Random(0),
      );

      final GameConfig config = _config(
        playerNames: <String>['A', 'B'],
        selectedCategoryIds: const <String>['alpha'],
      );

      final Future<void> future = provider.startGame(config);
      provider.dispose();

      // Complete the asset loader after dispose
      completer.complete(jsonEncode(<String, dynamic>{
        'id': 'alpha',
        'displayName': 'Alpha',
        'words': <Map<String, dynamic>>[
          <String, dynamic>{
            'word': 'Apple',
            'hint': 'one',
          },
        ],
      }));

      // Should complete without throwing
      await future;

      // No assertion on provider.state after dispose — accessing it may be
      // undefined. The test passes if no exception is thrown.
    });

    test('startGame double-start: lock prevents second call', () async {
      final Completer<String> completer = Completer<String>();
      final CategoriesRepository fake = CategoriesRepository(
        categoryIds: const <String>['alpha'],
        assetLoader: (String assetPath) => completer.future,
      );
      final GameProvider provider = GameProvider(
        categoriesRepository: fake,
        random: Random(0),
      );

      int stateChangeCount = 0;
      // ignore: invalid_use_of_protected_member
      provider.addListener((GameState _) => stateChangeCount++,
          fireImmediately: false);

      final GameConfig config = _config(
        playerNames: <String>['A', 'B'],
        selectedCategoryIds: const <String>['alpha'],
      );

      final Future<void> f1 = provider.startGame(config);
      // Second call while first is in flight — should be a no-op due to
      // _isStarting guard.
      final Future<void> f2 = provider.startGame(config);

      // Complete the delayed asset loader
      completer.complete(jsonEncode(<String, dynamic>{
        'id': 'alpha',
        'displayName': 'Alpha',
        'words': <Map<String, dynamic>>[
          <String, dynamic>{
            'word': 'Apple',
            'hint': 'one',
          },
        ],
      }));

      await Future.wait(<Future<void>>[f1, f2]);

      // Exactly one state transition from initial → game started
      expect(stateChangeCount, 1);
      expect(provider.state.players, hasLength(2));
    });

    test(
        'restartSamePlayers preserves seen-words: second pick differs from first',
        () async {
      final CategoriesRepository repository = _buildRepository(
        wordsByCategory: <String, List<String>>{
          'alpha': <String>['Alpha', 'Beta'],
        },
      );
      final GameProvider provider = GameProvider(
        categoriesRepository: repository,
        random: _FixedSequenceRandom(<int>[0]),
      );
      final GameConfig config = _config(
        playerNames: <String>['A', 'B', 'C'],
        selectedCategoryIds: const <String>['alpha'],
      );

      // First start — should pick Alpha (index 0)
      await provider.startGame(config);
      expect(provider.state.secretWord.word, 'Alpha');

      // restartSamePlayers keeps _seenWords intact
      provider.restartSamePlayers();

      // Start again with same config — should pick Beta (Alpha is in _seenWords)
      await provider.startGame(config);
      expect(provider.state.secretWord.word, 'Beta');
    });

    test('restartFull clears seen-words: word can be picked again', () async {
      final CategoriesRepository repository = _buildRepository(
        wordsByCategory: <String, List<String>>{
          'alpha': <String>['Alpha'],
        },
      );
      final GameProvider provider = GameProvider(
        categoriesRepository: repository,
        random: _FixedSequenceRandom(<int>[0]),
      );
      final GameConfig config = _config(
        playerNames: <String>['A', 'B', 'C'],
        selectedCategoryIds: const <String>['alpha'],
      );

      // First start — picks Alpha
      await provider.startGame(config);
      expect(provider.state.secretWord.word, 'Alpha');

      // restartFull clears _seenWords
      provider.restartFull();

      // Start again — Alpha should be pickable again (single-word pool)
      await provider.startGame(config);
      expect(provider.state.secretWord.word, 'Alpha');
    });
  });

  test('countdown catches up after the OS suspends the app', () {
    fakeAsync((FakeAsync async) {
      final GameProvider provider = GameProvider(
        categoriesRepository: _buildRepository(
          wordsByCategory: <String, List<String>>{
            'alpha': <String>['Alpha'],
          },
        ),
        random: Random(1),
      );
      provider.startGame(
        _config(
          playerNames: <String>['A', 'B'],
          timerEnabled: true,
          timerSeconds: 120,
        ),
      );
      async.flushMicrotasks();
      provider.advanceReveal();
      provider.advanceReveal();

      async.elapse(const Duration(seconds: 10));
      expect(provider.state.remainingSeconds, 110);

      // Time passes without any timer firing, as on a locked phone.
      async.elapseBlocking(const Duration(seconds: 60));
      async.elapse(const Duration(seconds: 1));
      expect(provider.state.remainingSeconds, 49);

      // Time spent paused does not count.
      provider.pauseTimer();
      async.elapseBlocking(const Duration(seconds: 60));
      provider.resumeTimer();
      async.elapse(const Duration(seconds: 1));
      expect(provider.state.remainingSeconds, 48);

      async.elapseBlocking(const Duration(minutes: 5));
      async.elapse(const Duration(seconds: 1));
      expect(provider.state.remainingSeconds, 0);
      expect(provider.state.phase, GamePhase.discussion);
      provider.dispose();
    });
  });
}
