import 'dart:convert';

import 'package:better_imposter/features/setup/providers/setup_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SavedSetup {
  const SavedSetup({
    required this.playerNames,
    required this.selectedCategoryIds,
    required this.imposterCount,
    required this.hintEnabled,
    required this.timerEnabled,
    required this.timerSeconds,
    required this.customWordsRaw,
  });

  factory SavedSetup.fromJson(Map<String, dynamic> json) {
    final String? rawPlayers =
        json['playerNames'] is List ? null : json['playerNames']?.toString();
    final List<dynamic> rawPlayerList =
        json['playerNames'] is List ? json['playerNames'] as List<dynamic> : [];
    final List<String> playerNames = (rawPlayers == null
            ? rawPlayerList.whereType<String>()
            : <String>[rawPlayers])
        .take(kMaxPlayers)
        .toList(growable: true);
    if (playerNames.length < kMinPlayers) {
      playerNames
          .addAll(List<String>.filled(kMinPlayers - playerNames.length, ''));
    }

    final Set<String> knownCategoryIds =
        kAllCategories.map((CategoryMeta category) => category.id).toSet();
    final Set<String> selectedCategoryIds = json['selectedCategoryIds'] is List
        ? (json['selectedCategoryIds'] as List<dynamic>)
            .whereType<String>()
            .where(knownCategoryIds.contains)
            .toSet()
        : <String>{};
    final int maxImposters = playerNames.length - 1;
    final int imposterCount =
        _readInt(json['imposterCount'], 1).clamp(1, maxImposters);

    return SavedSetup(
      playerNames: List<String>.unmodifiable(playerNames),
      selectedCategoryIds: Set<String>.unmodifiable(selectedCategoryIds),
      imposterCount: imposterCount,
      hintEnabled:
          json['hintEnabled'] is bool ? json['hintEnabled'] as bool : true,
      timerEnabled:
          json['timerEnabled'] is bool ? json['timerEnabled'] as bool : false,
      timerSeconds: _readInt(json['timerSeconds'], kDefaultTimerSeconds)
          .clamp(kMinTimerSeconds, kMaxTimerSeconds),
      customWordsRaw: json['customWordsRaw'] is String
          ? json['customWordsRaw'] as String
          : '',
    );
  }

  final List<String> playerNames;
  final Set<String> selectedCategoryIds;
  final int imposterCount;
  final bool hintEnabled;
  final bool timerEnabled;
  final int timerSeconds;
  final String customWordsRaw;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'playerNames': playerNames,
      'selectedCategoryIds': selectedCategoryIds.toList(),
      'imposterCount': imposterCount,
      'hintEnabled': hintEnabled,
      'timerEnabled': timerEnabled,
      'timerSeconds': timerSeconds,
      'customWordsRaw': customWordsRaw,
    };
  }

  static int _readInt(Object? value, int fallback) {
    return value is int
        ? value
        : int.tryParse(value?.toString() ?? '') ?? fallback;
  }
}

abstract class SetupStorage {
  SavedSetup? load();
  Future<void> save(SavedSetup setup);
  Future<void> clear();
}

class NoOpSetupStorage implements SetupStorage {
  const NoOpSetupStorage();

  @override
  SavedSetup? load() => null;

  @override
  Future<void> save(SavedSetup setup) async {}

  @override
  Future<void> clear() async {}
}

class SharedPreferencesSetupStorage implements SetupStorage {
  SharedPreferencesSetupStorage(this._preferences);

  static const String key = 'better_imposter.saved_setup';
  final SharedPreferences _preferences;

  @override
  SavedSetup? load() {
    final String? encoded = _preferences.getString(key);
    if (encoded == null) return null;
    try {
      final Object? decoded = jsonDecode(encoded);
      if (decoded is! Map<String, dynamic>) return null;
      return SavedSetup.fromJson(decoded);
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
  }

  @override
  Future<void> save(SavedSetup setup) {
    return _preferences.setString(key, jsonEncode(setup.toJson())).then((_) {});
  }

  @override
  Future<void> clear() {
    return _preferences.remove(key).then((_) {});
  }
}
