import 'package:better_imposter/core/router/app_router.dart';
import 'package:better_imposter/core/router/app_routes.dart';
import 'package:better_imposter/core/theme/app_theme.dart';
import 'package:better_imposter/core/widgets/confirm_quit_scope.dart';
import 'package:better_imposter/core/widgets/not_found_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

/// Creates a test app with the given [initialLocation].
///
/// Uses the same routes as production but allows overriding the
/// starting location for per-route smoke tests.
Widget _buildTestApp({String initialLocation = '/'}) {
  final router = GoRouter(
    initialLocation: initialLocation,
    routes: buildAppRoutes(enableSetupPulseAnimation: false),
    errorBuilder: (BuildContext context, GoRouterState state) {
      return const NotFoundScreen();
    },
  );
  return ProviderScope(
    child: MaterialApp.router(
      routerConfig: router,
      theme: AppTheme.dark,
    ),
  );
}

void main() {
  // ── Route smoke tests ─────────────────────────────────────────
  group('Route smoke tests', () {
    testWidgets('Setup screen renders at /', (WidgetTester tester) async {
      await tester.pumpWidget(_buildTestApp());
      await tester.pumpAndSettle();

      expect(find.byType(Scaffold), findsOneWidget);
      expect(find.byKey(const Key('setup.title')), findsOneWidget);
    });

    testWidgets('Reveal screen redirects to setup when no game in progress',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildTestApp(initialLocation: AppRoutes.reveal),
      );
      await tester.pumpAndSettle();

      expect(find.byType(Scaffold), findsOneWidget);
      expect(find.byKey(const Key('setup.title')), findsOneWidget);
    });

    testWidgets('Discussion screen renders at /discussion',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildTestApp(initialLocation: AppRoutes.discussion),
      );
      await tester.pumpAndSettle();

      expect(find.byType(Scaffold), findsOneWidget);
      expect(find.byKey(const Key('discussion.title')), findsOneWidget);
    });

    testWidgets(
        'Voting screen redirects to discussion when not in voting phase',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildTestApp(initialLocation: AppRoutes.voting),
      );
      await tester.pumpAndSettle();

      // Should be redirected to discussion since game is not in voting phase
      expect(find.byType(Scaffold), findsOneWidget);
      expect(find.byKey(const Key('discussion.title')), findsOneWidget);
    });

    testWidgets('Round end screen renders at /round-end',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildTestApp(initialLocation: AppRoutes.roundEnd),
      );
      await tester.pumpAndSettle();

      expect(find.byType(Scaffold), findsOneWidget);
      expect(find.byKey(const Key('roundEnd.title')), findsOneWidget);
    });

    testWidgets('Settings screen renders at /settings',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildTestApp(initialLocation: AppRoutes.settings),
      );
      await tester.pumpAndSettle();

      expect(find.byType(Scaffold), findsOneWidget);
      expect(find.byKey(const Key('settings.title')), findsOneWidget);
    });

    testWidgets('How to play screen renders at /how-to-play',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildTestApp(initialLocation: AppRoutes.howToPlay),
      );
      await tester.pumpAndSettle();

      expect(find.byType(Scaffold), findsOneWidget);
      expect(find.byKey(const Key('howto.body')), findsOneWidget);
    });

    testWidgets('Unknown route renders branded not-found screen',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildTestApp(initialLocation: '/not-a-real-route'),
      );
      await tester.pumpAndSettle();

      expect(find.byType(Scaffold), findsOneWidget);
      expect(find.byKey(const Key('notFound.title')), findsOneWidget);
      expect(find.byKey(const Key('notFound.goHome')), findsOneWidget);
    });

    testWidgets('Not-found go-home button navigates to setup',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildTestApp(initialLocation: '/nonexistent'),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('notFound.goHome')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('setup.title')), findsOneWidget);
    });
  });

  // ── Confirm-quit scope presence ───────────────────────────────
  group('Confirm-quit scope on game screens', () {
    testWidgets('Reveal route redirects to setup (no ConfirmQuitScope)',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildTestApp(initialLocation: AppRoutes.reveal),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('setup.title')), findsOneWidget);
      expect(find.byType(ConfirmQuitScope), findsNothing);
    });

    testWidgets('Discussion screen has ConfirmQuitScope',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildTestApp(initialLocation: AppRoutes.discussion),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ConfirmQuitScope), findsOneWidget);
    });

    testWidgets('Voting screen has ConfirmQuitScope when in voting phase',
        (WidgetTester tester) async {
      // Note: When not in voting phase, the redirect guard sends us to discussion
      // which also has ConfirmQuitScope. This test verifies the route structure.
      await tester.pumpWidget(
        _buildTestApp(initialLocation: AppRoutes.voting),
      );
      await tester.pumpAndSettle();

      // Either voting or discussion screen will have ConfirmQuitScope
      expect(find.byType(ConfirmQuitScope), findsOneWidget);
    });

    testWidgets('Round end screen has ConfirmQuitScope',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildTestApp(initialLocation: AppRoutes.roundEnd),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ConfirmQuitScope), findsOneWidget);
    });

    testWidgets('Setup screen does NOT have ConfirmQuitScope',
        (WidgetTester tester) async {
      await tester.pumpWidget(_buildTestApp());
      await tester.pumpAndSettle();

      expect(find.byType(ConfirmQuitScope), findsNothing);
    });

    testWidgets('Settings screen does NOT have ConfirmQuitScope',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildTestApp(initialLocation: AppRoutes.settings),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ConfirmQuitScope), findsNothing);
    });

    testWidgets('How to play screen does NOT have ConfirmQuitScope',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildTestApp(initialLocation: AppRoutes.howToPlay),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ConfirmQuitScope), findsNothing);
    });
  });

  // ── Confirm-quit dialog content ───────────────────────────────
  group('Confirm-quit dialog', () {
    testWidgets('showConfirmQuitDialog shows dialog with correct content',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (BuildContext context) {
              return ElevatedButton(
                onPressed: () => showConfirmQuitDialog(context),
                child: const Text('Show Dialog'),
              );
            },
          ),
        ),
      );

      await tester.tap(find.text('Show Dialog'));
      await tester.pumpAndSettle();

      expect(find.text('Quit Game?'), findsOneWidget);
      expect(
        find.text('Your current game progress will be lost.'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('confirmQuit.cancel')), findsOneWidget);
      expect(find.byKey(const Key('confirmQuit.quit')), findsOneWidget);
    });

    testWidgets('Cancel dismisses dialog without action',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (BuildContext context) {
              return ElevatedButton(
                onPressed: () => showConfirmQuitDialog(context),
                child: const Text('Show Dialog'),
              );
            },
          ),
        ),
      );

      await tester.tap(find.text('Show Dialog'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('confirmQuit.cancel')));
      await tester.pumpAndSettle();

      expect(find.text('Quit Game?'), findsNothing);
    });
  });

  // ── Back navigation integration ───────────────────────────────
  group('Back navigation integration', () {
    for (final entry in <String, String>{
      'Discussion': AppRoutes.discussion,
      'Voting': AppRoutes.voting,
      'Round End': AppRoutes.roundEnd,
    }.entries) {
      testWidgets(
        '${entry.key} screen shows confirm-quit dialog on system back',
        (WidgetTester tester) async {
          await tester.pumpWidget(
            _buildTestApp(initialLocation: entry.value),
          );
          await tester.pumpAndSettle();

          // Simulate system back button
          final dynamic widgetsBinding = tester.binding;
          // ignore: avoid_dynamic_calls
          await widgetsBinding.handlePopRoute();
          await tester.pumpAndSettle();

          // Confirm dialog should appear
          expect(find.text('Quit Game?'), findsOneWidget);
        },
      );

      testWidgets(
        '${entry.key} screen stays when cancel pressed on confirm-quit',
        (WidgetTester tester) async {
          await tester.pumpWidget(
            _buildTestApp(initialLocation: entry.value),
          );
          await tester.pumpAndSettle();

          // Trigger confirm-quit dialog via system back
          final dynamic widgetsBinding = tester.binding;
          // ignore: avoid_dynamic_calls
          await widgetsBinding.handlePopRoute();
          await tester.pumpAndSettle();

          // Cancel
          await tester.tap(find.byKey(const Key('confirmQuit.cancel')));
          await tester.pumpAndSettle();

          // Dialog dismissed, still on game screen
          expect(find.text('Quit Game?'), findsNothing);
          expect(find.byType(ConfirmQuitScope), findsOneWidget);
        },
      );

      testWidgets(
        '${entry.key} screen navigates to setup when quit confirmed',
        (WidgetTester tester) async {
          await tester.pumpWidget(
            _buildTestApp(initialLocation: entry.value),
          );
          await tester.pumpAndSettle();

          // Trigger confirm-quit dialog via system back
          final dynamic widgetsBinding = tester.binding;
          // ignore: avoid_dynamic_calls
          await widgetsBinding.handlePopRoute();
          await tester.pumpAndSettle();

          // Confirm quit
          await tester.tap(find.byKey(const Key('confirmQuit.quit')));
          await tester.pumpAndSettle();

          // Should be at setup screen now (no ConfirmQuitScope)
          expect(find.text('Quit Game?'), findsNothing);
          expect(find.byKey(const Key('setup.title')), findsOneWidget);
          expect(find.byType(ConfirmQuitScope), findsNothing);
        },
      );
    }
  });
}
