import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:better_imposter/core/theme/app_theme.dart';
import 'package:better_imposter/features/setup/presentation/setup_screen.dart';

/// The start bar hides while a phone keyboard is open, so every way of moving
/// on from a text field must close the keyboard.
void main() {
  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  Future<void> typeName(WidgetTester tester) async {
    await tester.pumpWidget(ProviderScope(
      child: MaterialApp(
        theme: AppTheme.offCentre,
        home: const SetupScreen(),
      ),
    ));
    await tester.pumpAndSettle();
    final Finder field = find.byKey(const Key('setup.playerNameField.0'));
    await tester.ensureVisible(field);
    await tester.pumpAndSettle();
    await tester.tap(field);
    await tester.pumpAndSettle();
    expect(tester.testTextInput.isVisible, isTrue);
  }

  testWidgets('scrolling the form closes the keyboard', (tester) async {
    await typeName(tester);
    await tester.drag(
        find.byType(SingleChildScrollView).first, const Offset(0, -80));
    await tester.pumpAndSettle();
    expect(tester.testTextInput.isVisible, isFalse);
  });

  testWidgets('picking a category closes the keyboard', (tester) async {
    await typeName(tester);
    final Finder card = find.byKey(const Key('categories.card.animals'));
    await tester.ensureVisible(card);
    await tester.pumpAndSettle();
    await tester.tap(card);
    await tester.pumpAndSettle();
    expect(tester.testTextInput.isVisible, isFalse);
  });

  testWidgets('custom words can be finished with Done', (tester) async {
    await typeName(tester);
    const Key done = Key('options.customWords.done');
    expect(find.byKey(done), findsNothing);
    tester.view.viewInsets = const FakeViewPadding(bottom: 600);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();
    await tester
        .showKeyboard(find.byKey(const Key('options.customWords.input')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(done));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(done));
    await tester.pumpAndSettle();
    expect(tester.testTextInput.isVisible, isFalse);
  });

  testWidgets('next goes from name to name and closes on the last',
      (tester) async {
    await typeName(tester);
    for (int i = 1; i < 3; i++) {
      await tester.testTextInput.receiveAction(TextInputAction.next);
      await tester.pumpAndSettle();
      final TextField field =
          tester.widget(find.byKey(Key('setup.playerNameField.$i')));
      expect(field.focusNode!.hasFocus, isTrue);
    }
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(tester.testTextInput.isVisible, isFalse);
    expect(find.byKey(const Key('setup.playerNameField.2')), findsOneWidget);
  });
}
