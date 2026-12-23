import 'package:better_imposter/features/categories/models/word_entry.dart';
import 'package:better_imposter/features/game/models/player.dart';
import 'package:better_imposter/features/setup/models/game_config.dart';

enum GamePhase { reveal, discussion, voting, ended }

enum Winner { crew, imposter }

class GameState {
  GameState({
    required this.config,
    required List<Player> players,
    required this.secretWord,
    required this.currentPlayerIndex,
    required this.phase,
    required this.currentTurnIndex,
    this.firstTurnIndex = 0,
    required this.remainingSeconds,
    this.isTimerPaused = false,
    this.votes = const <String, String>{},
    this.currentVoterIndex = 0,
    this.voteRound = 1,
    this.winner,
    this.winReason,
    this.imposterGuess,
    Map<String, int> sessionScores = const <String, int>{},
    this.roundsPlayed = 0,
  })  : players = List<Player>.unmodifiable(players),
        sessionScores = Map<String, int>.unmodifiable(sessionScores);

  factory GameState.initial() {
    return GameState(
      config: const GameConfig.empty(),
      players: const <Player>[],
      secretWord: const WordEntry(word: '', hint: ''),
      currentPlayerIndex: 0,
      phase: GamePhase.ended,
      currentTurnIndex: 0,
      remainingSeconds: 0,
      isTimerPaused: false,
      votes: const <String, String>{},
      currentVoterIndex: 0,
      voteRound: 1,
      winner: null,
      winReason: null,
      imposterGuess: null,
    );
  }

  final GameConfig config;
  final List<Player> players;
  final WordEntry secretWord;
  final int currentPlayerIndex;
  final GamePhase phase;
  final int currentTurnIndex;
  final int firstTurnIndex;
  final int remainingSeconds;
  final bool isTimerPaused;
  final Map<String, String> votes;
  final int currentVoterIndex;
  final int voteRound;
  final Winner? winner;
  final String? winReason;
  final String? imposterGuess;
  final Map<String, int> sessionScores;
  final int roundsPlayed;

  /// Crew caught the only imposter, who still has one guess at the word.
  /// The word must stay off screen while this is true.
  bool get awaitingImposterGuess =>
      phase == GamePhase.ended &&
      winner == Winner.crew &&
      config.imposterCount == 1 &&
      imposterGuess == null;

  /// Whether [guess] names the secret word.
  ///
  /// Ignores case, spacing and punctuation: phone keyboards rewrite
  /// apostrophes and hyphens, and "spiderman" should match "Spider-Man".
  bool isSecretWord(String guess) =>
      _normalizeGuess(guess) == _normalizeGuess(secretWord.word);

  static final RegExp _nonWordCharacters =
      RegExp(r'[^\p{L}\p{M}\p{N}]', unicode: true);

  static String _normalizeGuess(String text) {
    final String lower = text.trim().toLowerCase();
    final String stripped = lower.replaceAll(_nonWordCharacters, '');
    // A custom word can be symbols or emoji only. Compare those as typed.
    return stripped.isEmpty ? lower : stripped;
  }

  GameState copyWith({
    GameConfig? config,
    List<Player>? players,
    WordEntry? secretWord,
    int? currentPlayerIndex,
    GamePhase? phase,
    int? currentTurnIndex,
    int? firstTurnIndex,
    int? remainingSeconds,
    bool? isTimerPaused,
    Map<String, String>? votes,
    int? currentVoterIndex,
    int? voteRound,
    Winner? winner,
    String? winReason,
    String? imposterGuess,
    Map<String, int>? sessionScores,
    int? roundsPlayed,
    bool clearWinner = false,
    bool clearWinReason = false,
    bool clearImposterGuess = false,
  }) {
    return GameState(
      config: config ?? this.config,
      players: players ?? this.players,
      secretWord: secretWord ?? this.secretWord,
      currentPlayerIndex: currentPlayerIndex ?? this.currentPlayerIndex,
      phase: phase ?? this.phase,
      currentTurnIndex: currentTurnIndex ?? this.currentTurnIndex,
      firstTurnIndex: firstTurnIndex ?? this.firstTurnIndex,
      remainingSeconds: remainingSeconds ?? this.remainingSeconds,
      isTimerPaused: isTimerPaused ?? this.isTimerPaused,
      votes: votes ?? this.votes,
      currentVoterIndex: currentVoterIndex ?? this.currentVoterIndex,
      voteRound: voteRound ?? this.voteRound,
      winner: clearWinner ? null : winner ?? this.winner,
      winReason: clearWinReason ? null : winReason ?? this.winReason,
      imposterGuess:
          clearImposterGuess ? null : imposterGuess ?? this.imposterGuess,
      sessionScores: sessionScores ?? this.sessionScores,
      roundsPlayed: roundsPlayed ?? this.roundsPlayed,
    );
  }
}
