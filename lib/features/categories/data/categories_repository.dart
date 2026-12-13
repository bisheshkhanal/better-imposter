import 'dart:convert';
import 'dart:math';

import 'package:better_imposter/features/categories/models/category.dart';
import 'package:better_imposter/features/categories/models/word_entry.dart';
import 'package:flutter/services.dart';

typedef CategoryAssetLoader = Future<String> Function(String assetPath);

class CategoriesRepository {
  CategoriesRepository({
    List<String>? categoryIds,
    CategoryAssetLoader? assetLoader,
    Random? random,
  })  : _categoryIds = categoryIds ?? _defaultCategoryIds,
        _assetLoader = assetLoader ?? rootBundle.loadString,
        _random = random ?? Random.secure();

  static const List<String> _defaultCategoryIds = <String>[
    'everyday_objects',
    'famous_people',
    'foods_drinks',
    'animals',
    'brands_logos',
    'colors_shapes',
    'countries_cities',
    'emotions_feelings',
    'hobbies_activities',
    'internet_culture',
    'kitchen_cooking',
    'movies_tv',
    'music_bands',
    'occupations',
    'school_education',
    'science_technology',
    'sports',
    'superheroes',
    'transportation',
    'video_games',
    'weather_nature',
    'anime_general',
    'one_piece',
    'harry_potter',
    'mythology',
  ];

  final List<String> _categoryIds;
  final CategoryAssetLoader _assetLoader;
  final Random _random;

  /// Parsed categories by id. Failed loads are evicted so they can retry.
  final Map<String, Future<Category>> _cache = <String, Future<Category>>{};

  /// Loads and caches every bundled category in parallel, ignoring failures.
  ///
  /// Called once at app start so the first Start round is instant on web,
  /// where each category file is a separate network request.
  Future<void> preload() async {
    await Future.wait(
      _categoryIds.map(
        (String id) => loadCategory(id).then<void>((_) {}, onError: (_) {}),
      ),
    );
  }

  Future<Category> loadCategory(String id) {
    if (id.trim().isEmpty) {
      throw ArgumentError.value(id, 'id', 'Category id cannot be empty.');
    }
    final String normalizedId = id.trim();
    final Future<Category> pending =
        _cache.putIfAbsent(normalizedId, () => _parseCategory(normalizedId));
    pending.then<void>((_) {}, onError: (Object _) {
      _cache.remove(normalizedId);
    });
    return pending;
  }

  Future<Category> _parseCategory(String normalizedId) async {
    final String assetPath = _assetPathForId(normalizedId);

    try {
      final String rawJson = await _assetLoader(assetPath);
      final dynamic decoded = jsonDecode(rawJson);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Category JSON root must be an object.');
      }

      final Category category = Category.fromJson(decoded);

      if (category.id != normalizedId) {
        throw FormatException(
          'Category id mismatch in $assetPath. Expected "$normalizedId" but found "${category.id}".',
        );
      }

      return category;
    } on FormatException catch (exception) {
      throw FormatException(
        'Malformed category JSON for "$normalizedId" at "$assetPath": ${exception.message}',
      );
    } on Object catch (exception) {
      throw FormatException(
        'Unable to load category "$normalizedId" at "$assetPath": $exception',
      );
    }
  }

  Future<List<Category>> loadAll() async {
    _assertUniqueCategoryIds();

    final List<Category> categories = <Category>[];
    for (final String id in _categoryIds) {
      categories.add(await loadCategory(id));
    }

    _validateGlobalWordUniqueness(categories);

    return categories;
  }

  Future<WordEntry> getRandomWord(List<String> categoryIds) async {
    if (categoryIds.isEmpty) {
      throw ArgumentError.value(categoryIds, 'categoryIds',
          'At least one category must be selected.');
    }

    final Set<String> normalizedSelection = categoryIds
        .map((String id) => id.trim())
        .where((String id) => id.isNotEmpty)
        .toSet();
    if (normalizedSelection.isEmpty) {
      throw ArgumentError.value(categoryIds, 'categoryIds',
          'At least one category must be selected.');
    }

    final List<WordEntry> pool = <WordEntry>[];
    for (final String id in normalizedSelection) {
      final Category category = await loadCategory(id);
      pool.addAll(category.words);
    }

    if (pool.isEmpty) {
      throw StateError(
          'No words available for selected categories: ${normalizedSelection.join(', ')}');
    }

    final int index = _random.nextInt(pool.length);
    return pool[index];
  }

  String _assetPathForId(String id) => 'assets/words/$id.json';

  void _assertUniqueCategoryIds() {
    final Set<String> seenIds = <String>{};
    for (final String id in _categoryIds) {
      if (!seenIds.add(id)) {
        throw FormatException(
            'Duplicate category id in repository manifest: "$id".');
      }
    }
  }

  void _validateGlobalWordUniqueness(List<Category> categories) {
    final Map<String, String> wordToCategory = <String, String>{};
    for (final Category category in categories) {
      for (final WordEntry entry in category.words) {
        final String normalizedWord = entry.word.trim().toLowerCase();
        final String? existingCategory = wordToCategory[normalizedWord];
        if (existingCategory != null) {
          throw FormatException(
            'Duplicate word "${entry.word}" found in categories "$existingCategory" and "${category.id}".',
          );
        }
        wordToCategory[normalizedWord] = category.id;
      }
    }
  }
}
