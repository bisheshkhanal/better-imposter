import 'package:better_imposter/features/setup/models/game_config.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Minimum number of players required to start a game.
const int kMinPlayers = 3;

/// Maximum number of players supported in a game.
const int kMaxPlayers = 10;

/// Minimum number of custom words required if using only custom words.
const int kMinCustomWords = 5;

/// Default timer duration in seconds (2 minutes).
const int kDefaultTimerSeconds = 120;

/// Minimum timer duration in seconds.
const int kMinTimerSeconds = 30;

/// Maximum timer duration in seconds (10 minutes).
const int kMaxTimerSeconds = 600;

/// Maximum characters shown in display contexts before truncating.
const int kMaxDisplayLength = 30;

/// Lightweight category metadata for the setup screen.
///
/// Keeps id, display name, and emoji available synchronously without
/// loading the full word-data JSON files.
class CategoryMeta {
  const CategoryMeta(this.id, this.displayName, this.emoji);

  final String id;
  final String displayName;
  final String emoji;
}

/// All 25 bundled categories with display metadata.
///
/// Order matches the canonical repository manifest.
const List<CategoryMeta> kAllCategories = <CategoryMeta>[
  CategoryMeta('everyday_objects', 'Everyday Objects', '🏠'),
  CategoryMeta('famous_people', 'Famous People', '⭐'),
  CategoryMeta('foods_drinks', 'Foods & Drinks', '🍕'),
  CategoryMeta('animals', 'Animals', '🐾'),
  CategoryMeta('brands_logos', 'Brands & Logos', '🏷️'),
  CategoryMeta('colors_shapes', 'Colors & Shapes', '🎨'),
  CategoryMeta('countries_cities', 'Countries & Cities', '🌍'),
  CategoryMeta('emotions_feelings', 'Emotions & Feelings', '💭'),
  CategoryMeta('hobbies_activities', 'Hobbies & Activities', '🎯'),
  CategoryMeta('internet_culture', 'Internet Culture', '💻'),
  CategoryMeta('kitchen_cooking', 'Kitchen & Cooking', '🍳'),
  CategoryMeta('movies_tv', 'Movies & TV', '🎬'),
  CategoryMeta('music_bands', 'Music & Bands', '🎵'),
  CategoryMeta('occupations', 'Occupations', '👔'),
  CategoryMeta('school_education', 'School & Education', '📚'),
  CategoryMeta('science_technology', 'Science & Technology', '🔬'),
  CategoryMeta('sports', 'Sports', '⚽'),
  CategoryMeta('superheroes', 'Superheroes', '🦸'),
  CategoryMeta('transportation', 'Transportation', '🚀'),
  CategoryMeta('video_games', 'Video Games', '🎮'),
  CategoryMeta('weather_nature', 'Weather & Nature', '🌿'),
  CategoryMeta('anime_general', 'Anime General', '🗾'),
  CategoryMeta('one_piece', 'One Piece', '🏴‍☠️'),
  CategoryMeta('harry_potter', 'Harry Potter', '⚡'),
  CategoryMeta('mythology', 'Mythology', '🏛️'),
];

/// Returns a display-safe version of [name].
///
/// Names longer than [kMaxDisplayLength] are truncated with a trailing
/// ellipsis character (U+2026). The full name is always stored in state;
/// this helper is for UI labels outside the editable text field.
String truncateDisplayName(String name) {
  if (name.length <= kMaxDisplayLength) return name;
  return '${name.substring(0, kMaxDisplayLength)}\u2026';
}

/// State for the setup screen (player entry + category selection).
class SetupState {
  const SetupState({
    this.playerNames = const <String>['', '', ''],
    this.validationError,
    this.selectedCategoryIds = const <String>{},
    this.categoryError,
    this.imposterCount = 1,
    this.hintEnabled = true,
    this.timerEnabled = false,
    this.timerSeconds = kDefaultTimerSeconds,
    this.customWordsRaw = '',
    this.optionsError,
  });

  /// Current list of player name strings (one per text field).
  final List<String> playerNames;

  /// Global validation error for the player list (e.g. duplicate/empty).
  /// `null` when no error.
  final String? validationError;

  /// IDs of currently selected categories.
  final Set<String> selectedCategoryIds;

  /// Validation error for category selection. `null` when no error.
  final String? categoryError;

  /// Number of imposters (1 to playerCount - 1).
  final int imposterCount;

  /// Whether hints are enabled for imposters.
  final bool hintEnabled;

  /// Whether the discussion timer is enabled.
  final bool timerEnabled;

  /// Timer duration in seconds when enabled.
  final int timerSeconds;

  /// Raw custom words input (unparsed).
  final String customWordsRaw;

  /// Parsed custom words list.
  List<String> get customWords => _parseCustomWords(customWordsRaw);

  /// Validation error for options/start. `null` when no error.
  final String? optionsError;

  /// Parses custom words from raw input.
  static List<String> _parseCustomWords(String raw) {
    if (raw.trim().isEmpty) return <String>[];
    // Split by comma or newline
    final parts = raw.split(RegExp(r'[,\n]'));
    return parts.map((s) => s.trim()).where((s) => s.isNotEmpty).toList();
  }

  /// Maximum allowed imposters based on current player count.
  int get maxImposterCount => playerNames.length - 1;

  SetupState copyWith({
    List<String>? playerNames,
    String? Function()? validationError,
    Set<String>? selectedCategoryIds,
    String? Function()? categoryError,
    int? imposterCount,
    bool? hintEnabled,
    bool? timerEnabled,
    int? timerSeconds,
    String? customWordsRaw,
    String? Function()? optionsError,
  }) {
    return SetupState(
      playerNames: playerNames ?? this.playerNames,
      validationError:
          validationError != null ? validationError() : this.validationError,
      selectedCategoryIds: selectedCategoryIds ?? this.selectedCategoryIds,
      categoryError:
          categoryError != null ? categoryError() : this.categoryError,
      imposterCount: imposterCount ?? this.imposterCount,
      hintEnabled: hintEnabled ?? this.hintEnabled,
      timerEnabled: timerEnabled ?? this.timerEnabled,
      timerSeconds: timerSeconds ?? this.timerSeconds,
      customWordsRaw: customWordsRaw ?? this.customWordsRaw,
      optionsError: optionsError != null ? optionsError() : this.optionsError,
    );
  }
}

/// Manages player-entry state for the setup screen.
///
/// Lives in [ProviderScope] so state persists across navigation
/// within the same app session.
class SetupNotifier extends StateNotifier<SetupState> {
  SetupNotifier() : super(const SetupState());

  /// Update the name at [index].
  void updatePlayerName(int index, String name) {
    if (index < 0 || index >= state.playerNames.length) return;
    final updated = List<String>.from(state.playerNames);
    updated[index] = name;
    state = state.copyWith(
      playerNames: updated,
      validationError: () => null,
    );
  }

  /// Append a new empty player field, up to [kMaxPlayers].
  void addPlayer() {
    if (state.playerNames.length >= kMaxPlayers) return;
    final updated = List<String>.from(state.playerNames)..add('');
    state = state.copyWith(
      playerNames: updated,
      validationError: () => null,
    );
  }

  /// Remove player at [index]. No-op if player count would drop below
  /// [kMinPlayers].
  void removePlayer(int index) {
    if (state.playerNames.length <= kMinPlayers) return;
    if (index < 0 || index >= state.playerNames.length) return;
    final updated = List<String>.from(state.playerNames)..removeAt(index);

    // Clamp imposter count if needed
    final newMax = updated.length - 1;
    final newImposterCount = state.imposterCount.clamp(1, newMax);

    state = state.copyWith(
      playerNames: updated,
      validationError: () => null,
      imposterCount: newImposterCount,
    );
  }

  // ── Category selection ──────────────────────────────────────

  /// Toggle a single category's selection state.
  void toggleCategory(String id) {
    final updated = Set<String>.from(state.selectedCategoryIds);
    if (!updated.remove(id)) {
      updated.add(id);
    }
    state = state.copyWith(
      selectedCategoryIds: updated,
      categoryError: () => null,
      optionsError: () => null,
    );
  }

  /// Toggle all categories on or off.
  ///
  /// If every category is already selected, deselects all.
  /// Otherwise selects all 25.
  void toggleAllCategories() {
    final allIds = kAllCategories.map((CategoryMeta c) => c.id).toSet();
    if (state.selectedCategoryIds.length == allIds.length &&
        state.selectedCategoryIds.containsAll(allIds)) {
      state = state.copyWith(
        selectedCategoryIds: const <String>{},
        categoryError: () => null,
        optionsError: () => null,
      );
    } else {
      state = state.copyWith(
        selectedCategoryIds: allIds,
        categoryError: () => null,
        optionsError: () => null,
      );
    }
  }

  /// Validate category selection. Returns `true` if at least one
  /// category is selected.
  bool validateCategories() {
    if (state.selectedCategoryIds.isEmpty) {
      state = state.copyWith(
        categoryError: () => 'Select at least one category',
      );
      return false;
    }
    state = state.copyWith(categoryError: () => null);
    return true;
  }

  // ── Game options ────────────────────────────────────────────

  /// Set the number of imposters. Clamped to [1, playerCount - 1].
  void setImposterCount(int count) {
    final maxImposters = state.playerNames.length - 1;
    final clamped = count.clamp(1, maxImposters);
    state = state.copyWith(
      imposterCount: clamped,
      optionsError: () => null,
    );
  }

  /// Toggle hints on/off.
  void toggleHints() {
    state = state.copyWith(
      hintEnabled: !state.hintEnabled,
      optionsError: () => null,
    );
  }

  /// Set hints enabled directly.
  void setHintEnabled(bool enabled) {
    state = state.copyWith(
      hintEnabled: enabled,
      optionsError: () => null,
    );
  }

  /// Toggle timer on/off.
  void toggleTimer() {
    state = state.copyWith(
      timerEnabled: !state.timerEnabled,
      optionsError: () => null,
    );
  }

  /// Set timer enabled directly.
  void setTimerEnabled(bool enabled) {
    state = state.copyWith(
      timerEnabled: enabled,
      optionsError: () => null,
    );
  }

  /// Set timer duration in seconds. Clamped to [kMinTimerSeconds, kMaxTimerSeconds].
  void setTimerSeconds(int seconds) {
    final clamped = seconds.clamp(kMinTimerSeconds, kMaxTimerSeconds);
    state = state.copyWith(
      timerSeconds: clamped,
      optionsError: () => null,
    );
  }

  /// Set raw custom words input. Parsing happens automatically via getter.
  void setCustomWordsRaw(String raw) {
    state = state.copyWith(
      customWordsRaw: raw,
      optionsError: () => null,
    );
  }

  /// Returns true when player names are non-empty and unique.
  bool hasValidPlayers() {
    for (final name in state.playerNames) {
      if (name.trim().isEmpty) return false;
    }

    final seen = <String>{};
    for (final name in state.playerNames) {
      final normalized = name.trim().toLowerCase();
      if (!seen.add(normalized)) return false;
    }

    return true;
  }

  /// Validate the current options and store an error message if needed.
  void validateAndSetOptionsError() {
    final hasCategories = state.selectedCategoryIds.isNotEmpty;
    final uniqueCustomWordCount =
        _deduplicateCustomWords(state.customWords).length;

    if (!hasCategories && uniqueCustomWordCount < kMinCustomWords) {
      state = state.copyWith(
        optionsError: () =>
            'Select a category or enter at least $kMinCustomWords unique custom words to start',
      );
      return;
    }

    state = state.copyWith(optionsError: () => null);
  }

  /// Check if the game can be started.
  /// Returns true if all validation passes.
  bool canStartGame() {
    if (!hasValidPlayers()) return false;

    // Check word source: need either categories OR enough custom words
    final hasCategories = state.selectedCategoryIds.isNotEmpty;
    final uniqueCustomWordCount =
        _deduplicateCustomWords(state.customWords).length;

    if (!hasCategories && uniqueCustomWordCount < kMinCustomWords) {
      return false;
    }

    return true;
  }

  /// Return a deduplicated list of custom words (case-insensitive, trimmed).
  /// Preserves first-occurrence order.
  static List<String> _deduplicateCustomWords(List<String> words) {
    final seen = <String>{};
    final result = <String>[];
    for (final word in words) {
      final key = word.trim().toLowerCase();
      if (key.isEmpty) continue;
      if (seen.add(key)) {
        result.add(word.trim());
      }
    }
    return result;
  }

  /// Reset game options to defaults (keeps players and categories).
  void resetOptionsToDefaults() {
    state = state.copyWith(
      imposterCount: 1,
      hintEnabled: true,
      timerEnabled: false,
      timerSeconds: kDefaultTimerSeconds,
      customWordsRaw: '',
      optionsError: () => null,
    );
  }

  /// Reset the setup state to a fresh new game.
  ///
  /// Clears all players, categories, custom words, and options back to the
  /// initial defaults.
  void resetForNewGame() {
    state = const SetupState();
  }

  /// Reset setup state while keeping the provided player names.
  ///
  /// Used when starting a new round with the same players but fresh setup
  /// options and no selected categories or custom words.
  void resetForSamePlayers(List<String> playerNames) {
    state = SetupState(playerNames: List<String>.from(playerNames));
  }

  /// Build a GameConfig from the current state.
  /// Throws [StateError] if canStartGame() returns false.
  GameConfig buildGameConfig() {
    if (!canStartGame()) {
      throw StateError('Cannot start game: validation failed');
    }

    return GameConfig(
      playerNames: List<String>.from(state.playerNames),
      selectedCategoryIds: List<String>.from(state.selectedCategoryIds),
      customWords: List<String>.from(state.customWords),
      imposterCount: state.imposterCount,
      hintEnabled: state.hintEnabled,
      timerEnabled: state.timerEnabled,
      timerSeconds: state.timerSeconds,
    );
  }

  /// Validate player names. Returns `true` if valid.
  ///
  /// Rules:
  /// - All names must be non-empty after trimming whitespace.
  /// - No duplicate names (case-insensitive, after trimming).
  bool validatePlayers() {
    final names = state.playerNames;

    // Check empty / whitespace-only
    for (int i = 0; i < names.length; i++) {
      if (names[i].trim().isEmpty) {
        state = state.copyWith(
          validationError: () => 'All player names are required',
        );
        return false;
      }
    }

    // Check duplicates (case-insensitive, trimmed)
    final seen = <String>{};
    for (final name in names) {
      final normalized = name.trim().toLowerCase();
      if (!seen.add(normalized)) {
        state = state.copyWith(
          validationError: () => 'Player names must be unique',
        );
        return false;
      }
    }

    state = state.copyWith(validationError: () => null);
    return true;
  }
}

/// Riverpod provider for setup screen state.
final setupProvider = StateNotifierProvider<SetupNotifier, SetupState>((ref) {
  return SetupNotifier();
});
