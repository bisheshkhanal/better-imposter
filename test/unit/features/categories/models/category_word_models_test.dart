import 'package:better_imposter/features/categories/models/category.dart';
import 'package:better_imposter/features/categories/models/word_entry.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('WordEntry', () {
    test('deserializes valid JSON', () {
      final WordEntry entry = WordEntry.fromJson(<String, dynamic>{
        'word': 'Espresso',
        'hints': <String>['crema', 'tamper', 'portafilter'],
      });

      expect(entry.word, 'Espresso');
      expect(entry.hints, <String>['crema', 'tamper', 'portafilter']);
    });

    test('serializes to JSON', () {
      const WordEntry entry = WordEntry(
        word: 'Sushi',
        hints: <String>['nori', 'shari', 'wasabi'],
      );

      expect(entry.toJson(), <String, dynamic>{
        'word': 'Sushi',
        'hints': <String>['nori', 'shari', 'wasabi'],
      });
    });

    test('throws descriptive error when hints are not exactly three', () {
      expect(
        () => WordEntry.fromJson(<String, dynamic>{
          'word': 'Sushi',
          'hints': <String>['nori', 'wasabi'],
        }),
        throwsA(
          isA<FormatException>().having(
            (FormatException exception) => exception.message,
            'message',
            contains('exactly 3 hints'),
          ),
        ),
      );
    });

    test('throws descriptive error when word is blank after trimming', () {
      expect(
        () => WordEntry.fromJson(<String, dynamic>{
          'word': '   ',
          'hints': <String>['one', 'two', 'three'],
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

    test('throws descriptive error when any hint is blank after trimming', () {
      expect(
        () => WordEntry.fromJson(<String, dynamic>{
          'word': 'Sushi',
          'hints': <String>['nori', '   ', 'wasabi'],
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
            'hints': <String>['crema', 'tamper', 'portafilter'],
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
            hints: <String>['crema', 'tamper', 'portafilter'],
          ),
        ],
      );

      expect(category.toJson(), <String, dynamic>{
        'id': 'foods_drinks',
        'displayName': 'Foods & Drinks',
        'words': <Map<String, dynamic>>[
          <String, dynamic>{
            'word': 'Espresso',
            'hints': <String>['crema', 'tamper', 'portafilter'],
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
              'hints': <String>['crema', 'tamper', 'portafilter'],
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
              'hints': <String>['crema', 'tamper', 'portafilter'],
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
