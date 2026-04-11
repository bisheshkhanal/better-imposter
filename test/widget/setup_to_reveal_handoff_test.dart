import 'dart:convert';

import 'package:better_imposter/core/router/app_router.dart';
import 'package:better_imposter/core/router/app_routes.dart';
import 'package:better_imposter/core/theme/app_theme.dart';
import 'package:better_imposter/features/categories/data/categories_repository.dart';
import 'package:better_imposter/features/game/providers/game_provider.dart';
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
}
