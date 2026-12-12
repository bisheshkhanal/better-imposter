import 'package:better_imposter/features/categories/models/category.dart';
import 'package:better_imposter/features/categories/models/word_entry.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('WordEntry', () {
    test('deserializes valid JSON', () {
      final WordEntry entry = WordEntry.fromJson(<String, dynamic>{
        'word': 'Espresso',
        'hint': 'crema',
      });

      expect(entry.word, 'Espresso');
      expect(entry.hint, 'crema');
    });

    test('trims the word and hint', () {
      final WordEntry entry = WordEntry.fromJson(<String, dynamic>{
        'word': '  Espresso  ',
        'hint': '  crema  ',
      });

      expect(entry.word, 'Espresso');
      expect(entry.hint, 'crema');
    });

    test('serializes to JSON', () {
      const WordEntry entry = WordEntry(
        word: 'Sushi',
        hint: 'nori',
      );

      expect(entry.toJson(), <String, dynamic>{
        'word': 'Sushi',
        'hint': 'nori',
      });
    });

    test('throws descriptive error when hint is not a string', () {
      expect(
        () => WordEntry.fromJson(<String, dynamic>{
          'word': 'Sushi',
          'hint': <String>['nori'],
        }),
        throwsA(
          isA<FormatException>().having(
            (FormatException exception) => exception.message,
            'message',
            contains('non-empty'),
          ),
        ),
      );
    });

    test('throws descriptive error when word is blank after trimming', () {
      expect(
        () => WordEntry.fromJson(<String, dynamic>{
          'word': '   ',
          'hint': 'crema',
        }),
        throwsA(
          isA<FormatException>().having(
            (FormatException exception) => exception.message,
            'message',
            contains('non-empty'),
          ),
        ),
      );
    });

    test('throws descriptive error when hint is blank after trimming', () {
      expect(
        () => WordEntry.fromJson(<String, dynamic>{
          'word': 'Sushi',
          'hint': '   ',
        }),
        throwsA(
          isA<FormatException>().having(
            (FormatException exception) => exception.message,
            'message',
            contains('non-empty'),
          ),
        ),
      );
    });
  });

  group('Category', () {
    test('deserializes valid JSON', () {
      final Category category = Category.fromJson(<String, dynamic>{
        'id': 'foods_drinks',
        'displayName': 'Foods & Drinks',
        'words': <Map<String, dynamic>>[
          <String, dynamic>{
            'word': 'Espresso',
            'hint': 'crema',
          },
        ],
      });

      expect(category.id, 'foods_drinks');
      expect(category.displayName, 'Foods & Drinks');
      expect(category.words.single.word, 'Espresso');
    });

    test('serializes to JSON', () {
      const Category category = Category(
        id: 'foods_drinks',
        displayName: 'Foods & Drinks',
        words: <WordEntry>[
          WordEntry(
            word: 'Espresso',
            hint: 'crema',
          ),
        ],
      );

      expect(category.toJson(), <String, dynamic>{
        'id': 'foods_drinks',
        'displayName': 'Foods & Drinks',
        'words': <Map<String, dynamic>>[
          <String, dynamic>{
            'word': 'Espresso',
            'hint': 'crema',
          },
        ],
      });
    });

    test('throws descriptive error when id is blank after trimming', () {
      expect(
        () => Category.fromJson(<String, dynamic>{
          'id': '  ',
          'displayName': 'Foods & Drinks',
          'words': <Map<String, dynamic>>[
            <String, dynamic>{
              'word': 'Espresso',
              'hint': 'crema',
            },
          ],
        }),
        throwsA(
          isA<FormatException>().having(
            (FormatException exception) => exception.message,
            'message',
            contains('Category id must be non-empty'),
          ),
        ),
      );
    });

    test('throws descriptive error when displayName is blank after trimming',
        () {
      expect(
        () => Category.fromJson(<String, dynamic>{
          'id': 'foods_drinks',
          'displayName': '   ',
          'words': <Map<String, dynamic>>[
            <String, dynamic>{
              'word': 'Espresso',
              'hint': 'crema',
            },
          ],
        }),
        throwsA(
          isA<FormatException>().having(
            (FormatException exception) => exception.message,
            'message',
            contains('Category displayName must be non-empty'),
          ),
        ),
      );
    });
  });
}
