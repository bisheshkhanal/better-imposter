import 'package:better_imposter/app.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('app.dart pumps without throwing', (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: BetterImposterApp()),
    );

    // Setup screen is the initial route
    expect(find.byType(Scaffold), findsOneWidget);
    expect(find.byKey(const Key('setup.title')), findsOneWidget);
  });
}
