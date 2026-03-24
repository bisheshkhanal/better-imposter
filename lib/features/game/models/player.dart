import 'package:better_imposter/features/categories/models/word_entry.dart';

class Player {
  const Player({
    required this.id,
    required this.name,
    required this.isImposter,
    required this.assignedWord,
  });

  final String id;
  final String name;
  final bool isImposter;
  final WordEntry? assignedWord;

  Player copyWith({
    String? id,
    String? name,
    bool? isImposter,
    WordEntry? assignedWord,
    bool clearAssignedWord = false,
  }) {
    return Player(
      id: id ?? this.id,
      name: name ?? this.name,
      isImposter: isImposter ?? this.isImposter,
      assignedWord:
          clearAssignedWord ? null : assignedWord ?? this.assignedWord,
    );
  }
}
