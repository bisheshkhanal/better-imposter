import 'dart:async';
import 'dart:math';

import 'package:better_imposter/features/categories/data/categories_repository.dart';
import 'package:better_imposter/features/categories/models/category.dart';
import 'package:better_imposter/features/categories/models/word_entry.dart';
import 'package:better_imposter/features/game/models/game_state.dart';
import 'package:better_imposter/features/game/models/player.dart';
import 'package:better_imposter/features/setup/models/game_config.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Riverpod provider for game state.
///
/// Uses a factory pattern to inject [CategoriesRepository] for testability.
/// In production, this will be created with the real repository.
final gameProvider = StateNotifierProvider.autoDispose<GameProvider, GameState>(
  (ref) {
    // Default repository for production use.
    // Tests should override this provider with a test repository.
    return GameProvider(
      categoriesRepository: CategoriesRepository(),
    );
  },
);

class GameProvider extends StateNotifier<GameState> {
  GameProvider({
    required CategoriesRepository categoriesRepository,
    Random? random,
  })  : _categoriesRepository = categoriesRepository,
        _random = random ?? Random.secure(),
        super(GameState.initial());

  final CategoriesRepository _categoriesRepository;
  final Random _random;
  final Set<String> _seenWords = <String>{};
  Timer? _discussionTimer;
  bool _isDisposed = false;

  Future<void> startGame(GameConfig config) async {
    _validateConfig(config);

    final List<WordEntry> wordPool = await _buildWordPool(config);

    // Guard: provider may have been disposed while awaiting async work.
    if (_isDisposed) return;

    if (wordPool.isEmpty) {
      throw StateError('No words available for the selected configuration.');
    }

    final WordEntry secretWord = _pickNextWord(wordPool);
    final Set<int> imposterIndices = _pickImposterIndices(
      playerCount: config.playerNames.length,
      imposterCount: config.imposterCount,
    );

    final List<Player> players = List<Player>.generate(
      config.playerNames.length,
      (int index) {
        final bool isImposter = imposterIndices.contains(index);
        return Player(
          id: 'player_$index',
          name: config.playerNames[index],
          isImposter: isImposter,
          assignedWord: isImposter ? null : secretWord,
        );
      },
      growable: false,
    );

    _stopTimer();
    state = GameState(
      config: config,
      players: players,
      secretWord: secretWord,
      currentPlayerIndex: 0,
      phase: GamePhase.reveal,
      currentTurnIndex: 0,
      remainingSeconds: config.timerEnabled ? config.timerSeconds : 0,
    );
  }

  void advanceReveal() {
    if (state.phase != GamePhase.reveal || state.players.isEmpty) {
      return;
    }

    if (state.currentPlayerIndex < state.players.length - 1) {
      state = state.copyWith(currentPlayerIndex: state.currentPlayerIndex + 1);
      return;
    }

    state = state.copyWith(
      phase: GamePhase.discussion,
      currentTurnIndex: 0,
    );
    _startDiscussionTimerIfNeeded();
  }

  void advanceTurn() {
    if (state.phase != GamePhase.discussion || state.players.isEmpty) {
      return;
    }

    final int nextIndex = (state.currentTurnIndex + 1) % state.players.length;
    state = state.copyWith(currentTurnIndex: nextIndex);
  }

  void pauseTimer() {
    if (!state.config.timerEnabled || state.isTimerPaused) {
      return;
    }
    state = state.copyWith(isTimerPaused: true);
  }

  void resumeTimer() {
    if (!state.config.timerEnabled || !state.isTimerPaused) {
      return;
    }
    state = state.copyWith(isTimerPaused: false);
  }

  void endGame() {
    _stopTimer();
    state = state.copyWith(phase: GamePhase.ended);
  }

  @override
  void dispose() {
    _isDisposed = true;
    _stopTimer();
    super.dispose();
  }

  void _validateConfig(GameConfig config) {
    final int playerCount = config.playerNames.length;
    if (config.imposterCount >= playerCount) {
      throw ArgumentError(
        'imposterCount must be less than playerCount.',
      );
    }
  }

  Future<List<WordEntry>> _buildWordPool(GameConfig config) async {
    final Set<String> uniqueCategoryIds = config.selectedCategoryIds
        .map((String id) => id.trim())
        .where((String id) => id.isNotEmpty)
        .toSet();
    final List<WordEntry> pool = <WordEntry>[];

    for (final String categoryId in uniqueCategoryIds) {
      final Category category = await _categoriesRepository.loadCategory(
        categoryId,
      );
      pool.addAll(category.words);
    }

    for (final String customWord in config.customWords) {
      final String normalizedWord = customWord.trim();
      if (normalizedWord.isEmpty) {
        continue;
      }
      pool.add(WordEntry(word: normalizedWord, hints: const <String>[]));
    }

    return pool;
  }

  Set<int> _pickImposterIndices({
    required int playerCount,
    required int imposterCount,
  }) {
    final List<int> indices = List<int>.generate(
      playerCount,
      (int index) => index,
      growable: false,
    );

    for (int index = indices.length - 1; index > 0; index--) {
      final int swapIndex = _random.nextInt(index + 1);
      final int tmp = indices[index];
      indices[index] = indices[swapIndex];
      indices[swapIndex] = tmp;
    }

    return indices.take(imposterCount).toSet();
  }

  WordEntry _pickNextWord(List<WordEntry> pool) {
    List<WordEntry> candidates = pool
        .where((WordEntry entry) => !_seenWords.contains(_normalizeWord(entry)))
        .toList(growable: false);

    if (candidates.isEmpty) {
      _seenWords.clear();
      candidates = List<WordEntry>.from(pool, growable: false);
    }

    final WordEntry chosen = candidates[_random.nextInt(candidates.length)];
    _seenWords.add(_normalizeWord(chosen));
    return chosen;
  }

  String _normalizeWord(WordEntry entry) => entry.word.trim().toLowerCase();

  void _startDiscussionTimerIfNeeded() {
    _stopTimer();
    if (!state.config.timerEnabled || state.remainingSeconds <= 0) {
      return;
    }

    _discussionTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (state.phase != GamePhase.discussion) {
        _stopTimer();
        return;
      }

      // Skip countdown if timer is paused
      if (state.isTimerPaused) {
        return;
      }

      final int nextValue = state.remainingSeconds - 1;
      if (nextValue <= 0) {
        state = state.copyWith(remainingSeconds: 0);
        _stopTimer();
        return;
      }

      state = state.copyWith(remainingSeconds: nextValue);
    });
  }

  void _stopTimer() {
    _discussionTimer?.cancel();
    _discussionTimer = null;
  }
}
