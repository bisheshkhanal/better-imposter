import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'package:better_imposter/app.dart';
import 'package:better_imposter/core/router/app_router.dart';
import 'package:better_imposter/core/router/app_routes.dart';
import 'package:better_imposter/features/game/providers/game_provider.dart';

/// Keeps [gameProvider] alive (i.e. prevents autoDispose from firing) while
/// its parent is in the widget tree. This is needed because the setup screen
/// only `ref.read`s gameProvider when calling startGame — it does not
/// subscribe — so gameProvider has 0 listeners during the async
/// `_buildWordPool` call, and Riverpod would otherwise dispose it before
/// `state = GameState(...)` runs.
class _GameProviderKeepAlive extends ConsumerWidget {
  const _GameProviderKeepAlive({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Watching gameProvider here ensures it always has at least 1 listener.
    ref.watch(gameProvider);
    return child;
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  // ── helpers ────────────────────────────────────────────────────────────────

  Future<void> pumpApp(WidgetTester tester) async {
    // Reset the global GoRouter to the setup route before each test.
    // appRouter is a singleton; if a previous test navigated away, the router
    // still holds the old location when pumpWidget is called again.
    appRouter.go(AppRoutes.setup);

    await tester.pumpWidget(
      ProviderScope(
        child: _GameProviderKeepAlive(child: const BetterImposterApp()),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Enter player names into fields 0..N-1.
  /// Fields 0, 1, 2 pre-exist (kMinPlayers=3 defaults); add from index 3+.
  Future<void> enterPlayerNames(
    WidgetTester tester,
    List<String> names,
  ) async {
    for (var i = 0; i < names.length; i++) {
      // Fields 0, 1, 2 pre-exist (kMinPlayers=3 defaults); add from index 3+
      if (i >= 3) {
        final addBtn = find.byKey(const Key('setup.addPlayer'));
        await tester.tap(addBtn);
        await tester.pumpAndSettle();
      }
      final field = find.byKey(Key('setup.playerNameField.$i'));
      await tester.tap(field);
      await tester.pumpAndSettle();
      await tester.enterText(field, names[i]);
      await tester.pumpAndSettle();
    }
  }

  /// Scroll until [finder] is visible.
  Future<void> scrollToVisible(WidgetTester tester, Finder finder) async {
    await tester.scrollUntilVisible(
      finder,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
  }

  /// Tap the first available category card (dynamic - does not rely on a
  /// specific category id being present).
  Future<void> selectFirstCategory(WidgetTester tester) async {
    final firstCard = find.byWidgetPredicate(
      (widget) =>
          widget.key is ValueKey<String> &&
          (widget.key! as ValueKey<String>)
              .value
              .startsWith('categories.card.'),
    );
    await scrollToVisible(tester, firstCard.first);
    await tester.tap(firstCard.first);
    await tester.pumpAndSettle();
  }

  /// Scroll to and tap the "Start Game" button, then wait for game to load.
  Future<void> tapStartGame(WidgetTester tester) async {
    final startBtn = find.byKey(const Key('setup.startGame'));
    await scrollToVisible(tester, startBtn);
    // Verify button is enabled before tapping
    final btn = tester.widget<ElevatedButton>(startBtn);
    expect(
      btn.onPressed,
      isNotNull,
      reason:
          'Start Game button must be enabled (check player names & category)',
    );
    await tester.tap(startBtn);
    await tester.pumpAndSettle(const Duration(seconds: 5));
  }

  /// Perform the full reveal cycle for one player:
  ///   tap (hidden -> revealed) -> tap (revealed -> hiddenEligibleForNext) -> tap Next Player.
  Future<void> revealAndAdvance(WidgetTester tester) async {
    final card = find.byKey(const Key('reveal.tapCard'));

    // Tap 1: hidden -> revealed
    await tester.tap(card);
    await tester.pumpAndSettle();

    // Tap 2: revealed -> hiddenEligibleForNext
    await tester.tap(card);
    await tester.pumpAndSettle();

    // "Pass to Next Player" button should now be visible
    final nextBtn = find.byKey(const Key('reveal.nextPlayer'));
    expect(nextBtn, findsOneWidget);

    await tester.tap(nextBtn);
    await tester.pumpAndSettle();
  }

  /// Enter custom words into the custom words text field.
  Future<void> enterCustomWords(
    WidgetTester tester,
    String words,
  ) async {
    final field = find.byKey(const Key('options.customWords.input'));
    await scrollToVisible(tester, field);
    await tester.tap(field);
    await tester.pumpAndSettle();
    await tester.enterText(field, words);
    await tester.pumpAndSettle();
  }

  // ── tests ──────────────────────────────────────────────────────────────────

  testWidgets(
    'happy path: launch -> 4 players -> first category -> reveal all 4 -> discussion -> reveal word',
    (WidgetTester tester) async {
      await pumpApp(tester);

      // 1. Setup screen is visible
      expect(find.byKey(const Key('setup.title')), findsOneWidget);

      // 2. Enter 4 player names
      await enterPlayerNames(tester, ['Alice', 'Bob', 'Carol', 'Dave']);

      // 3. Select the first available category (dynamic)
      await selectFirstCategory(tester);

      // 4. Ensure timer is OFF (defaults to off, but verify)
      final timerSwitch = find.byKey(const Key('options.timerToggle'));
      await scrollToVisible(tester, timerSwitch);
      final sw = tester.widget<Switch>(timerSwitch);
      if (sw.value) {
        await tester.tap(timerSwitch);
        await tester.pumpAndSettle();
      }

      // 5. Start the game
      await tapStartGame(tester);

      // 6. Reveal phase - cycle through all 4 players
      for (var i = 0; i < 4; i++) {
        expect(
          find.byKey(const Key('reveal.tapCard')),
          findsOneWidget,
          reason: 'reveal.tapCard should be visible for player ${i + 1}',
        );
        await revealAndAdvance(tester);
      }

      // 7. Discussion screen is visible
      expect(
        find.byKey(const Key('discussion.title')),
        findsOneWidget,
        reason: 'Should be on discussion screen after all reveals',
      );
      expect(find.byKey(const Key('discussion.nextTurn')), findsOneWidget);

      // 7b. Tap "Next Turn" for all 4 players (TASK-12 acceptance: tap Next
      //     through every player before revealing the word).
      for (var turn = 0; turn < 4; turn++) {
        final nextTurnBtn = find.byKey(const Key('discussion.nextTurn'));
        expect(
          nextTurnBtn,
          findsOneWidget,
          reason: 'discussion.nextTurn should be visible for turn ${turn + 1}',
        );
        await tester.tap(nextTurnBtn);
        await tester.pumpAndSettle();
      }

      // 8. Tap "Reveal Word" -> confirm dialog appears
      final revealWordBtn = find.byKey(const Key('discussion.revealWord'));
      await tester.tap(revealWordBtn);
      await tester.pumpAndSettle();

      // 9. Confirm dialog - tap "Reveal"
      final confirmBtn = find.byKey(const Key('discussion.revealConfirm'));
      expect(confirmBtn, findsOneWidget);
      await tester.tap(confirmBtn);
      await tester.pumpAndSettle();

      // 10. The secret word is now revealed on screen
      expect(
        find.text('Secret Word:'),
        findsOneWidget,
        reason: 'Secret word should be revealed after confirming',
      );
    },
  );

  testWidgets(
    'custom word path: 3 players -> no category -> 5 custom words -> reveal all 3 -> discussion',
    (WidgetTester tester) async {
      await pumpApp(tester);

      // 1. Setup screen is visible
      expect(find.byKey(const Key('setup.title')), findsOneWidget);

      // 2. Enter 3 player names
      await enterPlayerNames(tester, ['Xena', 'Yuri', 'Zara']);

      // 3. Skip category selection (no category selected - default state)
      // No action needed; categories default to empty set.

      // 4. Enter 5 custom words (minimum required without a category)
      await enterCustomWords(
        tester,
        'Rocket, Galaxy, Nebula, Comet, Asteroid',
      );

      // 5. Start the game (button should now be enabled with 5 custom words)
      await tapStartGame(tester);

      // 6. Reveal phase - cycle through all 3 players
      for (var i = 0; i < 3; i++) {
        expect(
          find.byKey(const Key('reveal.tapCard')),
          findsOneWidget,
          reason: 'reveal.tapCard should be visible for player ${i + 1}',
        );
        await revealAndAdvance(tester);
      }

      // 7. Discussion screen is visible after all reveals
      expect(
        find.byKey(const Key('discussion.title')),
        findsOneWidget,
        reason: 'Should reach discussion screen via custom-word path',
      );
      expect(
        find.byKey(const Key('discussion.nextTurn')),
        findsOneWidget,
        reason: 'Next Turn button should be visible on discussion screen',
      );

      // 8. No timer widget should be present (timer was not enabled)
      expect(
        find.byKey(const Key('discussion.timer')),
        findsNothing,
        reason: 'Timer should not be visible when timer is disabled',
      );
    },
  );

  testWidgets(
    'timer path: 3 players -> first category -> timer enabled (60s) -> reveal all 3 -> discussion shows counting timer',
    (WidgetTester tester) async {
      await pumpApp(tester);

      // 1. Setup screen is visible
      expect(find.byKey(const Key('setup.title')), findsOneWidget);

      // 2. Enter 3 player names
      await enterPlayerNames(tester, ['Aria', 'Bruno', 'Clara']);

      // 3. Select the first available category
      await selectFirstCategory(tester);

      // 4. Enable the timer
      final timerSwitch = find.byKey(const Key('options.timerToggle'));
      await scrollToVisible(tester, timerSwitch);
      final sw = tester.widget<Switch>(timerSwitch);
      if (!sw.value) {
        await tester.tap(timerSwitch);
        await tester.pumpAndSettle();
      }

      // 5. Set timer to 60 seconds (shortest available) via dropdown
      final durationDropdown = find.byKey(const Key('options.timerDuration'));
      await scrollToVisible(tester, durationDropdown);
      await tester.tap(durationDropdown);
      await tester.pumpAndSettle();
      // Tap the "1 min" (60s) option in the dropdown
      final oneMinOption = find.text('1 min').last;
      await tester.tap(oneMinOption);
      await tester.pumpAndSettle();

      // 6. Start the game
      await tapStartGame(tester);

      // 7. Reveal phase - cycle through all 3 players
      for (var i = 0; i < 3; i++) {
        expect(
          find.byKey(const Key('reveal.tapCard')),
          findsOneWidget,
          reason: 'reveal.tapCard should be visible for player ${i + 1}',
        );
        await revealAndAdvance(tester);
      }

      // 8. Discussion screen is visible
      expect(
        find.byKey(const Key('discussion.title')),
        findsOneWidget,
        reason: 'Should be on discussion screen after all reveals',
      );

      // 9. Timer widget is visible
      final timerWidget = find.byKey(const Key('discussion.timer'));
      expect(
        timerWidget,
        findsOneWidget,
        reason: 'Timer widget should be visible when timer is enabled',
      );

      // 10. Record the displayed time text
      final timerTextFinder = find.descendant(
        of: timerWidget,
        matching: find.byType(Text),
      );
      expect(timerTextFinder, findsWidgets);
      final initialTimeText =
          (tester.widgetList<Text>(timerTextFinder).first).data ?? '';
      expect(
        initialTimeText,
        isNotEmpty,
        reason: 'Timer should display a time value',
      );
      // Initial timer shows around 01:00
      expect(
        initialTimeText.contains(':'),
        isTrue,
        reason: 'Timer text should be in MM:SS format',
      );

      // 11. Wait 2 real seconds and verify timer has counted down
      await tester.pump(const Duration(seconds: 2));
      await tester.pump(); // extra frame to settle timer tick

      final updatedTimeText =
          (tester.widgetList<Text>(timerTextFinder).first).data ?? '';
      expect(
        updatedTimeText,
        isNot(equals(initialTimeText)),
        reason: 'Timer should have counted down after 2 seconds',
      );
    },
  );
}
