// Renders the brand images from the app's own painters, so the icon, splash
// and link preview can never drift from the mark in the app. Run with:
//
//   flutter test tool/brand/render_test.dart
//   dart run flutter_launcher_icons
//   dart run flutter_native_splash:create
//
// It lives outside test/ so a plain `flutter test` does not run it.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:better_imposter/core/art/rings.dart';
import 'package:better_imposter/core/art/token.dart';
import 'package:better_imposter/core/theme/app_theme.dart';
import 'package:better_imposter/core/widgets/field_scaffold.dart';
import 'package:better_imposter/core/widgets/wordmark.dart';

/// The imposter mark centred on an optional ground. [share] is the mark's
/// diameter as a fraction of the image.
class _Mark extends StatelessWidget {
  const _Mark({required this.share, this.ground, this.count = 5});

  final double share;
  final Color? ground;
  final int count;

  @override
  Widget build(BuildContext context) => ColoredBox(
        color: ground ?? Colors.transparent,
        child: Center(
          child: FractionallySizedBox(
            widthFactor: share,
            heightFactor: share,
            child: CustomPaint(painter: RingMarkPainter(count: count)),
          ),
        ),
      );
}

class _LinkPreview extends StatelessWidget {
  const _LinkPreview();

  @override
  Widget build(BuildContext context) => FieldTheme(
        field: AppField.home,
        child: ColoredBox(
          color: AppField.home.ground,
          child: Stack(
            fit: StackFit.expand,
            children: <Widget>[
              const RingBackdrop(center: Alignment(0.75, -0.2), slip: kSlip),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 72),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Wordmark(size: 168),
                    const SizedBox(height: 24),
                    Text(
                      'One of you doesn’t know the word. Find them.',
                      style: AppText.strong17.copyWith(fontSize: 36),
                    ),
                    const SizedBox(height: 40),
                    Row(
                      children: <Widget>[
                        for (int i = 0; i < 10; i++)
                          Padding(
                            padding: const EdgeInsets.only(right: 14),
                            child: Token(seat: i, size: 84),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
}

/// The banner Google Play shows above the listing. Play may crop the edges, so
/// everything that matters stays near the middle.
class _FeatureGraphic extends StatelessWidget {
  const _FeatureGraphic();

  @override
  Widget build(BuildContext context) => FieldTheme(
        field: AppField.home,
        child: ColoredBox(
          color: AppField.home.ground,
          child: Stack(
            fit: StackFit.expand,
            children: <Widget>[
              const RingBackdrop(center: Alignment(0.75, -0.2), slip: kSlip),
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  const Wordmark(size: 136),
                  const SizedBox(height: 32),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      for (int i = 0; i < 8; i++)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          child: Token(seat: i, size: 68),
                        ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      );
}

void main() {
  setUpAll(() async {
    for (final (String family, String file) in <(String, String)>[
      ('BowlbyOne', 'bowlby_one/BowlbyOne-Regular.ttf'),
      (
        'AtkinsonHyperlegible',
        'atkinson_hyperlegible/AtkinsonHyperlegible-Bold.ttf'
      ),
    ]) {
      await (FontLoader(family)
            ..addFont(Future<ByteData>.value(ByteData.sublistView(
                File('assets/fonts/$file').readAsBytesSync()))))
          .load();
    }
  });

  const Color ground = AppColors.cobalt;
  final List<(String, Size, Widget)> images = <(String, Size, Widget)>[
    (
      'assets/brand/icon-1024.png',
      const Size.square(1024),
      const _Mark(share: 0.78, ground: ground),
    ),
    (
      'assets/brand/icon-foreground.png',
      const Size.square(1024),
      const _Mark(share: 0.8),
    ),
    // Also the splash image, which sits on the same ground.
    (
      'assets/brand/icon-maskable.png',
      const Size.square(1024),
      const _Mark(share: 0.54, ground: ground),
    ),
    // Fewer, thicker rings survive at tab size.
    (
      'web/favicon.png',
      const Size.square(96),
      const _Mark(share: 1, count: 4),
    ),
    ('web/og.png', const Size(1200, 630), const _LinkPreview()),
    (
      'store/play/icon-512.png',
      const Size.square(512),
      const _Mark(share: 0.78, ground: ground),
    ),
    (
      'store/play/feature-graphic.png',
      const Size(1024, 500),
      const _FeatureGraphic(),
    ),
  ];

  for (final (String path, Size size, Widget child) in images) {
    testWidgets('render $path', (WidgetTester tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final GlobalKey key = GlobalKey();
      await tester.pumpWidget(Directionality(
        textDirection: TextDirection.ltr,
        child: RepaintBoundary(key: key, child: child),
      ));
      final RenderRepaintBoundary boundary =
          tester.renderObject(find.byKey(key));
      await tester.runAsync(() async {
        final ui.Image image = await boundary.toImage();
        final ByteData? data =
            await image.toByteData(format: ui.ImageByteFormat.png);
        File(path).writeAsBytesSync(data!.buffer.asUint8List());
      });
    });
  }
}
