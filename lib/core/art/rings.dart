import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:better_imposter/core/art/token.dart';
import 'package:better_imposter/core/theme/app_theme.dart';

/// How far the rings lean in the imposter mark.
const double kSlip = 0.62;

/// The direction they lean: up and to the right, like a sideways look.
const Offset _lean = Offset(0.83, -0.56);

/// Paints nested discs in alternating [colors], outermost first.
///
/// With [slip] 0 they share a centre: the crew mark. As [slip] grows, each
/// disc sits further off centre than the one around it: the imposter mark.
/// Below 1 the discs always stay nested.
void paintRings(
  Canvas canvas,
  Offset c,
  double radius, {
  required List<Color> colors,
  int count = 5,
  double slip = 0,
}) {
  for (int i = 0; i < count; i++) {
    final double k = i / count;
    canvas.drawCircle(
      c + _lean * (radius * k * slip),
      radius * (1 - k),
      Paint()..color = colors[i % colors.length],
    );
  }
}

/// The crew or imposter mark on its own.
class RingMark extends StatelessWidget {
  const RingMark({super.key, required this.size, this.imposter = true});

  final double size;
  final bool imposter;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: CustomPaint(
          size: Size.square(size),
          painter: RingMarkPainter(slip: imposter ? kSlip : 0),
        ),
      );
}

class RingMarkPainter extends CustomPainter {
  const RingMarkPainter({
    this.slip = kSlip,
    this.count = 5,
    this.colors = const <Color>[AppColors.chalk, AppColors.ink],
  });

  final double slip;
  final int count;
  final List<Color> colors;

  @override
  void paint(Canvas canvas, Size size) => paintRings(
        canvas,
        size.center(Offset.zero),
        size.shortestSide / 2,
        colors: colors,
        count: count,
        slip: slip,
      );

  @override
  bool shouldRepaint(RingMarkPainter old) =>
      old.slip != slip || old.count != count || old.colors != colors;
}

/// Giant tone-on-tone rings behind a whole screen.
class RingBackdrop extends StatelessWidget {
  const RingBackdrop({
    super.key,
    this.center = const Alignment(0.9, -0.8),
    this.slip = 0,
    this.spread = 1,
  });

  final Alignment center;
  final double slip;

  /// 0 nothing, 1 rings cover the screen. Animate it for a burst.
  final double spread;

  @override
  Widget build(BuildContext context) {
    final AppField f = AppField.of(context);
    return CustomPaint(
      size: Size.infinite,
      painter: _BackdropPainter(center, slip, spread, f.ground, f.tone),
    );
  }
}

class _BackdropPainter extends CustomPainter {
  const _BackdropPainter(
      this.center, this.slip, this.spread, this.ground, this.tone);

  final Alignment center;
  final double slip;
  final double spread;
  final Color ground;
  final Color tone;

  @override
  void paint(Canvas canvas, Size size) {
    if (spread <= 0) return;
    canvas.clipRect(Offset.zero & size);
    final double reach =
        math.sqrt(size.width * size.width + size.height * size.height);
    // Bands stay a readable width whatever the window size.
    final int count = (reach / 58).round().clamp(8, 40);
    paintRings(
      canvas,
      center.alongSize(size),
      reach * spread * (1 + slip * 0.6),
      colors: <Color>[tone, ground],
      count: count,
      slip: slip,
    );
  }

  @override
  bool shouldRepaint(_BackdropPainter old) =>
      old.center != center ||
      old.slip != slip ||
      old.spread != spread ||
      old.ground != ground ||
      old.tone != tone;
}

/// A player's token that wobbles, then flips over to show the imposter mark.
/// Plays once with a heavy haptic at the turn. With reduced motion it is
/// already flipped.
class FlipToken extends StatefulWidget {
  const FlipToken({
    super.key,
    required this.seat,
    required this.size,
    this.haptic = true,
  });

  final int seat;
  final double size;
  final bool haptic;

  @override
  State<FlipToken> createState() => _FlipTokenState();
}

class _FlipTokenState extends State<FlipToken>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: AppDurations.flip);
  bool _started = false;
  bool _turned = false;

  static const double _turnFrom = 0.45;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (AppMotion.reduced(context)) {
      _controller.value = 1;
      if (widget.haptic) HapticFeedback.heavyImpact();
      return;
    }
    _controller.addListener(() {
      if (_turned || _controller.value < 0.7) return;
      _turned = true;
      if (widget.haptic) HapticFeedback.heavyImpact();
    });
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (BuildContext context, Widget? _) {
          final double v = _controller.value;
          final double wobble =
              v < _turnFrom ? math.sin(v / _turnFrom * math.pi * 5) * 0.12 : 0;
          final double turn = Curves.easeInOutCubic
              .transform(((v - _turnFrom) / (1 - _turnFrom)).clamp(0.0, 1.0));
          final bool back = turn >= 0.5;
          return Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.0012)
              ..rotateZ(wobble)
              ..rotateY(math.pi * (back ? turn - 1 : turn)),
            child: CustomPaint(
              size: Size.square(widget.size),
              painter: back
                  ? const RingMarkPainter()
                  : TokenPainter(widget.seat) as CustomPainter,
            ),
          );
        },
      ),
    );
  }
}
