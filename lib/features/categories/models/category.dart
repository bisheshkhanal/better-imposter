import 'package:better_imposter/features/categories/models/word_entry.dart';

class Category {
  const Category({
    required this.id,
    required this.displayName,
    required this.words,
  });

  final String id;
  final String displayName;
  final List<WordEntry> words;

  factory Category.fromJson(Map<String, dynamic> json) {
    final dynamic rawId = json['id'];
    if (rawId is! String || rawId.trim().isEmpty) {
      throw const FormatException('Category id must be non-empty.');
    }

    final dynamic rawDisplayName = json['displayName'];
    if (rawDisplayName is! String || rawDisplayName.trim().isEmpty) {
      throw const FormatException('Category displayName must be non-empty.');
    }

    final dynamic rawWords = json['words'];
    if (rawWords is! List) {
      throw const FormatException('Category words must be a list.');
    }

    final List<WordEntry> words = rawWords.map(
      (dynamic item) {
        if (item is! Map<String, dynamic>) {
          throw const FormatException(
              'Category words must contain JSON objects.');
        }
        return WordEntry.fromJson(item);
      },
    ).toList(growable: false);

    return Category(
      id: rawId.trim(),
      displayName: rawDisplayName.trim(),
      words: words,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'displayName': displayName,
      'words': words.map((word) => word.toJson()).toList(growable: false),
    };
  }
}
