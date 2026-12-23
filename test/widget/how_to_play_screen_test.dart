import 'package:better_imposter/core/router/app_router.dart';
import 'package:better_imposter/core/router/app_routes.dart';
import 'package:better_imposter/core/theme/app_theme.dart';
import 'package:better_imposter/features/how_to_play/presentation/how_to_play_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

/// Wraps [HowToPlayScreen] in a [MaterialApp] with the production theme.
Widget _buildTestApp() {
  return MaterialApp(
    theme: AppTheme.offCentre,
    home: const HowToPlayScreen(),
  );
}

/// Builds a full routed app starting at setup, then navigates to how-to-play.
///
/// This creates a proper back-stack so the AppBar back button appears.
Widget _buildRoutedAppAtSetup() {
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

void main() {
  group('HowToPlayScreen', () {
    // ── Rendering ──────────────────────────────────────────────────
    group('rendering', () {
      testWidgets('screen renders without error', (WidgetTester tester) async {
        await tester.pumpWidget(_buildTestApp());
        await tester.pumpAndSettle();

        expect(find.byType(Scaffold), findsOneWidget);
      });

      testWidgets('howto.body key is present', (WidgetTester tester) async {
        await tester.pumpWidget(_buildTestApp());
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('howto.body')), findsOneWidget);
      });

      testWidgets('AppBar shows title', (WidgetTester tester) async {
        await tester.pumpWidget(_buildTestApp());
        await tester.pumpAndSettle();

        expect(find.text('HOW TO PLAY'), findsOneWidget);
      });
    });

    // ── Content coverage ───────────────────────────────────────────
    // PRD: covers what the game is, reveal, imposter role, voting, hints.
    group('content coverage', () {
      testWidgets('explains what the game is', (WidgetTester tester) async {
        await tester.pumpWidget(_buildTestApp());
        await tester.pumpAndSettle();

        // Must mention the core concept — secret word + imposter.
        expect(find.textContaining('secret word'), findsAtLeast(1));
        expect(find.textContaining('imposter'), findsAtLeast(1));
      });

      testWidgets('explains word reveal phase', (WidgetTester tester) async {
        await tester.pumpWidget(_buildTestApp());
        await tester.pumpAndSettle();

        // Must mention passing the device / tap to reveal.
        expect(find.textContaining('Press and hold'), findsOneWidget);
      });

      testWidgets('explains imposter goal', (WidgetTester tester) async {
        await tester.pumpWidget(_buildTestApp());
        await tester.pumpAndSettle();

        // Must mention blending in or not getting caught.
        expect(find.textContaining('Imposters see no word'), findsOneWidget);
      });

      testWidgets('explains voting / discussion', (WidgetTester tester) async {
        await tester.pumpWidget(_buildTestApp());
        await tester.pumpAndSettle();

        // Must mention voting or discussion.
        expect(find.textContaining('vote'), findsAtLeast(1));
        // Must mention sequential private voting.
        expect(find.textContaining('one at a time'), findsOneWidget);
        // Must mention re-voting on ties.
        expect(find.textContaining('fresh vote'), findsOneWidget);
        expect(find.textContaining('most votes'), findsOneWidget);
      });

      testWidgets('explains hints', (WidgetTester tester) async {
        await tester.pumpWidget(_buildTestApp());
        await tester.pumpAndSettle();

        // Must mention hints.
        expect(find.textContaining('hint'), findsAtLeast(1));
      });

      testWidgets('explains winning conditions', (WidgetTester tester) async {
        await tester.pumpWidget(_buildTestApp());
        await tester.pumpAndSettle();

        // Must mention winning.
        expect(find.textContaining('win'), findsAtLeast(1));
        // Must mention single-imposter word-guess mechanic.
        expect(find.textContaining('one guess'), findsOneWidget);
        expect(find.textContaining('steals the win'), findsOneWidget);
        // Must mention three-tie imposter fallback.
        expect(find.textContaining('third tied vote'), findsOneWidget);
      });
    });

    // ── Scrollability ──────────────────────────────────────────────
    group('scrollability', () {
      testWidgets('body is scrollable', (WidgetTester tester) async {
        await tester.pumpWidget(_buildTestApp());
        await tester.pumpAndSettle();

        // A SingleChildScrollView or ListView should be present.
        final scrollable = find.byType(Scrollable);
        expect(scrollable, findsAtLeast(1));
      });
    });

    // ── Back navigation ────────────────────────────────────────────
    group('back navigation', () {
      testWidgets('AppBar has back button when navigated from setup',
          (WidgetTester tester) async {
        await tester.pumpWidget(_buildRoutedAppAtSetup());
        await tester.pumpAndSettle();

        // Verify we start at setup.
        expect(find.byKey(const Key('setup.title')), findsOneWidget);

        // Navigate to how-to-play via GoRouter.
        final context = tester.element(find.byType(Scaffold));
        GoRouter.of(context).push(AppRoutes.howToPlay);
        await tester.pumpAndSettle();

        // Now on how-to-play with a back stack.
        expect(find.byKey(const Key('howto.body')), findsOneWidget);
        expect(find.byType(BackButton), findsOneWidget);
      });

      testWidgets('back button returns to setup screen',
          (WidgetTester tester) async {
        await tester.pumpWidget(_buildRoutedAppAtSetup());
        await tester.pumpAndSettle();

        // Navigate to how-to-play.
        final context = tester.element(find.byType(Scaffold));
        GoRouter.of(context).push(AppRoutes.howToPlay);
        await tester.pumpAndSettle();

        // Verify on how-to-play.
        expect(find.byKey(const Key('howto.body')), findsOneWidget);

        // Tap the back button.
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();

        // Should be back at setup.
        expect(find.byKey(const Key('setup.title')), findsOneWidget);
        expect(find.byKey(const Key('howto.body')), findsNothing);
      });
    });
  });
}
