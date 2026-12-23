import 'package:better_imposter/features/categories/models/word_entry.dart';
import 'package:better_imposter/features/game/models/game_state.dart';
import 'package:better_imposter/features/game/models/player.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('GameState', () {
    group('initial', () {
      test('should have safe defaults for vote-related fields', () {
        final state = GameState.initial();

        expect(state.votes, isEmpty);
        expect(state.currentVoterIndex, 0);
        expect(state.voteRound, 1);
        expect(state.winner, isNull);
        expect(state.winReason, isNull);
        expect(state.imposterGuess, isNull);
      });

      test('should have safe defaults for existing fields', () {
        final state = GameState.initial();

        expect(state.players, isEmpty);
        expect(state.currentPlayerIndex, 0);
        expect(state.phase, GamePhase.ended);
        expect(state.currentTurnIndex, 0);
        expect(state.remainingSeconds, 0);
        expect(state.isTimerPaused, false);
      });
    });

    group('copyWith', () {
      test('should update votes', () {
        final state = GameState.initial();
        final newVotes = {'player_0': 'player_1', 'player_1': 'player_0'};

        final updated = state.copyWith(votes: newVotes);

        expect(updated.votes, newVotes);
        expect(updated.currentVoterIndex, state.currentVoterIndex);
      });

      test('should update currentVoterIndex', () {
        final state = GameState.initial();

        final updated = state.copyWith(currentVoterIndex: 2);

        expect(updated.currentVoterIndex, 2);
        expect(updated.votes, state.votes);
      });

      test('should update voteRound', () {
        final state = GameState.initial();

        final updated = state.copyWith(voteRound: 2);

        expect(updated.voteRound, 2);
      });

      test('should update winner', () {
        final state = GameState.initial();

        final updated = state.copyWith(winner: Winner.crew);

        expect(updated.winner, Winner.crew);
      });

      test('should update winReason', () {
        final state = GameState.initial();

        final updated = state.copyWith(winReason: 'Majority vote');

        expect(updated.winReason, 'Majority vote');
      });

      test('should update imposterGuess', () {
        final state = GameState.initial();

        final updated = state.copyWith(imposterGuess: 'elephant');

        expect(updated.imposterGuess, 'elephant');
      });

      test('should clear nullable fields when clear flags are true', () {
        final state = GameState.initial().copyWith(
          winner: Winner.imposter,
          winReason: 'Correct guess',
          imposterGuess: 'giraffe',
        );

        final cleared = state.copyWith(
          clearWinner: true,
          clearWinReason: true,
          clearImposterGuess: true,
        );

        expect(cleared.winner, isNull);
        expect(cleared.winReason, isNull);
        expect(cleared.imposterGuess, isNull);
      });

      test(
          'should preserve existing values when null passed without clear flag',
          () {
        final state = GameState.initial().copyWith(
          winner: Winner.crew,
          winReason: 'Test reason',
          imposterGuess: 'test word',
        );

        final updated = state.copyWith(voteRound: 3);

        expect(updated.winner, Winner.crew);
        expect(updated.winReason, 'Test reason');
        expect(updated.imposterGuess, 'test word');
        expect(updated.voteRound, 3);
      });
    });

    group('Winner enum', () {
      test('should have crew and imposter values', () {
        expect(Winner.values, contains(Winner.crew));
        expect(Winner.values, contains(Winner.imposter));
        expect(Winner.values.length, 2);
      });
    });

    group('immutability', () {
      test('players list should be unmodifiable', () {
        final state = GameState.initial();

        expect(
          () => state.players.add(
            const Player(
              id: 'test',
              name: 'Test',
              isImposter: false,
              assignedWord: null,
            ),
          ),
          throwsUnsupportedError,
        );
      });

      test('votes map should be immutable when using const', () {
        final state = GameState.initial();

        expect(
          () => state.votes['new'] = 'value',
          throwsUnsupportedError,
        );
      });
    });
  });

  group('isSecretWord', () {
    GameState withWord(String word) => GameState.initial()
        .copyWith(secretWord: WordEntry(word: word, hint: ''));

    test('ignores case, spacing and punctuation', () {
      expect(withWord('Spider-Man').isSecretWord(' spiderman '), isTrue);
      expect(withWord('Spider-Man').isSecretWord('Spider man'), isTrue);
      expect(
          withWord("Rubik's Cube").isSecretWord('rubik\u2019s cube'), isTrue);
      expect(withWord('Spider-Man').isSecretWord('Superman'), isFalse);
    });

    test('compares symbol-only custom words as typed', () {
      expect(withWord('🍕').isSecretWord('🍕'), isTrue);
      expect(withWord('🍕').isSecretWord('🍔'), isFalse);
      expect(withWord('Pizza').isSecretWord('!!!'), isFalse);
    });

    test('keeps non-Latin letters and combining marks', () {
      expect(withWord('नमस्ते').isSecretWord('नमस्ते'), isTrue);
      expect(withWord('काम').isSecretWord('कम'), isFalse);
    });
  });
}
