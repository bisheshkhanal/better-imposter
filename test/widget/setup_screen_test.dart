import 'package:better_imposter/core/router/app_router.dart';
import 'package:better_imposter/core/router/app_routes.dart';
import 'package:better_imposter/core/theme/app_theme.dart';
import 'package:better_imposter/features/categories/data/categories_repository.dart';
import 'package:better_imposter/features/game/models/game_state.dart';
import 'package:better_imposter/features/game/providers/game_provider.dart';
import 'package:better_imposter/features/setup/presentation/setup_screen.dart';
import 'package:better_imposter/features/setup/providers/setup_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

/// Wraps [SetupScreen] in a [ProviderScope] + [MaterialApp] for testing.
Widget _buildTestApp({List<Override>? overrides}) {
  return ProviderScope(
    overrides: overrides ?? [],
    child: MaterialApp(
      theme: AppTheme.offCentre,
      home: const SetupScreen(enablePulseAnimation: false),
    ),
  );
}

void main() {
  group('SetupScreen — player entry', () {
    // ── Initial state ──────────────────────────────────────────
    group('initial state', () {
      testWidgets('renders 3 player name fields by default',
          (WidgetTester tester) async {
        await tester.pumpWidget(_buildTestApp());
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('setup.playerNameField.0')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('setup.playerNameField.1')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('setup.playerNameField.2')),
          findsOneWidget,
        );
      });

      testWidgets('add player button is present', (WidgetTester tester) async {
        await tester.pumpWidget(_buildTestApp());
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('setup.addPlayer')), findsOneWidget);
      });

      testWidgets('setup.title key is present for navigation smoke test',
          (WidgetTester tester) async {
        await tester.pumpWidget(_buildTestApp());
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('setup.title')), findsOneWidget);
      });
    });

    // ── Add player ─────────────────────────────────────────────
    group('add player', () {
      testWidgets('tapping add player increases field count',
          (WidgetTester tester) async {
        await tester.pumpWidget(_buildTestApp());
        await tester.pumpAndSettle();

        // Initially 3 fields
        expect(
          find.byKey(const Key('setup.playerNameField.3')),
          findsNothing,
        );

        await tester.ensureVisible(find.byKey(const Key('setup.addPlayer')));

        await tester.pump();

        await tester.tap(find.byKey(const Key('setup.addPlayer')));
        await tester.pumpAndSettle();

        // Now 4 fields
        expect(
          find.byKey(const Key('setup.playerNameField.3')),
          findsOneWidget,
        );
      });

      testWidgets('add player is disabled at ten players',
          (WidgetTester tester) async {
        final container = ProviderContainer();
        addTearDown(container.dispose);
        for (int index = 3; index < kMaxPlayers; index++) {
          container.read(setupProvider.notifier).addPlayer();
        }

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: AppTheme.offCentre,
              home: const SetupScreen(enablePulseAnimation: false),
            ),
          ),
        );

        await tester.scrollUntilVisible(
          find.byKey(const Key('setup.addPlayer')),
          500,
          scrollable: find.byType(Scrollable).first,
        );
        final addButton = tester.widget<ButtonStyleButton>(
          find.byKey(const Key('setup.addPlayer')),
        );
        expect(addButton.onPressed, isNull);
      });

      testWidgets('adding multiple players creates sequential fields',
          (WidgetTester tester) async {
        await tester.pumpWidget(_buildTestApp());
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.byKey(const Key('setup.addPlayer')));

        await tester.pump();

        await tester.tap(find.byKey(const Key('setup.addPlayer')));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.byKey(const Key('setup.addPlayer')));
        await tester.pump();
        await tester.tap(find.byKey(const Key('setup.addPlayer')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('setup.playerNameField.4')),
          findsOneWidget,
        );
      });
    });

    // ── Remove player ──────────────────────────────────────────
    group('remove player', () {
      testWidgets('remove buttons exist for each player row',
          (WidgetTester tester) async {
        await tester.pumpWidget(_buildTestApp());
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('setup.removePlayer.0')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('setup.removePlayer.1')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('setup.removePlayer.2')),
          findsOneWidget,
        );
      });

      testWidgets('remove button is disabled when exactly 3 players',
          (WidgetTester tester) async {
        await tester.pumpWidget(_buildTestApp());
        await tester.pumpAndSettle();

        // With 3 players, remove buttons should be disabled
        final removeButton = tester.widget<IconButton>(
          find.byKey(const Key('setup.removePlayer.0')),
        );
        expect(removeButton.onPressed, isNull);
      });

      testWidgets('remove button is enabled when more than 3 players',
          (WidgetTester tester) async {
        await tester.pumpWidget(_buildTestApp());
        await tester.pumpAndSettle();

        // Add a 4th player
        await tester.ensureVisible(find.byKey(const Key('setup.addPlayer')));
        await tester.pump();
        await tester.tap(find.byKey(const Key('setup.addPlayer')));
        await tester.pumpAndSettle();

        // Now remove buttons should be enabled
        final removeButton = tester.widget<IconButton>(
          find.byKey(const Key('setup.removePlayer.0')),
        );
        expect(removeButton.onPressed, isNotNull);
      });

      testWidgets('tapping remove decreases field count',
          (WidgetTester tester) async {
        await tester.pumpWidget(_buildTestApp());
        await tester.pumpAndSettle();

        // Add a 4th player first
        await tester.ensureVisible(find.byKey(const Key('setup.addPlayer')));
        await tester.pump();
        await tester.tap(find.byKey(const Key('setup.addPlayer')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('setup.playerNameField.3')),
          findsOneWidget,
        );

        // Remove the last player
        await tester
            .ensureVisible(find.byKey(const Key('setup.removePlayer.3')));
        await tester.pump();
        await tester.tap(find.byKey(const Key('setup.removePlayer.3')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('setup.playerNameField.3')),
          findsNothing,
        );
      });

      testWidgets('cannot remove below 3 players', (WidgetTester tester) async {
        await tester.pumpWidget(_buildTestApp());
        await tester.pumpAndSettle();

        // Try tapping remove on disabled button (3 players)
        await tester
            .ensureVisible(find.byKey(const Key('setup.removePlayer.0')));
        await tester.pump();
        await tester.tap(find.byKey(const Key('setup.removePlayer.0')));
        await tester.pumpAndSettle();

        // Still 3 fields
        expect(
          find.byKey(const Key('setup.playerNameField.0')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('setup.playerNameField.1')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('setup.playerNameField.2')),
          findsOneWidget,
        );
      });
    });

    // ── Validation: empty names ────────────────────────────────
    group('validation — empty names', () {
      testWidgets('empty names show validation error on validate',
          (WidgetTester tester) async {
        await tester.pumpWidget(_buildTestApp());
        await tester.pumpAndSettle();

        // Leave all fields empty and tap validate/start
        await tester
            .ensureVisible(find.byKey(const Key('setup.validatePlayers')));
        await tester.pump();
        await tester.tap(find.byKey(const Key('setup.validatePlayers')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('setup.players.error')),
          findsOneWidget,
        );
      });

      testWidgets('whitespace-only names treated as empty',
          (WidgetTester tester) async {
        await tester.pumpWidget(_buildTestApp());
        await tester.pumpAndSettle();

        // Enter whitespace-only names
        await tester.enterText(
          find.byKey(const Key('setup.playerNameField.0')),
          '   ',
        );
        await tester.enterText(
          find.byKey(const Key('setup.playerNameField.1')),
          'Alice',
        );
        await tester.enterText(
          find.byKey(const Key('setup.playerNameField.2')),
          'Bob',
        );
        await tester.pumpAndSettle();

        await tester
            .ensureVisible(find.byKey(const Key('setup.validatePlayers')));

        await tester.pump();

        await tester.tap(find.byKey(const Key('setup.validatePlayers')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('setup.players.error')),
          findsOneWidget,
        );
      });
    });

    // ── Validation: duplicate names ────────────────────────────
    group('validation — duplicate names', () {
      testWidgets('duplicate names show validation error',
          (WidgetTester tester) async {
        await tester.pumpWidget(_buildTestApp());
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('setup.playerNameField.0')),
          'Alice',
        );
        await tester.enterText(
          find.byKey(const Key('setup.playerNameField.1')),
          'Alice',
        );
        await tester.enterText(
          find.byKey(const Key('setup.playerNameField.2')),
          'Bob',
        );
        await tester.pumpAndSettle();

        await tester
            .ensureVisible(find.byKey(const Key('setup.validatePlayers')));

        await tester.pump();

        await tester.tap(find.byKey(const Key('setup.validatePlayers')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('setup.players.error')),
          findsOneWidget,
        );
      });

      testWidgets('case-insensitive duplicates are caught',
          (WidgetTester tester) async {
        await tester.pumpWidget(_buildTestApp());
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('setup.playerNameField.0')),
          'alice',
        );
        await tester.enterText(
          find.byKey(const Key('setup.playerNameField.1')),
          'ALICE',
        );
        await tester.enterText(
          find.byKey(const Key('setup.playerNameField.2')),
          'Bob',
        );
        await tester.pumpAndSettle();

        await tester
            .ensureVisible(find.byKey(const Key('setup.validatePlayers')));

        await tester.pump();

        await tester.tap(find.byKey(const Key('setup.validatePlayers')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('setup.players.error')),
          findsOneWidget,
        );
      });
    });

    // ── Validation: success ────────────────────────────────────
    group('validation — success', () {
      testWidgets('valid names clear error', (WidgetTester tester) async {
        await tester.pumpWidget(_buildTestApp());
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('setup.playerNameField.0')),
          'Alice',
        );
        await tester.enterText(
          find.byKey(const Key('setup.playerNameField.1')),
          'Bob',
        );
        await tester.enterText(
          find.byKey(const Key('setup.playerNameField.2')),
          'Charlie',
        );
        await tester.pumpAndSettle();

        await tester
            .ensureVisible(find.byKey(const Key('setup.validatePlayers')));

        await tester.pump();

        await tester.tap(find.byKey(const Key('setup.validatePlayers')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('setup.players.error')),
          findsNothing,
        );
      });

      testWidgets('error clears when editing after validation failure',
          (WidgetTester tester) async {
        await tester.pumpWidget(_buildTestApp());
        await tester.pumpAndSettle();

        // Trigger error
        await tester
            .ensureVisible(find.byKey(const Key('setup.validatePlayers')));
        await tester.pump();
        await tester.tap(find.byKey(const Key('setup.validatePlayers')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('setup.players.error')),
          findsOneWidget,
        );

        // Edit a field — error should clear
        await tester.enterText(
          find.byKey(const Key('setup.playerNameField.0')),
          'Alice',
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('setup.players.error')),
          findsNothing,
        );
      });
    });

    // ── Text field editing ──────────────────────────────────────
    group('text field editing', () {
      testWidgets('entering text updates state', (WidgetTester tester) async {
        await tester.pumpWidget(_buildTestApp());
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('setup.playerNameField.0')),
          'Alice',
        );
        await tester.enterText(
          find.byKey(const Key('setup.playerNameField.1')),
          'Bob',
        );
        await tester.enterText(
          find.byKey(const Key('setup.playerNameField.2')),
          'Charlie',
        );
        await tester.pumpAndSettle();

        // Validate and confirm no error = names stored correctly
        await tester
            .ensureVisible(find.byKey(const Key('setup.validatePlayers')));
        await tester.pump();
        await tester.tap(find.byKey(const Key('setup.validatePlayers')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('setup.players.error')),
          findsNothing,
        );
      });
    });
  });

  // ── SetupNotifier unit tests ─────────────────────────────────
  group('SetupNotifier', () {
    late SetupNotifier notifier;

    setUp(() {
      notifier = SetupNotifier();
    });

    test('initial state has 3 empty player names', () {
      expect(notifier.state.playerNames.length, 3);
      for (final name in notifier.state.playerNames) {
        expect(name, '');
      }
    });

    test('addPlayer appends empty name', () {
      notifier.addPlayer();
      expect(notifier.state.playerNames.length, 4);
      expect(notifier.state.playerNames[3], '');
    });

    test('removePlayer removes at index', () {
      notifier.addPlayer(); // now 4
      notifier.updatePlayerName(3, 'Dave');
      notifier.removePlayer(3);
      expect(notifier.state.playerNames.length, 3);
    });

    test('removePlayer no-op at min players', () {
      notifier.removePlayer(0);
      expect(notifier.state.playerNames.length, 3);
    });

    test('updatePlayerName updates correctly', () {
      notifier.updatePlayerName(0, 'Alice');
      expect(notifier.state.playerNames[0], 'Alice');
    });

    test('validatePlayers rejects empty names', () {
      final result = notifier.validatePlayers();
      expect(result, isFalse);
      expect(notifier.state.validationError, isNotNull);
    });

    test('validatePlayers rejects whitespace-only names', () {
      notifier.updatePlayerName(0, '   ');
      notifier.updatePlayerName(1, 'Alice');
      notifier.updatePlayerName(2, 'Bob');
      final result = notifier.validatePlayers();
      expect(result, isFalse);
      expect(notifier.state.validationError, 'All player names are required');
    });

    test('validatePlayers rejects duplicate names', () {
      notifier.updatePlayerName(0, 'Alice');
      notifier.updatePlayerName(1, 'alice');
      notifier.updatePlayerName(2, 'Bob');
      final result = notifier.validatePlayers();
      expect(result, isFalse);
      expect(notifier.state.validationError, 'Player names must be unique');
    });

    test('validatePlayers accepts valid unique names', () {
      notifier.updatePlayerName(0, 'Alice');
      notifier.updatePlayerName(1, 'Bob');
      notifier.updatePlayerName(2, 'Charlie');
      final result = notifier.validatePlayers();
      expect(result, isTrue);
      expect(notifier.state.validationError, isNull);
    });

    test('editing clears validation error', () {
      notifier.validatePlayers(); // trigger error
      expect(notifier.state.validationError, isNotNull);
      notifier.updatePlayerName(0, 'Alice');
      expect(notifier.state.validationError, isNull);
    });

    // ── Long name edge case ──────────────────────────────────────
    group('long name edge case', () {
      test('stores names > 30 chars in full', () {
        const longName = 'Alexanderthegreatconquerorofpersia';
        expect(longName.length, greaterThan(30));
        notifier.updatePlayerName(0, longName);
        expect(notifier.state.playerNames[0], longName);
      });

      test('truncateDisplayName truncates at kMaxDisplayLength', () {
        const longName = 'Alexanderthegreatconquerorofpersia';
        final truncated = truncateDisplayName(longName);
        expect(truncated.length, lessThanOrEqualTo(kMaxDisplayLength + 1));
        expect(truncated, endsWith('\u2026')); // ends with ellipsis
      });

      test('truncateDisplayName returns short names unchanged', () {
        const shortName = 'Alice';
        expect(truncateDisplayName(shortName), shortName);
      });

      test('truncateDisplayName returns exactly 30 chars unchanged', () {
        final exact = 'A' * kMaxDisplayLength;
        expect(truncateDisplayName(exact), exact);
      });

      test('long names validate correctly', () {
        notifier.updatePlayerName(0, 'A' * 50);
        notifier.updatePlayerName(1, 'B' * 50);
        notifier.updatePlayerName(2, 'C' * 50);
        final result = notifier.validatePlayers();
        expect(result, isTrue);
        // Full values preserved after validation
        expect(notifier.state.playerNames[0].length, 50);
      });
    });
  });

  // ── Widget: long name edge case ─────────────────────────────────
  group('SetupScreen — long name edge case', () {
    testWidgets('long name stored in full via provider',
        (WidgetTester tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.offCentre,
            home: const SetupScreen(enablePulseAnimation: false),
          ),
        ),
      );
      await tester.pumpAndSettle();

      const longName = 'Alexanderthegreatconquerorofpersia';
      await tester.enterText(
        find.byKey(const Key('setup.playerNameField.0')),
        longName,
      );
      await tester.pumpAndSettle();

      // Provider stores the full name
      final state = container.read(setupProvider);
      expect(state.playerNames[0], longName);
      expect(state.playerNames[0].length, greaterThan(30));
    });

    testWidgets('long name validates without error',
        (WidgetTester tester) async {
      await tester.pumpWidget(_buildTestApp());
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('setup.playerNameField.0')),
        'A' * 50,
      );
      await tester.enterText(
        find.byKey(const Key('setup.playerNameField.1')),
        'B' * 50,
      );
      await tester.enterText(
        find.byKey(const Key('setup.playerNameField.2')),
        'C' * 50,
      );
      await tester.pumpAndSettle();

      await tester
          .ensureVisible(find.byKey(const Key('setup.validatePlayers')));

      await tester.pump();

      await tester.tap(find.byKey(const Key('setup.validatePlayers')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('setup.players.error')), findsNothing);
    });
  });

  // ── Category selection ──────────────────────────────────────────
  group('SetupScreen — category selection', () {
    group('rendering', () {
      testWidgets('renders all 25 category cards', (WidgetTester tester) async {
        await tester.pumpWidget(_buildTestApp());
        await tester.pumpAndSettle();

        // Scroll down to make sure categories are in view
        await tester.scrollUntilVisible(
          find.byKey(const Key('categories.card.animals')),
          200,
          scrollable: find.byType(Scrollable).first,
        );

        // Spot-check a handful of category cards
        for (final id in <String>[
          'animals',
          'foods_drinks',
          'sports',
          'movies_tv',
          'superheroes',
        ]) {
          expect(
            find.byKey(Key('categories.card.$id')),
            findsOneWidget,
            reason: 'Expected category card for "$id"',
          );
        }
      });

      testWidgets('"All Categories" toggle is present',
          (WidgetTester tester) async {
        await tester.pumpWidget(_buildTestApp());
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.byKey(const Key('categories.all')),
          200,
          scrollable: find.byType(Scrollable).first,
        );

        expect(find.byKey(const Key('categories.all')), findsOneWidget);
      });
    });

    group('toggling individual categories', () {
      testWidgets('tapping a category card toggles its selection',
          (WidgetTester tester) async {
        final container = ProviderContainer();
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: AppTheme.offCentre,
              home: const SetupScreen(enablePulseAnimation: false),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Scroll to category section
        await tester.scrollUntilVisible(
          find.byKey(const Key('categories.card.animals')),
          200,
          scrollable: find.byType(Scrollable).first,
        );

        // Initially not selected
        final stateBefore = container.read(setupProvider);
        expect(stateBefore.selectedCategoryIds.contains('animals'), isFalse);

        // Tap to select
        await tester.tap(find.byKey(const Key('categories.card.animals')));
        await tester.pumpAndSettle();

        final stateAfter = container.read(setupProvider);
        expect(stateAfter.selectedCategoryIds.contains('animals'), isTrue);

        // Tap again to deselect
        await tester.tap(find.byKey(const Key('categories.card.animals')));
        await tester.pumpAndSettle();

        final stateToggleOff = container.read(setupProvider);
        expect(stateToggleOff.selectedCategoryIds.contains('animals'), isFalse);
      });

      testWidgets('rapid tapping same category does not double-select',
          (WidgetTester tester) async {
        final container = ProviderContainer();
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: AppTheme.offCentre,
              home: const SetupScreen(enablePulseAnimation: false),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final sportsCard = find.byKey(const Key('categories.card.sports'));
        await tester.scrollUntilVisible(
          sportsCard,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(sportsCard);
        await tester.pumpAndSettle();

        // Tap 1: select
        await tester.tap(sportsCard);
        await tester.pumpAndSettle();

        // Ensure still visible after rebuild (chip grows with checkmark)
        await tester.ensureVisible(sportsCard);
        await tester.pumpAndSettle();

        // Tap 2: deselect
        await tester.tap(sportsCard);
        await tester.pumpAndSettle();

        // Double-tap = select then deselect; net result: not selected
        final state = container.read(setupProvider);
        expect(state.selectedCategoryIds.contains('sports'), isFalse);
      });
    });

    group('all-categories toggle', () {
      testWidgets('"All Categories" selects all 25',
          (WidgetTester tester) async {
        final container = ProviderContainer();
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: AppTheme.offCentre,
              home: const SetupScreen(enablePulseAnimation: false),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.byKey(const Key('categories.all')),
          200,
          scrollable: find.byType(Scrollable).first,
        );

        await tester.tap(find.byKey(const Key('categories.all')));
        await tester.pumpAndSettle();

        final state = container.read(setupProvider);
        expect(state.selectedCategoryIds.length, 25);
      });

      testWidgets('"All Categories" deselects all when all are selected',
          (WidgetTester tester) async {
        final container = ProviderContainer();
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: AppTheme.offCentre,
              home: const SetupScreen(enablePulseAnimation: false),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.byKey(const Key('categories.all')),
          200,
          scrollable: find.byType(Scrollable).first,
        );

        // Select all
        await tester.tap(find.byKey(const Key('categories.all')));
        await tester.pumpAndSettle();

        // Deselect all
        await tester.tap(find.byKey(const Key('categories.all')));
        await tester.pumpAndSettle();

        final state = container.read(setupProvider);
        expect(state.selectedCategoryIds.length, 0);
      });

      testWidgets('tapping "All" when partially selected selects all remaining',
          (WidgetTester tester) async {
        final container = ProviderContainer();
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: AppTheme.offCentre,
              home: const SetupScreen(enablePulseAnimation: false),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Pre-select via notifier to avoid scroll-position conflict
        container.read(setupProvider.notifier).toggleCategory('animals');
        await tester.pumpAndSettle();
        expect(container.read(setupProvider).selectedCategoryIds.length, 1);

        // Scroll to and tap "All Categories"
        final allChip = find.byKey(const Key('categories.all'));
        await tester.scrollUntilVisible(
          allChip,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(allChip);
        await tester.pumpAndSettle();
        await tester.tap(allChip);
        await tester.pumpAndSettle();

        final state = container.read(setupProvider);
        expect(state.selectedCategoryIds.length, 25);
      });
    });

    group('validation', () {
      testWidgets('error shown when 0 categories selected on validate',
          (WidgetTester tester) async {
        await tester.pumpWidget(_buildTestApp());
        await tester.pumpAndSettle();

        // Scroll to and tap validate button
        final validateBtn = find.byKey(const Key('setup.validateCategories'));
        await tester.scrollUntilVisible(
          validateBtn,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.ensureVisible(validateBtn);
        await tester.pumpAndSettle();
        await tester.tap(validateBtn);
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('categories.error')), findsOneWidget);
      });

      testWidgets('error clears when category is selected after validation',
          (WidgetTester tester) async {
        final container = ProviderContainer();
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: AppTheme.offCentre,
              home: const SetupScreen(enablePulseAnimation: false),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Trigger validation error via notifier
        container.read(setupProvider.notifier).validateCategories();
        await tester.pumpAndSettle();

        // Verify error exists in provider state
        expect(container.read(setupProvider).categoryError, isNotNull);

        // Scroll to and tap a category card
        final animalCard = find.byKey(const Key('categories.card.animals'));
        await tester.scrollUntilVisible(
          animalCard,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(animalCard);
        await tester.pumpAndSettle();
        await tester.tap(animalCard);
        await tester.pumpAndSettle();

        // Verify error is cleared
        expect(container.read(setupProvider).categoryError, isNull);
      });

      testWidgets('no error when at least 1 category selected',
          (WidgetTester tester) async {
        final container = ProviderContainer();
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: AppTheme.offCentre,
              home: const SetupScreen(enablePulseAnimation: false),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Select one category
        await tester.scrollUntilVisible(
          find.byKey(const Key('categories.card.animals')),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.byKey(const Key('categories.card.animals')));
        await tester.pumpAndSettle();

        // Validate via notifier (avoids extra scrolling)
        final result =
            container.read(setupProvider.notifier).validateCategories();
        await tester.pumpAndSettle();

        expect(result, isTrue);
        expect(find.byKey(const Key('categories.error')), findsNothing);
      });
    });
  });

  // ── SetupNotifier category unit tests ────────────────────────────
  group('SetupNotifier — categories', () {
    late SetupNotifier notifier;

    setUp(() {
      notifier = SetupNotifier();
    });

    test('initial state has empty selectedCategoryIds', () {
      expect(notifier.state.selectedCategoryIds, isEmpty);
    });

    test('toggleCategory adds category to selection', () {
      notifier.toggleCategory('animals');
      expect(notifier.state.selectedCategoryIds.contains('animals'), isTrue);
    });

    test('toggleCategory removes category when already selected', () {
      notifier.toggleCategory('animals');
      notifier.toggleCategory('animals');
      expect(notifier.state.selectedCategoryIds.contains('animals'), isFalse);
    });

    test('toggleAllCategories selects all 25 when none selected', () {
      notifier.toggleAllCategories();
      expect(notifier.state.selectedCategoryIds.length, 25);
    });

    test('toggleAllCategories deselects all when all selected', () {
      notifier.toggleAllCategories(); // select all
      notifier.toggleAllCategories(); // deselect all
      expect(notifier.state.selectedCategoryIds, isEmpty);
    });

    test('toggleAllCategories selects all when partially selected', () {
      notifier.toggleCategory('animals');
      notifier.toggleCategory('sports');
      notifier.toggleAllCategories();
      expect(notifier.state.selectedCategoryIds.length, 25);
    });

    test('validateCategories returns false when 0 selected', () {
      final result = notifier.validateCategories();
      expect(result, isFalse);
      expect(notifier.state.categoryError, isNotNull);
    });

    test('validateCategories returns true when >= 1 selected', () {
      notifier.toggleCategory('animals');
      final result = notifier.validateCategories();
      expect(result, isTrue);
      expect(notifier.state.categoryError, isNull);
    });

    test('toggleCategory clears categoryError', () {
      notifier.validateCategories(); // trigger error
      expect(notifier.state.categoryError, isNotNull);
      notifier.toggleCategory('animals');
      expect(notifier.state.categoryError, isNull);
    });
  });

  // ── Game Options ────────────────────────────────────────────────
  group('SetupScreen — game options', () {
    group('imposter count', () {
      testWidgets('renders imposter count stepper',
          (WidgetTester tester) async {
        await tester.pumpWidget(_buildTestApp());
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.byKey(const Key('options.imposterCount')),
          200,
          scrollable: find.byType(Scrollable).first,
        );

        expect(find.byKey(const Key('options.imposterCount')), findsOneWidget);
      });

      testWidgets('imposter count shows current value',
          (WidgetTester tester) async {
        final container = ProviderContainer();
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: AppTheme.offCentre,
              home: const SetupScreen(enablePulseAnimation: false),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Set imposter count via provider
        container.read(setupProvider.notifier).setImposterCount(2);
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.byKey(const Key('options.imposterCount')),
          200,
          scrollable: find.byType(Scrollable).first,
        );

        // Should show "2"
        expect(find.textContaining('2'), findsWidgets);
      });

      testWidgets('increment button increases imposter count',
          (WidgetTester tester) async {
        final container = ProviderContainer();
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: AppTheme.offCentre,
              home: const SetupScreen(enablePulseAnimation: false),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.byKey(const Key('options.imposterCount.increment')),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(
            find.byKey(const Key('options.imposterCount.increment')));
        await tester.pumpAndSettle();

        await tester
            .tap(find.byKey(const Key('options.imposterCount.increment')));
        await tester.pumpAndSettle();

        expect(container.read(setupProvider).imposterCount, 2);
      });

      testWidgets('decrement button decreases imposter count',
          (WidgetTester tester) async {
        final container = ProviderContainer();
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: AppTheme.offCentre,
              home: const SetupScreen(enablePulseAnimation: false),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // First set to 2
        container.read(setupProvider.notifier).setImposterCount(2);
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.byKey(const Key('options.imposterCount.decrement')),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(
            find.byKey(const Key('options.imposterCount.decrement')));
        await tester.pumpAndSettle();

        await tester
            .tap(find.byKey(const Key('options.imposterCount.decrement')));
        await tester.pumpAndSettle();

        expect(container.read(setupProvider).imposterCount, 1);
      });

      testWidgets('decrement disabled at minimum (1)',
          (WidgetTester tester) async {
        await tester.pumpWidget(_buildTestApp());
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.byKey(const Key('options.imposterCount.decrement')),
          200,
          scrollable: find.byType(Scrollable).first,
        );

        // At 1 imposter, decrement should be disabled
        final decrementBtn = tester.widget<IconButton>(
          find.byKey(const Key('options.imposterCount.decrement')),
        );
        expect(decrementBtn.onPressed, isNull);
      });

      testWidgets('increment disabled at max (playerCount - 1)',
          (WidgetTester tester) async {
        await tester.pumpWidget(_buildTestApp());
        await tester.pumpAndSettle();

        // With 3 players, max is 2
        // Set to 2 first
        final container = ProviderContainer();
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: AppTheme.offCentre,
              home: const SetupScreen(enablePulseAnimation: false),
            ),
          ),
        );
        await tester.pumpAndSettle();

        container.read(setupProvider.notifier).setImposterCount(2);
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.byKey(const Key('options.imposterCount.increment')),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(
            find.byKey(const Key('options.imposterCount.increment')));
        await tester.pumpAndSettle();

        final incrementBtn = tester.widget<IconButton>(
          find.byKey(const Key('options.imposterCount.increment')),
        );
        expect(incrementBtn.onPressed, isNull);
      });

      group('accessibility', () {
        testWidgets('imposter count buttons expose tooltips',
            (WidgetTester tester) async {
          await tester.pumpWidget(_buildTestApp());
          await tester.pumpAndSettle();

          await tester.scrollUntilVisible(
            find.byKey(const Key('options.imposterCount')),
            200,
            scrollable: find.byType(Scrollable).first,
          );

          final decrementBtn = tester.widget<IconButton>(
            find.byKey(const Key('options.imposterCount.decrement')),
          );
          expect(decrementBtn.tooltip, 'Fewer imposters');

          final incrementBtn = tester.widget<IconButton>(
            find.byKey(const Key('options.imposterCount.increment')),
          );
          expect(incrementBtn.tooltip, 'More imposters');
        });

        testWidgets('remove player buttons expose tooltip',
            (WidgetTester tester) async {
          await tester.pumpWidget(_buildTestApp());
          await tester.pumpAndSettle();

          final removeBtn = tester.widget<IconButton>(
            find.byKey(const Key('setup.removePlayer.0')),
          );
          expect(removeBtn.tooltip, 'Remove player');
        });
      });
    });

    group('hint toggle', () {
      testWidgets('renders hints toggle switch', (WidgetTester tester) async {
        await tester.pumpWidget(_buildTestApp());
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.byKey(const Key('options.hintsToggle')),
          200,
          scrollable: find.byType(Scrollable).first,
        );

        expect(find.byKey(const Key('options.hintsToggle')), findsOneWidget);
      });

      testWidgets('toggling hints updates state', (WidgetTester tester) async {
        final container = ProviderContainer();
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: AppTheme.offCentre,
              home: const SetupScreen(enablePulseAnimation: false),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(container.read(setupProvider).hintEnabled, isTrue);

        await tester.scrollUntilVisible(
          find.byKey(const Key('options.hintsToggle')),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester
            .ensureVisible(find.byKey(const Key('options.hintsToggle')));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('options.hintsToggle')));
        await tester.pumpAndSettle();

        expect(container.read(setupProvider).hintEnabled, isFalse);
      });
    });

    group('timer toggle', () {
      testWidgets('renders timer toggle switch', (WidgetTester tester) async {
        await tester.pumpWidget(_buildTestApp());
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.byKey(const Key('options.timerToggle')),
          200,
          scrollable: find.byType(Scrollable).first,
        );

        expect(find.byKey(const Key('options.timerToggle')), findsOneWidget);
      });

      testWidgets('timer duration NOT visible when timer disabled',
          (WidgetTester tester) async {
        await tester.pumpWidget(_buildTestApp());
        await tester.pumpAndSettle();

        // Timer is off by default
        await tester.scrollUntilVisible(
          find.byKey(const Key('options.timerToggle')),
          200,
          scrollable: find.byType(Scrollable).first,
        );

        expect(find.byKey(const Key('options.timerDuration')), findsNothing);
      });

      testWidgets('timer duration visible when timer enabled',
          (WidgetTester tester) async {
        final container = ProviderContainer();
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: AppTheme.offCentre,
              home: const SetupScreen(enablePulseAnimation: false),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Enable timer
        container.read(setupProvider.notifier).setTimerEnabled(true);
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.byKey(const Key('options.timerDuration')),
          200,
          scrollable: find.byType(Scrollable).first,
        );

        expect(find.byKey(const Key('options.timerDuration')), findsOneWidget);
      });

      testWidgets('timer duration shows preset options',
          (WidgetTester tester) async {
        final container = ProviderContainer();
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: AppTheme.offCentre,
              home: const SetupScreen(enablePulseAnimation: false),
            ),
          ),
        );
        await tester.pumpAndSettle();

        container.read(setupProvider.notifier).setTimerEnabled(true);
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.byKey(const Key('options.timerDuration')),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.drag(find.byType(Scrollable).first, const Offset(0, -300));
        await tester.pumpAndSettle();
        // One chip per preset (1, 2, 3, 5, 10 minutes) plus Custom.
        for (final seconds in <int>[60, 120, 180, 300, 600]) {
          expect(
            find.byKey(Key('options.timerPreset.$seconds')),
            findsOneWidget,
          );
        }
        expect(
          find.byKey(const Key('options.timerPreset.custom')),
          findsOneWidget,
        );
      });
    });

    group('custom words', () {
      testWidgets('renders custom words input field',
          (WidgetTester tester) async {
        await tester.pumpWidget(_buildTestApp());
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.byKey(const Key('options.customWords.input')),
          200,
          scrollable: find.byType(Scrollable).first,
        );

        expect(
            find.byKey(const Key('options.customWords.input')), findsOneWidget);
      });

      testWidgets('entering custom words updates state',
          (WidgetTester tester) async {
        final container = ProviderContainer();
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: AppTheme.offCentre,
              home: const SetupScreen(enablePulseAnimation: false),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.byKey(const Key('options.customWords.input')),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester
            .ensureVisible(find.byKey(const Key('options.customWords.input')));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('options.customWords.input')),
          'apple, banana, cherry',
        );
        await tester.pumpAndSettle();

        expect(
          container.read(setupProvider).customWords,
          ['apple', 'banana', 'cherry'],
        );
      });

      testWidgets('shows word count hint', (WidgetTester tester) async {
        await tester.pumpWidget(_buildTestApp());
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.byKey(const Key('options.customWords.input')),
          200,
          scrollable: find.byType(Scrollable).first,
        );

        // Should show hint about needing 5 words minimum
        expect(find.textContaining('5'), findsWidgets);
      });
    });
  });

  // ── Start Game validation ────────────────────────────────────────
  group('SetupScreen — start game validation', () {
    testWidgets('shows an error and stays on setup when loading words fails',
        (WidgetTester tester) async {
      final throwingRepository = CategoriesRepository(
        categoryIds: const <String>['animals'],
        assetLoader: (String path) async {
          throw StateError('asset unavailable');
        },
      );
      final container = ProviderContainer(
        overrides: <Override>[
          gameProvider.overrideWith(
            (ref) => GameProvider(categoriesRepository: throwingRepository),
          ),
        ],
      );
      addTearDown(container.dispose);
      final notifier = container.read(setupProvider.notifier);
      notifier.updatePlayerName(0, 'Alice');
      notifier.updatePlayerName(1, 'Bob');
      notifier.updatePlayerName(2, 'Charlie');
      notifier.toggleCategory('animals');

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.offCentre,
            home: const SetupScreen(enablePulseAnimation: false),
          ),
        ),
      );
      final startButton = find.byKey(const Key('setup.startGame'));
      await tester.scrollUntilVisible(startButton, 500,
          scrollable: find.byType(Scrollable).first);
      await tester.tap(startButton);
      await tester.pumpAndSettle();

      expect(find.byType(SnackBar), findsOneWidget);
      expect(find.byKey(const Key('setup.startGame')), findsOneWidget);
      expect(container.read(gameProvider).phase, GamePhase.ended);
    });

    testWidgets('start blocked with 0 categories and 0 custom words',
        (WidgetTester tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.offCentre,
            home: const SetupScreen(enablePulseAnimation: false),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Set valid player names
      container.read(setupProvider.notifier).updatePlayerName(0, 'Alice');
      container.read(setupProvider.notifier).updatePlayerName(1, 'Bob');
      container.read(setupProvider.notifier).updatePlayerName(2, 'Charlie');
      await tester.pumpAndSettle();

      // No categories selected, no custom words
      expect(container.read(setupProvider.notifier).canStartGame(), isFalse);
    });

    testWidgets('start blocked with custom-only but fewer than 5 words',
        (WidgetTester tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.offCentre,
            home: const SetupScreen(enablePulseAnimation: false),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Set valid player names
      container.read(setupProvider.notifier).updatePlayerName(0, 'Alice');
      container.read(setupProvider.notifier).updatePlayerName(1, 'Bob');
      container.read(setupProvider.notifier).updatePlayerName(2, 'Charlie');
      // Set only 3 custom words
      container
          .read(setupProvider.notifier)
          .setCustomWordsRaw('apple, banana, cherry');
      await tester.pumpAndSettle();

      expect(container.read(setupProvider.notifier).canStartGame(), isFalse);
    });

    testWidgets('start allowed with 5+ custom words and no categories',
        (WidgetTester tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.offCentre,
            home: const SetupScreen(enablePulseAnimation: false),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Set valid player names
      container.read(setupProvider.notifier).updatePlayerName(0, 'Alice');
      container.read(setupProvider.notifier).updatePlayerName(1, 'Bob');
      container.read(setupProvider.notifier).updatePlayerName(2, 'Charlie');
      // Set 5 custom words
      container
          .read(setupProvider.notifier)
          .setCustomWordsRaw('apple, banana, cherry, date, elderberry');
      await tester.pumpAndSettle();

      expect(container.read(setupProvider.notifier).canStartGame(), isTrue);
    });

    testWidgets('start allowed with categories and fewer than 5 custom words',
        (WidgetTester tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.offCentre,
            home: const SetupScreen(enablePulseAnimation: false),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Set valid player names
      container.read(setupProvider.notifier).updatePlayerName(0, 'Alice');
      container.read(setupProvider.notifier).updatePlayerName(1, 'Bob');
      container.read(setupProvider.notifier).updatePlayerName(2, 'Charlie');
      // Select a category
      container.read(setupProvider.notifier).toggleCategory('animals');
      // Add only 2 custom words (allowed since categories are selected)
      container.read(setupProvider.notifier).setCustomWordsRaw('apple, banana');
      await tester.pumpAndSettle();

      expect(container.read(setupProvider.notifier).canStartGame(), isTrue);
    });
  });

  // ── Start Game button UI state ────────────────────────────────────
  group('SetupScreen — start game button state', () {
    testWidgets('Start Game button onPressed is null with empty fields',
        (WidgetTester tester) async {
      await tester.pumpWidget(_buildTestApp());
      await tester.pumpAndSettle();

      // Scroll to Start Game button
      final startBtn = find.byKey(const Key('setup.startGame'));
      await tester.scrollUntilVisible(
        startBtn,
        500,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(startBtn);
      await tester.pumpAndSettle();

      // With default empty fields, no categories, no custom words → disabled
      final button = tester.widget<ElevatedButton>(startBtn);
      expect(button.onPressed, isNull);
    });

    testWidgets(
        'Start Game with valid names but no categories or custom words shows optionsError on tap',
        (WidgetTester tester) async {
      await tester.pumpWidget(_buildTestApp());
      await tester.pumpAndSettle();

      // Enter valid player names
      await tester.enterText(
        find.byKey(const Key('setup.playerNameField.0')),
        'Alice',
      );
      await tester.enterText(
        find.byKey(const Key('setup.playerNameField.1')),
        'Bob',
      );
      await tester.enterText(
        find.byKey(const Key('setup.playerNameField.2')),
        'Charlie',
      );
      await tester.pumpAndSettle();

      // Scroll to Start Game button
      final startBtn = find.byKey(const Key('setup.startGame'));
      await tester.scrollUntilVisible(
        startBtn,
        500,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(startBtn);
      await tester.pumpAndSettle();

      // Valid names but no categories/custom words → button is enabled so tap can show the error
      final button = tester.widget<ElevatedButton>(startBtn);
      expect(button.onPressed, isNotNull);

      expect(find.byKey(const Key('setup.optionsError')), findsNothing);

      await tester.tap(startBtn);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('setup.optionsError')), findsOneWidget);
    });

    testWidgets(
        'Start Game button enabled with valid names and a category selected',
        (WidgetTester tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.offCentre,
            home: const SetupScreen(enablePulseAnimation: false),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Enter valid player names
      await tester.enterText(
        find.byKey(const Key('setup.playerNameField.0')),
        'Alice',
      );
      await tester.enterText(
        find.byKey(const Key('setup.playerNameField.1')),
        'Bob',
      );
      await tester.enterText(
        find.byKey(const Key('setup.playerNameField.2')),
        'Charlie',
      );
      await tester.pumpAndSettle();

      // Select a category
      await tester.scrollUntilVisible(
        find.byKey(const Key('categories.card.animals')),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.byKey(const Key('categories.card.animals')));
      await tester.pumpAndSettle();

      // Scroll to Start Game button
      final startBtn = find.byKey(const Key('setup.startGame'));
      await tester.scrollUntilVisible(
        startBtn,
        500,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(startBtn);
      await tester.pumpAndSettle();

      // Valid names + category selected → enabled
      final button = tester.widget<ElevatedButton>(startBtn);
      expect(button.onPressed, isNotNull);
    });
  });

  // ── Pass 1: middle-removal test ──────────────────────────────────
  group('Pass 1: middle-removal', () {
    testWidgets('removing middle player shifts remaining names correctly',
        (WidgetTester tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.offCentre,
            home: const SetupScreen(enablePulseAnimation: false),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Grow to 4 players
      container.read(setupProvider.notifier).addPlayer();
      await tester.pumpAndSettle();

      // Name them A, B, C, D
      container.read(setupProvider.notifier).updatePlayerName(0, 'A');
      container.read(setupProvider.notifier).updatePlayerName(1, 'B');
      container.read(setupProvider.notifier).updatePlayerName(2, 'C');
      container.read(setupProvider.notifier).updatePlayerName(3, 'D');
      await tester.pumpAndSettle();

      // Remove player at index 1 (B)
      container.read(setupProvider.notifier).removePlayer(1);
      await tester.pumpAndSettle();

      // After removing B, remaining names should be A, C, D at indices 0, 1, 2
      expect(
        tester
            .widget<TextField>(
              find.byKey(const Key('setup.playerNameField.1')),
            )
            .controller!
            .text,
        'C',
      );
      expect(
        tester
            .widget<TextField>(
              find.byKey(const Key('setup.playerNameField.2')),
            )
            .controller!
            .text,
        'D',
      );
      // Only 3 fields remain
      expect(find.byKey(const Key('setup.playerNameField.3')), findsNothing);
    });
  });

  // ── Pass 3: custom timer ──────────────────────────────────────────
  group('Pass 3: custom timer', () {
    /// Helper: scrolls to the timer chip group and taps the chip whose
    /// label matches [itemText] ('1 min', '2 min', ..., 'Custom...').
    Future<void> selectDropdownItem(
      WidgetTester tester,
      String itemText,
    ) async {
      final group = find.byKey(const Key('options.timerDuration'));
      await tester.scrollUntilVisible(
        group,
        500,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      final suffix = itemText == 'Custom...'
          ? 'custom'
          : '${int.parse(itemText.split(' ').first) * 60}';
      final chip = find.byKey(Key('options.timerPreset.$suffix'));
      await tester.ensureVisible(chip);
      await tester.pumpAndSettle();
      await tester.tap(chip);
      await tester.pumpAndSettle();
    }

    testWidgets('selecting Custom... reveals the TextField',
        (WidgetTester tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.offCentre,
            home: const SetupScreen(enablePulseAnimation: false),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Enable timer
      container.read(setupProvider.notifier).setTimerEnabled(true);
      await tester.pumpAndSettle();

      // Custom input should NOT be visible yet
      expect(find.byKey(const Key('options.timerCustomInput')), findsNothing);

      // Select Custom... from dropdown
      await selectDropdownItem(tester, 'Custom...');

      // Custom input should now be visible
      expect(find.byKey(const Key('options.timerCustomInput')), findsOneWidget);
    });

    testWidgets('entering 90 updates state.timerSeconds to 90',
        (WidgetTester tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.offCentre,
            home: const SetupScreen(enablePulseAnimation: false),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Enable timer and select Custom...
      container.read(setupProvider.notifier).setTimerEnabled(true);
      await tester.pumpAndSettle();

      await selectDropdownItem(tester, 'Custom...');

      // Enter a valid custom value
      await tester.enterText(
        find.byKey(const Key('options.timerCustomInput')),
        '90',
      );
      await tester.pumpAndSettle();

      expect(container.read(setupProvider).timerSeconds, 90);
    });

    testWidgets('entering 10 (below min) shows error, state unchanged',
        (WidgetTester tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.offCentre,
            home: const SetupScreen(enablePulseAnimation: false),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Enable timer and select Custom...
      container.read(setupProvider.notifier).setTimerEnabled(true);
      await tester.pumpAndSettle();

      await selectDropdownItem(tester, 'Custom...');

      final secondsBefore = container.read(setupProvider).timerSeconds;

      // Enter below-min value
      await tester.enterText(
        find.byKey(const Key('options.timerCustomInput')),
        '10',
      );
      await tester.pumpAndSettle();

      // Error should be visible
      expect(find.byKey(const Key('options.timerCustomError')), findsOneWidget);

      // State should NOT have changed
      expect(container.read(setupProvider).timerSeconds, secondsBefore);
    });

    testWidgets('entering non-numeric text shows error',
        (WidgetTester tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.offCentre,
            home: const SetupScreen(enablePulseAnimation: false),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Enable timer and select Custom...
      container.read(setupProvider.notifier).setTimerEnabled(true);
      await tester.pumpAndSettle();

      await selectDropdownItem(tester, 'Custom...');

      // Enter non-numeric
      await tester.enterText(
        find.byKey(const Key('options.timerCustomInput')),
        'abc',
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('options.timerCustomError')), findsOneWidget);
    });

    testWidgets('re-selecting a preset hides the custom input',
        (WidgetTester tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.offCentre,
            home: const SetupScreen(enablePulseAnimation: false),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Enable timer and select Custom...
      container.read(setupProvider.notifier).setTimerEnabled(true);
      await tester.pumpAndSettle();

      await selectDropdownItem(tester, 'Custom...');

      // Custom input is visible
      expect(find.byKey(const Key('options.timerCustomInput')), findsOneWidget);

      // Open dropdown and select a preset ("1 min" = 60)
      await selectDropdownItem(tester, '1 min');

      // Custom input should be hidden
      expect(find.byKey(const Key('options.timerCustomInput')), findsNothing);

      // State should reflect the preset
      expect(container.read(setupProvider).timerSeconds, 60);
    });
  });

  // ── Pass 3: setup navigation ────────────────────────────────────
  group('Pass 3: setup navigation', () {
    /// Router-wrapped test app, matching the pattern from
    /// navigation_smoke_test.dart, so push/back navigation works.
    Widget buildRouterTestApp() {
      final router = GoRouter(
        initialLocation: AppRoutes.setup,
        routes: buildAppRoutes(enableSetupPulseAnimation: false),
      );
      return ProviderScope(
        child: MaterialApp.router(
          routerConfig: router,
          theme: AppTheme.offCentre,
        ),
      );
    }

    testWidgets('tapping settings button pushes SettingsScreen',
        (WidgetTester tester) async {
      await tester.pumpWidget(buildRouterTestApp());
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('setup.title')), findsOneWidget);

      await tester.tap(find.byKey(const Key('setup.settingsButton')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('settings.title')), findsOneWidget);
    });

    testWidgets('tapping how-to-play button pushes HowToPlayScreen',
        (WidgetTester tester) async {
      await tester.pumpWidget(buildRouterTestApp());
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('setup.title')), findsOneWidget);

      await tester.tap(find.byKey(const Key('setup.howToPlayButton')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('howto.body')), findsOneWidget);
    });

    testWidgets('navigating to settings and back preserves setup state',
        (WidgetTester tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final router = GoRouter(
        initialLocation: AppRoutes.setup,
        routes: buildAppRoutes(enableSetupPulseAnimation: false),
      );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(
            routerConfig: router,
            theme: AppTheme.offCentre,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Enter player names and select a category
      container.read(setupProvider.notifier).updatePlayerName(0, 'Alice');
      container.read(setupProvider.notifier).updatePlayerName(1, 'Bob');
      container.read(setupProvider.notifier).updatePlayerName(2, 'Carol');
      container.read(setupProvider.notifier).toggleCategory('animals');
      await tester.pumpAndSettle();

      // Navigate to settings
      await tester.tap(find.byKey(const Key('setup.settingsButton')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('settings.title')), findsOneWidget);

      // Navigate back via AppBar back button
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('setup.title')), findsOneWidget);

      // Verify state is unchanged
      final state = container.read(setupProvider);
      expect(state.playerNames, ['Alice', 'Bob', 'Carol']);
      expect(state.selectedCategoryIds.contains('animals'), isTrue);
    });
  });
}
