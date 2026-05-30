import 'package:better_imposter/core/theme/app_theme.dart';
import 'package:better_imposter/features/settings/presentation/settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// Wraps [SettingsScreen] in a [MaterialApp] with the production theme.
Widget _buildTestApp({UrlLauncherFn? urlLauncher}) {
  return MaterialApp(
    theme: AppTheme.dark,
    home: SettingsScreen(urlLauncher: urlLauncher),
  );
}

void main() {
  setUp(() {
    PackageInfo.setMockInitialValues(
      appName: 'BetterImposter',
      packageName: 'com.betterimposter.app',
      version: '1.0.0',
      buildNumber: '1',
      buildSignature: '',
      installerStore: '',
    );
  });

  group('SettingsScreen', () {
    // ── Row presence ──────────────────────────────────────────────
    group('row presence', () {
      testWidgets('language row exists', (WidgetTester tester) async {
        await tester.pumpWidget(_buildTestApp());
        expect(find.byKey(const Key('settings.language')), findsOneWidget);
      });

      testWidgets('terms row exists', (WidgetTester tester) async {
        await tester.pumpWidget(_buildTestApp());
        expect(find.byKey(const Key('settings.terms')), findsOneWidget);
      });

      testWidgets('privacy row exists', (WidgetTester tester) async {
        await tester.pumpWidget(_buildTestApp());
        expect(find.byKey(const Key('settings.privacy')), findsOneWidget);
      });

      testWidgets('support row exists', (WidgetTester tester) async {
        await tester.pumpWidget(_buildTestApp());
        expect(find.byKey(const Key('settings.support')), findsOneWidget);
      });

      testWidgets('donate row exists', (WidgetTester tester) async {
        await tester.pumpWidget(_buildTestApp());
        expect(find.byKey(const Key('settings.donate')), findsOneWidget);
      });

      testWidgets('version text exists', (WidgetTester tester) async {
        await tester.pumpWidget(_buildTestApp());
        expect(find.byKey(const Key('settings.version')), findsOneWidget);
      });

      testWidgets('settings title exists', (WidgetTester tester) async {
        await tester.pumpWidget(_buildTestApp());
        expect(find.byKey(const Key('settings.title')), findsOneWidget);
      });
    });

    // ── Tappability ───────────────────────────────────────────────
    group('tappability', () {
      testWidgets('language row is tappable', (WidgetTester tester) async {
        await tester.pumpWidget(_buildTestApp(
          urlLauncher: (_) async => true,
        ));
        await tester.tap(find.byKey(const Key('settings.language')));
        await tester.pump();
        // No crash = tappable with onTap wired.
      });

      testWidgets('terms row is tappable', (WidgetTester tester) async {
        await tester.pumpWidget(_buildTestApp(
          urlLauncher: (_) async => true,
        ));
        await tester.tap(find.byKey(const Key('settings.terms')));
        await tester.pump();
      });

      testWidgets('privacy row is tappable', (WidgetTester tester) async {
        await tester.pumpWidget(_buildTestApp(
          urlLauncher: (_) async => true,
        ));
        await tester.tap(find.byKey(const Key('settings.privacy')));
        await tester.pump();
      });

      testWidgets('support row is tappable', (WidgetTester tester) async {
        await tester.pumpWidget(_buildTestApp(
          urlLauncher: (_) async => true,
        ));
        await tester.tap(find.byKey(const Key('settings.support')));
        await tester.pump();
      });

      testWidgets('donate row is tappable', (WidgetTester tester) async {
        await tester.pumpWidget(_buildTestApp(
          urlLauncher: (_) async => true,
        ));
        await tester.tap(find.byKey(const Key('settings.donate')));
        await tester.pump();
      });
    });

    // ── Version ───────────────────────────────────────────────────
    group('version', () {
      testWidgets('version text is non-empty', (WidgetTester tester) async {
        await tester.pumpWidget(_buildTestApp());
        await tester.pump(); // Let FutureBuilder resolve.

        final versionFinder = find.byKey(const Key('settings.version'));
        expect(versionFinder, findsOneWidget);

        final text = tester.widget<Text>(versionFinder);
        expect(text.data, isNotNull);
        expect(text.data, isNotEmpty);
        expect(text.data, contains('1.0.0'));
      });
    });

    // ── Email fallback ────────────────────────────────────────────
    group('email fallback', () {
      testWidgets('shows snackbar when email client unavailable',
          (WidgetTester tester) async {
        await tester.pumpWidget(_buildTestApp(
          urlLauncher: (_) async => false,
        ));

        await tester.tap(find.byKey(const Key('settings.support')));
        await tester.pump(); // Process tap + async result.

        expect(
          find.text(
            'Could not open email client. Reach us at '
            '${SettingsScreen.supportEmail}',
          ),
          findsOneWidget,
        );
      });

      testWidgets('shows snackbar when launcher throws',
          (WidgetTester tester) async {
        await tester.pumpWidget(_buildTestApp(
          urlLauncher: (_) async => throw Exception('No email client'),
        ));

        await tester.tap(find.byKey(const Key('settings.support')));
        await tester.pump(); // Process tap + async exception.

        expect(
          find.text(
            'Could not open email client. Reach us at '
            '${SettingsScreen.supportEmail}',
          ),
          findsOneWidget,
        );
      });

      testWidgets('shows generic fallback for non-email URL failure',
          (WidgetTester tester) async {
        await tester.pumpWidget(_buildTestApp(
          urlLauncher: (_) async => false,
        ));

        await tester.tap(find.byKey(const Key('settings.terms')));
        await tester.pump();

        expect(find.text('Could not open link.'), findsOneWidget);
      });
    });
  });
}
