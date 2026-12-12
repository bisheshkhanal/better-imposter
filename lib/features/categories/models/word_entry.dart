class WordEntry {
  const WordEntry({
    required this.word,
    required this.hint,
  });

  final String word;
  final String hint;

  factory WordEntry.fromJson(Map<String, dynamic> json) {
    final dynamic rawWord = json['word'];
    if (rawWord is! String || rawWord.trim().isEmpty) {
      throw const FormatException('WordEntry word must be non-empty.');
    }

    final dynamic rawHint = json['hint'];
    if (rawHint is! String || rawHint.trim().isEmpty) {
      throw const FormatException('WordEntry hint must be non-empty.');
    }

    return WordEntry(
      word: rawWord.trim(),
      hint: rawHint.trim(),
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'word': word,
      'hint': hint,
    };
  }
}
