import 'dart:convert';
import 'dart:math';

import 'package:better_imposter/features/categories/data/categories_repository.dart';
import 'package:flutter_test/flutter_test.dart';

const List<String> _expectedCategoryIds = <String>[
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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('CategoriesRepository', () {
    test('loadCategory parses one category JSON', () async {
      final CategoriesRepository repository = CategoriesRepository(
        categoryIds: const <String>['foods_drinks'],
        assetLoader: (_) async => jsonEncode(<String, dynamic>{
          'id': 'foods_drinks',
          'displayName': 'Foods & Drinks',
          'words': <Map<String, dynamic>>[
            <String, dynamic>{
              'word': 'Espresso',
              'hint': 'crema',
            },
          ],
        }),
      );

      final category = await repository.loadCategory('foods_drinks');

      expect(category.id, 'foods_drinks');
      expect(category.words.single.word, 'Espresso');
    });

    test('loadCategory caches results and retries after a failure', () async {
      int calls = 0;
      bool fail = true;
      final CategoriesRepository repository = CategoriesRepository(
        categoryIds: const <String>['foods_drinks'],
        assetLoader: (_) async {
          calls++;
          if (fail) throw Exception('offline');
          return jsonEncode(<String, dynamic>{
            'id': 'foods_drinks',
            'displayName': 'Foods & Drinks',
            'words': <Map<String, dynamic>>[
              <String, dynamic>{'word': 'Espresso', 'hint': 'crema'},
            ],
          });
        },
      );

      await repository.preload();
      expect(calls, 1);
      await expectLater(
        repository.loadCategory('foods_drinks'),
        throwsA(isA<FormatException>()),
      );
      expect(calls, 2, reason: 'failed loads are evicted and retried');

      fail = false;
      await repository.loadCategory('foods_drinks');
      await repository.loadCategory('foods_drinks');
      expect(calls, 3, reason: 'successful loads are cached');
    });

    test('loadCategory throws descriptive error for malformed JSON', () async {
      final CategoriesRepository repository = CategoriesRepository(
        categoryIds: const <String>['foods_drinks'],
        assetLoader: (_) async => '{bad',
      );

      await expectLater(
        () => repository.loadCategory('foods_drinks'),
        throwsA(
          isA<FormatException>().having(
            (FormatException exception) => exception.message,
            'message',
            allOf(
              contains('foods_drinks'),
              contains('Malformed category JSON'),
            ),
          ),
        ),
      );
    });

    test('loadAll validates category IDs are unique', () async {
      final CategoriesRepository repository = CategoriesRepository(
        categoryIds: const <String>['alpha', 'alpha'],
        assetLoader: (_) async => jsonEncode(<String, dynamic>{
          'id': 'alpha',
          'displayName': 'Alpha',
          'words': <Map<String, dynamic>>[
            <String, dynamic>{
              'word': 'One',
              'hint': 'one',
            },
          ],
        }),
      );

      await expectLater(
        repository.loadAll,
        throwsA(
          isA<FormatException>().having(
            (FormatException exception) => exception.message,
            'message',
            contains('Duplicate category id'),
          ),
        ),
      );
    });

    test('loadAll validates duplicate words across full dataset', () async {
      final Map<String, String> jsonByAssetPath = <String, String>{
        'assets/words/alpha.json': jsonEncode(<String, dynamic>{
          'id': 'alpha',
          'displayName': 'Alpha',
          'words': <Map<String, dynamic>>[
            <String, dynamic>{
              'word': 'Shared',
              'hint': 'alpha',
            },
          ],
        }),
        'assets/words/beta.json': jsonEncode(<String, dynamic>{
          'id': 'beta',
          'displayName': 'Beta',
          'words': <Map<String, dynamic>>[
            <String, dynamic>{
              'word': 'shared',
              'hint': 'beta',
            },
          ],
        }),
      };
      final CategoriesRepository repository = CategoriesRepository(
        categoryIds: const <String>['alpha', 'beta'],
        assetLoader: (String assetPath) async => jsonByAssetPath[assetPath]!,
      );

      await expectLater(
        repository.loadAll,
        throwsA(
          isA<FormatException>().having(
            (FormatException exception) => exception.message,
            'message',
            allOf(contains('Duplicate word'), contains('shared')),
          ),
        ),
      );
    });

    test('getRandomWord throws ArgumentError for empty selection', () async {
      final CategoriesRepository repository = CategoriesRepository();

      await expectLater(
        () => repository.getRandomWord(const <String>[]),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('getRandomWord returns words only from selected categories', () async {
      final Map<String, String> jsonByAssetPath = <String, String>{
        'assets/words/alpha.json': jsonEncode(<String, dynamic>{
          'id': 'alpha',
          'displayName': 'Alpha',
          'words': <Map<String, dynamic>>[
            <String, dynamic>{
              'word': 'AlphaWord',
              'hint': 'alpha',
            },
          ],
        }),
        'assets/words/beta.json': jsonEncode(<String, dynamic>{
          'id': 'beta',
          'displayName': 'Beta',
          'words': <Map<String, dynamic>>[
            <String, dynamic>{
              'word': 'BetaWord',
              'hint': 'beta',
            },
          ],
        }),
      };
      final CategoriesRepository repository = CategoriesRepository(
        categoryIds: const <String>['alpha', 'beta'],
        assetLoader: (String assetPath) async => jsonByAssetPath[assetPath]!,
        random: Random(0),
      );

      for (int index = 0; index < 30; index++) {
        final word = await repository.getRandomWord(const <String>['alpha']);
        expect(word.word, 'AlphaWord');
      }
    });

    test('asset categories are complete and schema-valid', () async {
      final CategoriesRepository repository = CategoriesRepository();

      final categories = await repository.loadAll();
      final List<String> loadedIds =
          categories.map((category) => category.id).toList();
      final Set<String> uniqueWords = <String>{};

      expect(categories, hasLength(25));
      expect(loadedIds.toSet(), equals(_expectedCategoryIds.toSet()));

      for (final category in categories) {
        expect(
          category.words.length,
          greaterThanOrEqualTo(30),
          reason: 'Category ${category.id} should have at least 30 words.',
        );
        for (final word in category.words) {
          expect(word.word.trim(), isNotEmpty);
          expect(word.hint.trim(), isNotEmpty);
          expect(word.hint.trim(), isNot(contains(RegExp(r'\s'))));
          expect(
            word.word.toLowerCase().contains(word.hint.toLowerCase()),
            isFalse,
            reason: '${word.hint} contains the word ${word.word}.',
          );
          expect(
            uniqueWords.add(word.word.trim().toLowerCase()),
            isTrue,
            reason: 'Duplicate word found: ${word.word}.',
          );
        }
      }
    });

    test(
        'asset categories do not contain placeholder or numbered template content',
        () async {
      final CategoriesRepository repository = CategoriesRepository();
      final categories = await repository.loadAll();

      final RegExp numberedTemplatePattern = RegExp(r'\b\d{2}\b');
      final RegExp placeholderStemPattern = RegExp(
        r'^(Object|Figure|Dish|Animal|Brand|Palette|Place|Emotion|Hobby|Meme|Kitchen Skill|Screen Title|Music Act|Profession|Study Topic|Tech Concept|Sport|Hero|Transit Mode|Game Title|Nature Phenomenon|Anime Trope|One Piece Term|Wizarding Term|Mythic Figure)\s+\d{2}$',
      );

      for (final category in categories) {
        for (final entry in category.words) {
          expect(
            placeholderStemPattern.hasMatch(entry.word),
            isFalse,
            reason:
                'Placeholder word stem found in ${category.id}: ${entry.word}',
          );
          expect(
            numberedTemplatePattern.hasMatch(entry.word),
            isFalse,
            reason:
                'Numbered template found in word for ${category.id}: ${entry.word}',
          );

          expect(
            numberedTemplatePattern.hasMatch(entry.hint),
            isFalse,
            reason:
                'Numbered template found in hint for ${category.id}: ${entry.hint}',
          );
        }
      }
    });
  });
}
