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
                'hints': <String>['h1-$word', 'h2-$word', 'h3-$word'],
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
      expect(provider.state.currentTurnIndex, 0);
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

      expect(provider.state.currentTurnIndex, 0);
      provider.advanceTurn();
      expect(provider.state.currentTurnIndex, 1);
      provider.advanceTurn();
      expect(provider.state.currentTurnIndex, 2);
      provider.advanceTurn();
      expect(provider.state.currentTurnIndex, 0);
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
}
