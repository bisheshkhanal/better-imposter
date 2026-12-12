import 'package:better_imposter/features/setup/providers/setup_provider.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SetupNotifier — game options', () {
    late SetupNotifier notifier;

    setUp(() {
      notifier = SetupNotifier();
    });

    // ── Initial state ──────────────────────────────────────────
    group('initial state', () {
      test('imposterCount defaults to 1', () {
        expect(notifier.state.imposterCount, 1);
      });

      test('hintEnabled defaults to true', () {
        expect(notifier.state.hintEnabled, isTrue);
      });

      test('timerEnabled defaults to false', () {
        expect(notifier.state.timerEnabled, isFalse);
      });

      test('timerSeconds defaults to 120 (2 minutes)', () {
        expect(notifier.state.timerSeconds, 120);
      });

      test('customWords defaults to empty list', () {
        expect(notifier.state.customWords, isEmpty);
      });

      test('customWordsRaw defaults to empty string', () {
        expect(notifier.state.customWordsRaw, '');
      });
    });

    // ── Imposter count ─────────────────────────────────────────
    group('imposter count', () {
      test('setImposterCount updates imposterCount', () {
        notifier.setImposterCount(2);
        expect(notifier.state.imposterCount, 2);
      });

      test('setImposterCount cannot be less than 1', () {
        notifier.setImposterCount(0);
        expect(notifier.state.imposterCount, 1);
      });

      test('addPlayer stops at the maximum player count', () {
        for (int index = notifier.state.playerNames.length;
            index < kMaxPlayers + 3;
            index++) {
          notifier.addPlayer();
        }

        expect(notifier.state.playerNames, hasLength(kMaxPlayers));
      });

      test('setImposterCount cannot exceed playerCount - 1', () {
        // Default 3 players, max 2 imposters
        notifier.setImposterCount(5);
        expect(notifier.state.imposterCount, 2);

        // Add more players, verify limit adjusts
        notifier.addPlayer(); // 4 players
        notifier.addPlayer(); // 5 players
        notifier.setImposterCount(10);
        expect(notifier.state.imposterCount, 4);
      });

      test('imposterCount auto-clamps when player count decreases', () {
        // Start with 5 players
        notifier.addPlayer();
        notifier.addPlayer(); // 5 players
        notifier.setImposterCount(4);

        // Remove players down to 3
        notifier.removePlayer(4);
        notifier.removePlayer(3);

        // imposterCount should clamp to 2 (3 players - 1)
        expect(notifier.state.imposterCount, 2);
      });
    });

    // ── Hint toggle ────────────────────────────────────────────
    group('hint toggle', () {
      test('toggleHints toggles hintEnabled', () {
        expect(notifier.state.hintEnabled, isTrue);
        notifier.toggleHints();
        expect(notifier.state.hintEnabled, isFalse);
        notifier.toggleHints();
        expect(notifier.state.hintEnabled, isTrue);
      });

      test('setHintEnabled sets hintEnabled directly', () {
        notifier.setHintEnabled(false);
        expect(notifier.state.hintEnabled, isFalse);
        notifier.setHintEnabled(true);
        expect(notifier.state.hintEnabled, isTrue);
      });
    });

    // ── Timer toggle ───────────────────────────────────────────
    group('timer toggle', () {
      test('toggleTimer toggles timerEnabled', () {
        expect(notifier.state.timerEnabled, isFalse);
        notifier.toggleTimer();
        expect(notifier.state.timerEnabled, isTrue);
        notifier.toggleTimer();
        expect(notifier.state.timerEnabled, isFalse);
      });

      test('setTimerEnabled sets timerEnabled directly', () {
        notifier.setTimerEnabled(true);
        expect(notifier.state.timerEnabled, isTrue);
        notifier.setTimerEnabled(false);
        expect(notifier.state.timerEnabled, isFalse);
      });

      test('setTimerSeconds updates timerSeconds', () {
        notifier.setTimerSeconds(180); // 3 minutes
        expect(notifier.state.timerSeconds, 180);
      });

      test('setTimerSeconds clamps to minimum 30 seconds', () {
        notifier.setTimerSeconds(10);
        expect(notifier.state.timerSeconds, 30);
      });

      test('setTimerSeconds clamps to maximum 600 seconds (10 min)', () {
        notifier.setTimerSeconds(1200);
        expect(notifier.state.timerSeconds, 600);
      });
    });

    // ── Custom words ───────────────────────────────────────────
    group('custom words', () {
      test('setCustomWordsRaw stores raw input', () {
        notifier.setCustomWordsRaw('apple, banana, cherry');
        expect(notifier.state.customWordsRaw, 'apple, banana, cherry');
      });

      test('setCustomWordsRaw parses comma-separated words', () {
        notifier.setCustomWordsRaw('apple, banana, cherry');
        expect(notifier.state.customWords, ['apple', 'banana', 'cherry']);
      });

      test('setCustomWordsRaw parses newline-separated words', () {
        notifier.setCustomWordsRaw('apple\nbanana\ncherry');
        expect(notifier.state.customWords, ['apple', 'banana', 'cherry']);
      });

      test('setCustomWordsRaw parses mixed comma and newline', () {
        notifier.setCustomWordsRaw('apple, banana\ncherry, date');
        expect(
            notifier.state.customWords, ['apple', 'banana', 'cherry', 'date']);
      });

      test('setCustomWordsRaw trims whitespace from words', () {
        notifier.setCustomWordsRaw('  apple  ,  banana  ');
        expect(notifier.state.customWords, ['apple', 'banana']);
      });

      test('setCustomWordsRaw ignores empty entries', () {
        notifier.setCustomWordsRaw('apple,, banana,,');
        expect(notifier.state.customWords, ['apple', 'banana']);
      });

      test('setCustomWordsRaw ignores whitespace-only entries', () {
        notifier.setCustomWordsRaw('apple,   , banana');
        expect(notifier.state.customWords, ['apple', 'banana']);
      });

      test('setCustomWordsRaw clears customWords on empty input', () {
        notifier.setCustomWordsRaw('apple, banana');
        expect(notifier.state.customWords, ['apple', 'banana']);
        notifier.setCustomWordsRaw('');
        expect(notifier.state.customWords, isEmpty);
      });

      test('setCustomWordsRaw handles whitespace-only input', () {
        notifier.setCustomWordsRaw('   \n   ,  ');
        expect(notifier.state.customWords, isEmpty);
      });
    });

    group('category options errors', () {
      test('toggleAllCategories clears optionsError', () {
        notifier.updatePlayerName(0, 'Alice');
        notifier.updatePlayerName(1, 'Bob');
        notifier.updatePlayerName(2, 'Charlie');
        notifier.validateAndSetOptionsError();
        expect(notifier.state.optionsError, isNotNull);

        notifier.toggleAllCategories();

        expect(notifier.state.optionsError, isNull);
      });
    });

    // ── Start validation ───────────────────────────────────────
    group('canStartGame', () {
      test('returns false with empty player names', () {
        // Default has 3 empty player names
        expect(notifier.canStartGame(), isFalse);
      });

      test('returns false with no categories and no custom words', () {
        // Fill valid player names
        notifier.updatePlayerName(0, 'Alice');
        notifier.updatePlayerName(1, 'Bob');
        notifier.updatePlayerName(2, 'Charlie');
        expect(notifier.canStartGame(), isFalse);
      });

      test('returns true with valid players and at least one category', () {
        notifier.updatePlayerName(0, 'Alice');
        notifier.updatePlayerName(1, 'Bob');
        notifier.updatePlayerName(2, 'Charlie');
        notifier.toggleCategory('animals');
        expect(notifier.canStartGame(), isTrue);
      });

      test('returns true with valid players and enough custom words (5+)', () {
        notifier.updatePlayerName(0, 'Alice');
        notifier.updatePlayerName(1, 'Bob');
        notifier.updatePlayerName(2, 'Charlie');
        notifier.setCustomWordsRaw('apple, banana, cherry, date, elderberry');
        expect(notifier.canStartGame(), isTrue);
      });

      test('returns false with custom words only but fewer than 5', () {
        notifier.updatePlayerName(0, 'Alice');
        notifier.updatePlayerName(1, 'Bob');
        notifier.updatePlayerName(2, 'Charlie');
        notifier.setCustomWordsRaw('apple, banana, cherry'); // only 3 words
        expect(notifier.canStartGame(), isFalse);
      });

      test('returns true with categories AND fewer than 5 custom words', () {
        notifier.updatePlayerName(0, 'Alice');
        notifier.updatePlayerName(1, 'Bob');
        notifier.updatePlayerName(2, 'Charlie');
        notifier.toggleCategory('animals');
        notifier.setCustomWordsRaw(
            'apple, banana'); // only 2 words, but categories exist
        expect(notifier.canStartGame(), isTrue);
      });

      test('returns false when 5 identical custom words collapse to 1 unique',
          () {
        notifier.updatePlayerName(0, 'Alice');
        notifier.updatePlayerName(1, 'Bob');
        notifier.updatePlayerName(2, 'Charlie');
        notifier.setCustomWordsRaw('apple, apple, apple, apple, apple');
        expect(notifier.canStartGame(), isFalse);
      });

      test(
          'returns false when 5 case-variant custom words collapse to 1 unique',
          () {
        notifier.updatePlayerName(0, 'Alice');
        notifier.updatePlayerName(1, 'Bob');
        notifier.updatePlayerName(2, 'Charlie');
        notifier.setCustomWordsRaw('apple, APPLE, Apple, aPpLe, APPLe');
        expect(notifier.canStartGame(), isFalse);
      });

      test('returns true with 5 unique custom words and no categories', () {
        notifier.updatePlayerName(0, 'Alice');
        notifier.updatePlayerName(1, 'Bob');
        notifier.updatePlayerName(2, 'Charlie');
        notifier.setCustomWordsRaw('apple, banana, cherry, date, elderberry');
        expect(notifier.canStartGame(), isTrue);
      });
    });

    // ── Reset ──────────────────────────────────────────────────
    group('resetToDefaults', () {
      test('resets all options to defaults', () {
        // Modify all options
        notifier.setImposterCount(2);
        notifier.setHintEnabled(false);
        notifier.setTimerEnabled(true);
        notifier.setTimerSeconds(300);
        notifier.setCustomWordsRaw('apple, banana');
        notifier.toggleCategory('animals');

        notifier.resetOptionsToDefaults();

        expect(notifier.state.imposterCount, 1);
        expect(notifier.state.hintEnabled, isTrue);
        expect(notifier.state.timerEnabled, isFalse);
        expect(notifier.state.timerSeconds, 120);
        expect(notifier.state.customWords, isEmpty);
        expect(notifier.state.customWordsRaw, '');
      });

      test('does NOT reset player names', () {
        notifier.updatePlayerName(0, 'Alice');
        notifier.updatePlayerName(1, 'Bob');
        notifier.updatePlayerName(2, 'Charlie');
        notifier.resetOptionsToDefaults();
        expect(notifier.state.playerNames, ['Alice', 'Bob', 'Charlie']);
      });

      test('does NOT reset selected categories', () {
        notifier.toggleCategory('animals');
        notifier.toggleCategory('sports');
        notifier.resetOptionsToDefaults();
        expect(notifier.state.selectedCategoryIds,
            containsAll(['animals', 'sports']));
      });
    });

    // ── Full resets ────────────────────────────────────────────
    group('reset methods', () {
      test('resetForNewGame retains the remembered party setup', () {
        notifier.updatePlayerName(0, 'Alice');
        notifier.updatePlayerName(1, 'Bob');
        notifier.updatePlayerName(2, 'Charlie');
        notifier.toggleCategory('animals');
        notifier.setImposterCount(2);
        notifier.setHintEnabled(false);
        notifier.setTimerEnabled(true);
        notifier.setTimerSeconds(300);
        notifier.setCustomWordsRaw('apple, banana');

        notifier.resetForNewGame();

        expect(notifier.state.playerNames, ['Alice', 'Bob', 'Charlie']);
        expect(notifier.state.selectedCategoryIds, <String>{'animals'});
        expect(notifier.state.imposterCount, 2);
        expect(notifier.state.hintEnabled, isFalse);
        expect(notifier.state.timerEnabled, isTrue);
        expect(notifier.state.timerSeconds, 300);
        expect(notifier.state.customWordsRaw, 'apple, banana');
      });

      test('resetForSamePlayers keeps the remembered setup', () {
        final playerNames = ['Alice', 'Bob', 'Charlie'];

        notifier.updatePlayerName(0, 'Old 1');
        notifier.updatePlayerName(1, 'Old 2');
        notifier.updatePlayerName(2, 'Old 3');
        notifier.toggleCategory('animals');
        notifier.setImposterCount(2);
        notifier.setHintEnabled(false);
        notifier.setTimerEnabled(true);
        notifier.setTimerSeconds(300);
        notifier.setCustomWordsRaw('apple, banana');

        notifier.resetForSamePlayers(playerNames);

        expect(notifier.state.playerNames, playerNames);
        expect(identical(notifier.state.playerNames, playerNames), isFalse);
        playerNames[0] = 'Changed';
        expect(notifier.state.playerNames, ['Alice', 'Bob', 'Charlie']);
        expect(notifier.state.selectedCategoryIds, <String>{'animals'});
        expect(notifier.state.imposterCount, 2);
        expect(notifier.state.hintEnabled, isFalse);
        expect(notifier.state.timerEnabled, isTrue);
        expect(notifier.state.timerSeconds, 300);
        expect(notifier.state.customWordsRaw, 'apple, banana');
      });
    });

    test('clearPlayers restores the full initial setup state', () {
      notifier.updatePlayerName(0, 'Alice');
      notifier.toggleCategory('animals');
      notifier.setImposterCount(2);
      notifier.setHintEnabled(false);

      notifier.clearPlayers();

      expect(notifier.state.playerNames, <String>['', '', '']);
      expect(notifier.state.selectedCategoryIds, isEmpty);
      expect(notifier.state.imposterCount, 1);
      expect(notifier.state.hintEnabled, isTrue);
    });

    // ── Get config for game start ──────────────────────────────
    group('buildGameConfig', () {
      test('builds GameConfig from current state', () {
        notifier.updatePlayerName(0, 'Alice');
        notifier.updatePlayerName(1, 'Bob');
        notifier.updatePlayerName(2, 'Charlie');
        notifier.toggleCategory('animals');
        notifier.setImposterCount(2);
        notifier.setHintEnabled(false);
        notifier.setTimerEnabled(true);
        notifier.setTimerSeconds(180);
        notifier.setCustomWordsRaw('apple, banana');

        final config = notifier.buildGameConfig();

        expect(config.playerNames, ['Alice', 'Bob', 'Charlie']);
        expect(config.selectedCategoryIds, ['animals']);
        expect(config.customWords, ['apple', 'banana']);
        expect(config.imposterCount, 2);
        expect(config.hintEnabled, isFalse);
        expect(config.timerEnabled, isTrue);
        expect(config.timerSeconds, 180);
      });

      test('throws if canStartGame is false', () {
        // Empty player names, should throw
        expect(() => notifier.buildGameConfig(), throwsStateError);
      });
    });
  });
}
