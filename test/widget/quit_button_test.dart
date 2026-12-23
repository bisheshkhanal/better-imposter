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

const WordEntry _word = WordEntry(word: 'Apple', hint: 'Fruit');
const List<String> _names = <String>['Ann', 'Ben', 'Cat'];

GameState _state(GamePhase phase) => GameState(
      config: GameConfig(
        playerNames: _names,
        selectedCategoryIds: const <String>['animals'],
        customWords: const <String>[],
        imposterCount: 1,
        hintEnabled: true,
        timerEnabled: false,
        timerSeconds: 60,
      ),
      players: <Player>[
        for (int i = 0; i < _names.length; i++)
          Player(
            id: 'p$i',
            name: _names[i],
            isImposter: i == 0,
            assignedWord: i == 0 ? null : _word,
          ),
      ],
      secretWord: _word,
      currentPlayerIndex: 0,
      phase: phase,
      currentTurnIndex: 0,
      remainingSeconds: 0,
    );

void main() {
  const Map<GamePhase, String> screens = <GamePhase, String>{
    GamePhase.reveal: AppRoutes.reveal,
    GamePhase.discussion: AppRoutes.discussion,
    GamePhase.voting: AppRoutes.voting,
  };

  for (final MapEntry<GamePhase, String> screen in screens.entries) {
    testWidgets('${screen.key.name} can be quit without a system back button',
        (WidgetTester tester) async {
      final container = ProviderContainer(overrides: <Override>[
        gameProvider.overrideWith(
          (ref) => GameProvider(categoriesRepository: CategoriesRepository())
            ..state = _state(screen.key),
        ),
      ]);
      addTearDown(container.dispose);
      final router = GoRouter(
        initialLocation: screen.value,
        routes: buildAppRoutes(enableSetupPulseAnimation: false),
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          theme: AppTheme.offCentre,
          routerConfig: router,
        ),
      ));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('game.quit')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirmQuit.cancel')));
      await tester.pumpAndSettle();
      expect(container.read(gameProvider).players, isNotEmpty);

      await tester.tap(find.byKey(const Key('game.quit')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirmQuit.quit')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('setup.title')), findsOneWidget);
      expect(container.read(gameProvider).players, isEmpty);
    });
  }
}
