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
              'hints': <String>['crema', 'tamper', 'portafilter'],
            },
          ],
        }),
      );

      final category = await repository.loadCategory('foods_drinks');

      expect(category.id, 'foods_drinks');
      expect(category.words.single.word, 'Espresso');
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
              'hints': <String>['h1', 'h2', 'h3'],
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
              'hints': <String>['a1', 'a2', 'a3'],
            },
          ],
        }),
        'assets/words/beta.json': jsonEncode(<String, dynamic>{
          'id': 'beta',
          'displayName': 'Beta',
          'words': <Map<String, dynamic>>[
            <String, dynamic>{
              'word': 'shared',
              'hints': <String>['b1', 'b2', 'b3'],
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
              'hints': <String>['a1', 'a2', 'a3'],
            },
          ],
        }),
        'assets/words/beta.json': jsonEncode(<String, dynamic>{
          'id': 'beta',
          'displayName': 'Beta',
          'words': <Map<String, dynamic>>[
            <String, dynamic>{
              'word': 'BetaWord',
              'hints': <String>['b1', 'b2', 'b3'],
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
          expect(word.hints, hasLength(3));
          expect(word.hints.every((hint) => hint.trim().isNotEmpty), isTrue);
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

          for (final hint in entry.hints) {
            expect(
              numberedTemplatePattern.hasMatch(hint),
              isFalse,
              reason:
                  'Numbered template found in hint for ${category.id}: $hint',
            );
          }
        }
      }
    });
  });
}
