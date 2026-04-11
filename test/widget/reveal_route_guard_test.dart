import 'dart:convert';

import 'package:better_imposter/core/router/app_router.dart';
import 'package:better_imposter/core/router/app_routes.dart';
import 'package:better_imposter/core/theme/app_theme.dart';
import 'package:better_imposter/features/categories/data/categories_repository.dart';
import 'package:better_imposter/features/categories/models/word_entry.dart';
import 'package:better_imposter/features/game/models/game_state.dart';
import 'package:better_imposter/features/game/models/player.dart';
import 'package:better_imposter/features/game/providers/game_provider.dart';
import 'package:better_imposter/features/setup/models/game_config.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

Widget _buildTestApp({String initialLocation = '/'}) {
  final router = GoRouter(
    initialLocation: initialLocation,
    routes: buildAppRoutes(enableSetupPulseAnimation: false),
  );
  return ProviderScope(
    child: MaterialApp.router(
      routerConfig: router,
      theme: AppTheme.dark,
    ),
  );
}

void main() {
  testWidgets(
    'redirects to setup when navigating to /reveal with no game',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildTestApp(initialLocation: AppRoutes.reveal),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('setup.title')), findsOneWidget);
      expect(find.byKey(const Key('reveal.title')), findsNothing);
    },
  );

  testWidgets('stays on reveal when game is active',
      (WidgetTester tester) async {
    final CategoriesRepository testRepository = CategoriesRepository(
      categoryIds: const <String>['test'],
      assetLoader: (String assetPath) async {
        return jsonEncode(<String, dynamic>{
          'id': 'test',
          'displayName': 'Test',
          'words': <Map<String, dynamic>>[
            <String, dynamic>{
              'word': 'Elephant',
              'hints': <String>['trunk', 'gray', 'tusk'],
            },
          ],
        });
      },
    );

    final GoRouter router = GoRouter(
      initialLocation: AppRoutes.reveal,
      routes: buildAppRoutes(enableSetupPulseAnimation: false),
    );

    final GameState gameState = GameState(
      config: GameConfig(
        playerNames: const <String>['Alice', 'Bob', 'Carol'],
        selectedCategoryIds: const <String>['test'],
        customWords: const <String>[],
        imposterCount: 1,
        hintEnabled: true,
        timerEnabled: false,
        timerSeconds: 0,
      ),
      players: <Player>[
        Player(
          id: 'player_0',
          name: 'Alice',
          isImposter: false,
          assignedWord: const WordEntry(
            word: 'Elephant',
            hints: <String>['trunk', 'gray', 'tusk'],
          ),
        ),
        Player(
          id: 'player_1',
          name: 'Bob',
          isImposter: true,
          assignedWord: null,
        ),
        Player(
          id: 'player_2',
          name: 'Carol',
          isImposter: false,
          assignedWord: const WordEntry(
            word: 'Elephant',
            hints: <String>['trunk', 'gray', 'tusk'],
          ),
        ),
      ],
      secretWord: const WordEntry(
        word: 'Elephant',
        hints: <String>['trunk', 'gray', 'tusk'],
      ),
      currentPlayerIndex: 0,
      phase: GamePhase.reveal,
      currentTurnIndex: 0,
      remainingSeconds: 0,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          gameProvider.overrideWith(
            (ref) => GameProvider(categoriesRepository: testRepository)
              ..state = gameState,
          ),
        ],
        child: MaterialApp.router(
          routerConfig: router,
          theme: AppTheme.dark,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('reveal.tapCard')), findsOneWidget);
    expect(find.byKey(const Key('setup.title')), findsNothing);
  });
}
