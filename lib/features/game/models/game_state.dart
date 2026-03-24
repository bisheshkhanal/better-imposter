import 'package:better_imposter/features/categories/models/word_entry.dart';
import 'package:better_imposter/features/game/models/player.dart';
import 'package:better_imposter/features/setup/models/game_config.dart';

enum GamePhase { reveal, discussion, ended }

class GameState {
  GameState({
    required this.config,
    required List<Player> players,
    required this.secretWord,
    required this.currentPlayerIndex,
    required this.phase,
    required this.currentTurnIndex,
    required this.remainingSeconds,
    this.isTimerPaused = false,
  }) : players = List<Player>.unmodifiable(players);

  factory GameState.initial() {
    return GameState(
      config: const GameConfig.empty(),
      players: const <Player>[],
      secretWord: const WordEntry(word: '', hints: <String>[]),
      currentPlayerIndex: 0,
      phase: GamePhase.ended,
      currentTurnIndex: 0,
      remainingSeconds: 0,
      isTimerPaused: false,
    );
  }

  final GameConfig config;
  final List<Player> players;
  final WordEntry secretWord;
  final int currentPlayerIndex;
  final GamePhase phase;
  final int currentTurnIndex;
  final int remainingSeconds;
  final bool isTimerPaused;

  GameState copyWith({
    GameConfig? config,
    List<Player>? players,
    WordEntry? secretWord,
    int? currentPlayerIndex,
    GamePhase? phase,
    int? currentTurnIndex,
    int? remainingSeconds,
    bool? isTimerPaused,
  }) {
    return GameState(
      config: config ?? this.config,
      players: players ?? this.players,
      secretWord: secretWord ?? this.secretWord,
      currentPlayerIndex: currentPlayerIndex ?? this.currentPlayerIndex,
      phase: phase ?? this.phase,
      currentTurnIndex: currentTurnIndex ?? this.currentTurnIndex,
      remainingSeconds: remainingSeconds ?? this.remainingSeconds,
      isTimerPaused: isTimerPaused ?? this.isTimerPaused,
    );
  }
}
