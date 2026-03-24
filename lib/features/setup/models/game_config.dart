class GameConfig {
  GameConfig({
    required List<String> playerNames,
    required List<String> selectedCategoryIds,
    required List<String> customWords,
    required this.imposterCount,
    required this.hintEnabled,
    required this.timerEnabled,
    required this.timerSeconds,
  })  : playerNames = List<String>.unmodifiable(playerNames),
        selectedCategoryIds = List<String>.unmodifiable(selectedCategoryIds),
        customWords = List<String>.unmodifiable(customWords);

  const GameConfig.empty()
      : playerNames = const <String>[],
        selectedCategoryIds = const <String>[],
        customWords = const <String>[],
        imposterCount = 0,
        hintEnabled = false,
        timerEnabled = false,
        timerSeconds = 0;

  final List<String> playerNames;
  final List<String> selectedCategoryIds;
  final List<String> customWords;
  final int imposterCount;
  final bool hintEnabled;
  final bool timerEnabled;
  final int timerSeconds;

  GameConfig copyWith({
    List<String>? playerNames,
    List<String>? selectedCategoryIds,
    List<String>? customWords,
    int? imposterCount,
    bool? hintEnabled,
    bool? timerEnabled,
    int? timerSeconds,
  }) {
    return GameConfig(
      playerNames: playerNames ?? this.playerNames,
      selectedCategoryIds: selectedCategoryIds ?? this.selectedCategoryIds,
      customWords: customWords ?? this.customWords,
      imposterCount: imposterCount ?? this.imposterCount,
      hintEnabled: hintEnabled ?? this.hintEnabled,
      timerEnabled: timerEnabled ?? this.timerEnabled,
      timerSeconds: timerSeconds ?? this.timerSeconds,
    );
  }
}
