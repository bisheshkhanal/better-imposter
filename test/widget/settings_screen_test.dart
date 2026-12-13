import 'package:better_imposter/core/config/app_links.dart';
import 'package:better_imposter/core/theme/app_theme.dart';
import 'package:better_imposter/features/settings/presentation/settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';

Widget _buildTestApp({UrlLauncherFn? urlLauncher}) {
  return MaterialApp(
    theme: AppTheme.caseFile,
    home: SettingsScreen(urlLauncher: urlLauncher),
  );
}

void main() {
  setUp(() {
    PackageInfo.setMockInitialValues(
      appName: 'BetterImposter',
      packageName: 'app.betterimposter',
      version: '1.0.0',
      buildNumber: '1',
      buildSignature: '',
      installerStore: '',
    );
  });

  group('SettingsScreen', () {
    testWidgets('renders requested rows and removes retired rows',
        (WidgetTester tester) async {
      await tester.pumpWidget(_buildTestApp());
      for (final key in <String>[
        'settings.howToPlay',
        'settings.language',
        'settings.terms',
        'settings.privacy',
        'settings.feedback',
        'settings.source',
        'settings.version',
      ]) {
        expect(find.byKey(Key(key)), findsOneWidget);
      }
      expect(find.byKey(const Key('settings.support')), findsNothing);
      expect(find.byKey(const Key('settings.donate')), findsNothing);
    });

    testWidgets('shows static English language', (WidgetTester tester) async {
      await tester.pumpWidget(_buildTestApp());
      expect(find.text('ENGLISH'), findsOneWidget);
      expect(find.byType(Switch), findsNothing);
    });

    for (final entry in <(String, String)>[
      ('settings.terms', AppLinks.termsUrl),
      ('settings.privacy', AppLinks.privacyUrl),
      ('settings.feedback', AppLinks.feedbackUrl),
      ('settings.source', AppLinks.sourceUrl),
    ]) {
      testWidgets('${entry.$1} opens its configured URI',
          (WidgetTester tester) async {
        Uri? captured;
        await tester.pumpWidget(_buildTestApp(
          urlLauncher: (Uri uri) async {
            captured = uri;
            return true;
          },
        ));
        await tester.ensureVisible(find.byKey(Key(entry.$1)));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(Key(entry.$1)));
        await tester.pump();
        expect(captured.toString(), entry.$2);
      });
    }

    testWidgets('shows mono version footer', (WidgetTester tester) async {
      await tester.pumpWidget(_buildTestApp());
      await tester.pump();
      final text =
          tester.widget<Text>(find.byKey(const Key('settings.version')));
      expect(text.data, 'BETTER IMPOSTER · V1.0.0');
    });

    testWidgets('failed launcher shows fallback', (WidgetTester tester) async {
      await tester.pumpWidget(_buildTestApp(urlLauncher: (_) async => false));
      await tester.tap(find.byKey(const Key('settings.feedback')));
      await tester.pump();
      expect(find.text('Could not open link.'), findsOneWidget);
    });

    testWidgets('launcher exception shows fallback',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildTestApp(urlLauncher: (_) async => throw Exception('failed')),
      );
      await tester.ensureVisible(find.byKey(const Key('settings.source')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('settings.source')));
      await tester.pump();
      expect(find.text('Could not open link.'), findsOneWidget);
    });

    testWidgets('copy action writes failed URL to clipboard',
        (WidgetTester tester) async {
      final clipboard = <String>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') {
          clipboard.add((call.arguments as Map)['text'] as String);
        }
        return null;
      });
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, null);
      });

      await tester.pumpWidget(_buildTestApp(urlLauncher: (_) async => false));
      await tester.tap(find.byKey(const Key('settings.terms')));
      await tester.pump();
      tester.widget<SnackBarAction>(find.byType(SnackBarAction)).onPressed();
      await tester.pump();
      expect(clipboard.last, AppLinks.termsUrl);
    });
  });
}
