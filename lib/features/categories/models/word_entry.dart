class WordEntry {
  const WordEntry({
    required this.word,
    required this.hints,
  });

  final String word;
  final List<String> hints;

  factory WordEntry.fromJson(Map<String, dynamic> json) {
    final dynamic rawWord = json['word'];
    if (rawWord is! String || rawWord.trim().isEmpty) {
      throw const FormatException('WordEntry word must be non-empty.');
    }

    final dynamic rawHints = json['hints'];
    if (rawHints is! List) {
      throw const FormatException(
          'WordEntry hints must be a list with exactly 3 hints.');
    }

    final List<String> hints = rawHints.map(
      (dynamic hint) {
        if (hint is! String || hint.trim().isEmpty) {
          throw const FormatException(
              'WordEntry hints must contain only non-empty strings.');
        }
        return hint.trim();
      },
    ).toList(growable: false);

    if (hints.length != 3) {
      throw const FormatException('WordEntry must include exactly 3 hints.');
    }

    return WordEntry(
      word: rawWord.trim(),
      hints: hints,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'word': word,
      'hints': hints,
    };
  }
}
