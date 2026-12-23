import 'package:better_imposter/core/theme/app_theme.dart';
import 'package:better_imposter/features/setup/presentation/setup_screen.dart';
import 'package:better_imposter/features/setup/providers/setup_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('restored custom words are shown, and Clear empties the field',
      (WidgetTester tester) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final notifier = container.read(setupProvider.notifier)
      ..setCustomWordsRaw('kiwi, plum');

    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: AppTheme.offCentre,
        home: const SetupScreen(enablePulseAnimation: false),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('kiwi, plum'), findsOneWidget);

    notifier.clearPlayers();
    await tester.pumpAndSettle();
    expect(find.text('kiwi, plum'), findsNothing);
  });

  test('player names are trimmed in the game config', () {
    final notifier = SetupNotifier()
      ..updatePlayerName(0, 'Ann ')
      ..updatePlayerName(1, ' Ben')
      ..updatePlayerName(2, 'Cat')
      ..toggleCategory('animals');
    expect(
        notifier.buildGameConfig().playerNames, <String>['Ann', 'Ben', 'Cat']);
  });
}
