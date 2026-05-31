import 'dart:convert';
import 'dart:math';

import 'package:better_imposter/core/router/app_router.dart';
import 'package:better_imposter/core/router/app_routes.dart';
import 'package:better_imposter/core/theme/app_theme.dart';
import 'package:better_imposter/features/categories/data/categories_repository.dart';
import 'package:better_imposter/features/game/providers/game_provider.dart';
import 'package:better_imposter/features/setup/models/game_config.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

CategoriesRepository _buildTestRepository() {
  return CategoriesRepository(
    categoryIds: <String>['animals'],
    assetLoader: (String assetPath) async {
      return jsonEncode(<String, dynamic>{
        'id': assetPath.split('/').last.replaceAll('.json', ''),
        'displayName': 'Test',
        'words': <Map<String, dynamic>>[
          <String, dynamic>{
            'word': 'Elephant',
            'hints': <String>['trunk', 'gray', 'tusk'],
          },
          <String, dynamic>{
            'word': 'Giraffe',
            'hints': <String>['tall', 'spotted', 'neck'],
          },
          <String, dynamic>{
            'word': 'Penguin',
            'hints': <String>['cold', 'waddle', 'tuxedo'],
          },
        ],
      });
    },
  );
}

/// A [GameProvider] subclass that counts `startGame` calls.
class SpyGameProvider extends GameProvider {
  int startGameCallCount = 0;

  SpyGameProvider({required super.categoriesRepository})
      : super(random: Random(42));

  @override
  Future<void> startGame(GameConfig config) async {
    startGameCallCount++;
    await super.startGame(config);
  }
}

Widget _buildTestApp({required CategoriesRepository testRepository}) {
  final router = GoRouter(
    initialLocation: AppRoutes.setup,
    routes: buildAppRoutes(enableSetupPulseAnimation: false),
  );

  return ProviderScope(
    overrides: [
      gameProvider.overrideWith(
        (ref) => GameProvider(categoriesRepository: testRepository),
      ),
    ],
    child: MaterialApp.router(
      routerConfig: router,
      theme: AppTheme.dark,
    ),
  );
}

Future<void> _scrollToVisible(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('setup handoff reaches reveal without fallback',
      (WidgetTester tester) async {
    final testRepository = _buildTestRepository();

    await tester.pumpWidget(_buildTestApp(testRepository: testRepository));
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
      'Carol',
    );
    await tester.pumpAndSettle();

    await _scrollToVisible(
        tester, find.byKey(const Key('categories.card.animals')));
    await tester.tap(find.byKey(const Key('categories.card.animals')));
    await tester.pumpAndSettle();

    await _scrollToVisible(tester, find.byKey(const Key('setup.startGame')));
    await tester.tap(find.byKey(const Key('setup.startGame')));
    await tester.pumpAndSettle(const Duration(seconds: 5));

    expect(find.byKey(const Key('reveal.tapCard')), findsOneWidget);
    expect(find.text('No game in progress'), findsNothing);
  });

  // ── Pass 3: double-tap guard ──────────────────────────────────
  group('Pass 3: double-tap guard', () {
    testWidgets('tapping Start Game twice rapidly calls startGame once',
        (WidgetTester tester) async {
      final spyProvider = SpyGameProvider(
        categoriesRepository: _buildTestRepository(),
      );

      final router = GoRouter(
        initialLocation: AppRoutes.setup,
        routes: buildAppRoutes(enableSetupPulseAnimation: false),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: <Override>[
            gameProvider.overrideWith((ref) => spyProvider),
          ],
          child: MaterialApp.router(
            routerConfig: router,
            theme: AppTheme.dark,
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
        'Carol',
      );
      await tester.pumpAndSettle();

      // Select a category
      await _scrollToVisible(
          tester, find.byKey(const Key('categories.card.animals')));
      await tester.tap(find.byKey(const Key('categories.card.animals')));
      await tester.pumpAndSettle();

      // Scroll to Start Game button
      await _scrollToVisible(tester, find.byKey(const Key('setup.startGame')));
      await tester.pumpAndSettle();

      // Tap once, pump to let setState rebuild the button as disabled,
      // then tap again — the second tap should be a no-op.
      final startBtn = find.byKey(const Key('setup.startGame'));
      await tester.tap(startBtn);
      await tester.pump(); // processes callback, sets _isStarting = true, rebuilds
      await tester.tap(startBtn); // button is now disabled — no-op
      await tester.pumpAndSettle(const Duration(seconds: 5));

      // startGame should have been called at most once
      expect(spyProvider.startGameCallCount, 1);

      // Navigation should have happened exactly once (on reveal screen)
      expect(find.byKey(const Key('reveal.tapCard')), findsOneWidget);
    });
  });
}
