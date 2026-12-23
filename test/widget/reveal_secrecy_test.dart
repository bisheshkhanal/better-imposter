import 'dart:ui' as ui;

import 'package:better_imposter/core/theme/app_theme.dart';
import 'package:better_imposter/features/categories/data/categories_repository.dart';
import 'package:better_imposter/features/categories/models/word_entry.dart';
import 'package:better_imposter/features/game/models/game_state.dart';
import 'package:better_imposter/features/game/models/player.dart';
import 'package:better_imposter/features/game/presentation/reveal_screen.dart';
import 'package:better_imposter/features/game/providers/game_provider.dart';
import 'package:better_imposter/features/setup/models/game_config.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const WordEntry _word = WordEntry(word: 'Elephant', hint: 'trunk');

class _SeededGame extends GameProvider {
  _SeededGame(GameState seed)
      : super(categoriesRepository: CategoriesRepository()) {
    state = seed;
  }
}

/// Same seat and same name, so the role is the only difference.
GameState _state({required bool imposter}) => GameState(
      config: GameConfig(
        playerNames: const <String>['Alice', 'Bob', 'Carol'],
        selectedCategoryIds: const <String>['animals'],
        customWords: const <String>[],
        imposterCount: 1,
        hintEnabled: true,
        timerEnabled: false,
        timerSeconds: 120,
      ),
      players: <Player>[
        Player(
          id: 'p0',
          name: 'Alice',
          isImposter: imposter,
          assignedWord: imposter ? null : _word,
        ),
        const Player(
            id: 'p1', name: 'Bob', isImposter: false, assignedWord: _word),
        const Player(
            id: 'p2', name: 'Carol', isImposter: false, assignedWord: _word),
      ],
      secretWord: _word,
      currentPlayerIndex: 0,
      phase: GamePhase.reveal,
      currentTurnIndex: 0,
      remainingSeconds: 0,
    );

void main() {
  /// Holds the disc and returns the haptics fired plus the screen averaged
  /// into 30-pixel blocks, roughly what is left of it from across a table.
  Future<(List<Object?>, List<double>)> hold(
    WidgetTester tester, {
    required bool imposter,
  }) async {
    tester.view.physicalSize = const Size(390, 840);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final List<Object?> haptics = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (MethodCall call) async {
        if (call.method == 'HapticFeedback.vibrate') {
          haptics.add(call.arguments);
        }
        return null;
      },
    );
    addTearDown(() => tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null));

    final GlobalKey key = GlobalKey();
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: <Override>[
          gameProvider
              .overrideWith((_) => _SeededGame(_state(imposter: imposter))),
        ],
        child: RepaintBoundary(
          key: key,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: AppTheme.offCentre,
            home: const RevealScreen(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final TestGesture gesture = await tester.startGesture(
      tester.getCenter(find.byKey(const Key('reveal.tapCard'))),
    );
    await tester.pumpAndSettle();

    late ByteData data;
    final RenderRepaintBoundary boundary = tester.renderObject(find.byKey(key));
    await tester.runAsync(() async {
      final ui.Image image = await boundary.toImage();
      data = (await image.toByteData())!;
    });
    await gesture.up();
    await tester.pumpAndSettle();

    const int block = 30;
    final List<double> blocks = <double>[];
    for (int by = 0; by < 840 ~/ block; by++) {
      for (int bx = 0; bx < 390 ~/ block; bx++) {
        for (int channel = 0; channel < 3; channel++) {
          double sum = 0;
          for (int y = 0; y < block; y++) {
            for (int x = 0; x < block; x++) {
              sum += data.getUint8(
                  ((by * block + y) * 390 + bx * block + x) * 4 + channel);
            }
          }
          blocks.add(sum / (block * block));
        }
      }
    }
    return (haptics, blocks);
  }

  testWidgets('crew and imposter look and feel the same from a distance',
      (WidgetTester tester) async {
    final (List<Object?> crewBuzz, List<double> crew) =
        await hold(tester, imposter: false);
    final (List<Object?> imposterBuzz, List<double> imposter) =
        await hold(tester, imposter: true);

    expect(imposterBuzz, crewBuzz);
    expect(crewBuzz, hasLength(1));

    double total = 0;
    for (int i = 0; i < crew.length; i++) {
      total += (crew[i] - imposter[i]).abs();
    }
    // Out of 255. Different text costs a little; a stamp or a tint costs more.
    expect(total / crew.length, lessThan(2.0));

    double mean(List<double> v) =>
        v.reduce((double a, double b) => a + b) / v.length;
    expect((mean(crew) - mean(imposter)).abs(), lessThan(1.0));
  });

  testWidgets('nothing about the role is in the tree once the disc closes',
      (WidgetTester tester) async {
    await hold(tester, imposter: true);
    expect(find.byKey(const Key('reveal.imposterText')), findsNothing);
    expect(find.byKey(const Key('reveal.hint')), findsNothing);
    expect(find.text('TRUNK'), findsNothing);
  });
}
