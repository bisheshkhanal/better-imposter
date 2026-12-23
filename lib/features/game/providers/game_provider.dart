import 'dart:async';
import 'dart:math';

import 'package:better_imposter/features/categories/data/categories_repository.dart';
import 'package:better_imposter/features/categories/models/category.dart';
import 'package:better_imposter/features/categories/models/word_entry.dart';
import 'package:better_imposter/features/game/models/game_state.dart';
import 'package:better_imposter/features/game/models/player.dart';
import 'package:better_imposter/features/setup/models/game_config.dart';
import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Riverpod provider for game state.
///
/// Uses a factory pattern to inject [CategoriesRepository] for testability.
/// In production, this will be created with the real repository.
final gameProvider = StateNotifierProvider<GameProvider, GameState>(
  (ref) {
    // Default repository for production use.
    // Tests should override this provider with a test repository.
    final CategoriesRepository repository = CategoriesRepository();
    // Warm the category cache in the background so Start round is instant.
    unawaited(repository.preload());
    return GameProvider(categoriesRepository: repository);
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

  /// Wall-clock time the countdown ends. Null while paused or stopped.
  /// The OS suspends Dart timers in the background, so counting ticks would
  /// lose the time a phone spent locked.
  DateTime? _timerDeadline;
  bool _isDisposed = false;
  bool _isStarting = false;

  Future<void> startGame(GameConfig config) async {
    if (_isStarting || _isDisposed) return;
    _isStarting = true;
    try {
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
      final Set<String> playerNames = config.playerNames.toSet();
      final Map<String, int> retainedScores = Map<String, int>.fromEntries(
        state.sessionScores.entries.where(
          (MapEntry<String, int> entry) => playerNames.contains(entry.key),
        ),
      );
      state = GameState(
        config: config,
        players: players,
        secretWord: secretWord,
        currentPlayerIndex: 0,
        phase: GamePhase.reveal,
        currentTurnIndex: 0,
        remainingSeconds: config.timerEnabled ? config.timerSeconds : 0,
        sessionScores: retainedScores,
        roundsPlayed: state.roundsPlayed,
      );
    } finally {
      _isStarting = false;
    }
  }

  void advanceReveal() {
    if (state.phase != GamePhase.reveal || state.players.isEmpty) {
      return;
    }

    if (state.currentPlayerIndex < state.players.length - 1) {
      state = state.copyWith(currentPlayerIndex: state.currentPlayerIndex + 1);
      return;
    }

    final int firstTurnIndex = _random.nextInt(state.players.length);
    state = state.copyWith(
      phase: GamePhase.discussion,
      currentTurnIndex: firstTurnIndex,
      firstTurnIndex: firstTurnIndex,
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
    _timerDeadline = null;
    state = state.copyWith(isTimerPaused: true);
  }

  void resumeTimer() {
    if (!state.config.timerEnabled || !state.isTimerPaused) {
      return;
    }
    _setTimerDeadline();
    state = state.copyWith(isTimerPaused: false);
  }

  void endGame() {
    _stopTimer();
    state = state.copyWith(phase: GamePhase.ended);
  }

  void startVoting() {
    if (state.phase != GamePhase.discussion) {
      return;
    }

    _stopTimer();
    state = state.copyWith(
      phase: GamePhase.voting,
      votes: const <String, String>{},
      currentVoterIndex: 0,
      voteRound: 1,
    );
  }

  void submitVote(String targetPlayerId) {
    if (state.phase != GamePhase.voting) {
      return;
    }

    final String voterId = state.players[state.currentVoterIndex].id;
    final Map<String, String> updatedVotes =
        Map<String, String>.from(state.votes)..[voterId] = targetPlayerId;

    final int nextVoterIndex = state.currentVoterIndex + 1;

    if (nextVoterIndex < state.players.length) {
      state = state.copyWith(
        votes: updatedVotes,
        currentVoterIndex: nextVoterIndex,
      );
      return;
    }

    _tallyVotes(updatedVotes);
  }

  void _tallyVotes(Map<String, String> votes) {
    final Map<String, int> voteCounts = <String, int>{};
    for (final String targetId in votes.values) {
      voteCounts[targetId] = (voteCounts[targetId] ?? 0) + 1;
    }

    final int maxVotes = voteCounts.values.isEmpty
        ? 0
        : voteCounts.values.reduce((int a, int b) => a > b ? a : b);
    final List<String> topCandidates = voteCounts.entries
        .where((MapEntry<String, int> entry) => entry.value == maxVotes)
        .map((MapEntry<String, int> entry) => entry.key)
        .toList();

    if (topCandidates.length == 1) {
      // Majority winner - compute winner based on eliminated player's role
      _computeWinner(topCandidates.first, votes);
      return;
    }

    // Tie detected
    if (state.voteRound >= 3) {
      // Third consecutive tie - imposters win by default
      _finishRound(
        votes: votes,
        winner: Winner.imposter,
        winReason: 'Tie after 3 rounds - imposters win by default',
      );
      return;
    }

    // Reset for re-vote
    state = state.copyWith(
      votes: const <String, String>{},
      currentVoterIndex: 0,
      voteRound: state.voteRound + 1,
    );
  }

  void _computeWinner(String eliminatedPlayerId, Map<String, String> votes) {
    final eliminatedPlayer = state.players.firstWhere(
      (player) => player.id == eliminatedPlayerId,
    );

    if (eliminatedPlayer.isImposter) {
      _finishRound(
        votes: votes,
        winner: Winner.crew,
        winReason: 'Crew identified the imposter!',
      );
    } else {
      _finishRound(
        votes: votes,
        winner: Winner.imposter,
        winReason: 'Imposter escaped detection!',
      );
    }
  }

  /// Allows the imposter to guess the secret word after crew wins.
  /// Only valid in single-imposter games when the crew has already won.
  /// If the guess matches [GameState.isSecretWord], the imposter steals the win.
  void imposterGuess(String guess) {
    if (state.imposterGuess != null) return;

    // Guard: only allow when crew has won
    if (state.winner != Winner.crew) {
      return;
    }

    // Guard: only allow in single-imposter games
    if (state.config.imposterCount != 1) {
      return;
    }

    // Guard: ignore empty or whitespace-only guesses
    final String trimmedGuess = guess.trim();
    if (trimmedGuess.isEmpty) {
      return;
    }

    // Store the guess attempt
    state = state.copyWith(imposterGuess: trimmedGuess);

    if (state.isSecretWord(trimmedGuess)) {
      final Map<String, int> adjustedScores =
          Map<String, int>.from(state.sessionScores);
      for (final Player player in state.players) {
        if (player.isImposter) {
          adjustedScores[player.name] = (adjustedScores[player.name] ?? 0) + 3;
        } else {
          adjustedScores[player.name] = (adjustedScores[player.name] ?? 0) - 1;
        }
      }
      state = state.copyWith(
        winner: Winner.imposter,
        winReason: 'Imposter guessed the word!',
        sessionScores: adjustedScores,
      );
    }
    // If incorrect, crew win remains intact (no state change beyond storing guess)
  }

  void _finishRound({
    required Map<String, String> votes,
    required Winner winner,
    required String winReason,
  }) {
    if (state.phase == GamePhase.ended) return;
    final Map<String, int> updatedScores =
        Map<String, int>.from(state.sessionScores);
    for (final Player player in state.players) {
      final bool won =
          winner == Winner.crew ? !player.isImposter : player.isImposter;
      if (won) {
        final int points = winner == Winner.crew ? 1 : 2;
        updatedScores[player.name] = (updatedScores[player.name] ?? 0) + points;
      }
    }
    state = state.copyWith(
      phase: GamePhase.ended,
      votes: votes,
      winner: winner,
      winReason: winReason,
      sessionScores: updatedScores,
      roundsPlayed: state.roundsPlayed + 1,
    );
  }

  /// Restarts the game with the same configuration.
  /// Preserves the seen-words set for session-aware word selection.
  Future<void> restartSameConfig() async {
    if (_isStarting) return;
    _stopTimer();
    final GameConfig config = state.config;
    if (config.playerNames.isEmpty) {
      return;
    }
    await startGame(config);
  }

  /// Restarts with the same player names but resets all other options.
  /// Creates a setup-prefill config with default options.
  void restartSamePlayers() {
    _stopTimer();
    final List<String> playerNames =
        List<String>.from(state.config.playerNames);
    state = GameState.initial().copyWith(
      sessionScores: state.sessionScores,
      roundsPlayed: state.roundsPlayed,
      config: GameConfig(
        playerNames: playerNames,
        selectedCategoryIds: const <String>[],
        customWords: const <String>[],
        imposterCount: 1,
        hintEnabled: true,
        timerEnabled: false,
        timerSeconds: 120,
      ),
    );
  }

  /// Full restart - clears all state back to initial.
  /// Clears seen-words set and all game state.
  void restartFull() {
    _stopTimer();
    _seenWords.clear();
    state = GameState.initial();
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
    // Load selected categories in parallel; on web each one is a network fetch.
    final List<Category> categories = await Future.wait(
      uniqueCategoryIds.map(_categoriesRepository.loadCategory),
    );
    final List<WordEntry> pool = <WordEntry>[
      for (final Category category in categories) ...category.words,
    ];

    final Set<String> categoryWordKeys = pool.map(_normalizeWord).toSet();
    final Set<String> seenCustomKeys = <String>{};

    for (final String customWord in config.customWords) {
      final String trimmed = customWord.trim();
      if (trimmed.isEmpty) continue;
      final String key = trimmed.toLowerCase();
      if (categoryWordKeys.contains(key)) continue;
      if (!seenCustomKeys.add(key)) continue;
      pool.add(WordEntry(word: trimmed, hint: ''));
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

    _setTimerDeadline();
    _discussionTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (state.phase != GamePhase.discussion) {
        _stopTimer();
        return;
      }

      final DateTime? deadline = _timerDeadline;
      if (state.isTimerPaused || deadline == null) {
        return;
      }

      // Rounding absorbs tick jitter. The clamp keeps the countdown from
      // running backwards if the device clock is changed.
      final int nextValue =
          (deadline.difference(clock.now()).inMilliseconds / 1000)
              .round()
              .clamp(0, state.remainingSeconds);
      if (nextValue != state.remainingSeconds) {
        state = state.copyWith(remainingSeconds: nextValue);
      }
      if (nextValue == 0) _stopTimer();
    });
  }

  void _setTimerDeadline() {
    _timerDeadline = clock.now().add(Duration(seconds: state.remainingSeconds));
  }

  void _stopTimer() {
    _discussionTimer?.cancel();
    _discussionTimer = null;
    _timerDeadline = null;
  }
}
