import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:better_imposter/core/theme/app_theme.dart';

enum TokenPattern {
  stripes,
  checks,
  halves,
  dots,
  wedges,
  diagonals,
  waves,
  quarters,
  crosses,
  zigzag,
}

/// Two inks and a pattern: one player's disc.
@immutable
class TokenStyle {
  const TokenStyle(this.pattern, this.a, this.b);

  final TokenPattern pattern;
  final Color a;
  final Color b;
}

/// One token per seat, up to ten. Every pattern is different, so nobody has
/// to tell players apart by colour. Concentric rings are missing on purpose:
/// they belong to the crew and imposter marks in `rings.dart`.
const List<TokenStyle> kTokens = <TokenStyle>[
  TokenStyle(TokenPattern.stripes, AppColors.tomato, AppColors.chalk),
  TokenStyle(TokenPattern.checks, AppColors.butter, AppColors.ink),
  TokenStyle(TokenPattern.halves, AppColors.pink, AppColors.cobalt),
  TokenStyle(TokenPattern.dots, AppColors.fern, AppColors.butter),
  TokenStyle(TokenPattern.wedges, AppColors.chalk, AppColors.cobalt),
  TokenStyle(TokenPattern.diagonals, AppColors.pink, AppColors.ink),
  TokenStyle(TokenPattern.waves, AppColors.fern, AppColors.chalk),
  TokenStyle(TokenPattern.quarters, AppColors.butter, AppColors.tomato),
  TokenStyle(TokenPattern.crosses, AppColors.cobalt, AppColors.butter),
  TokenStyle(TokenPattern.zigzag, AppColors.tomato, AppColors.pink),
];

TokenStyle tokenFor(int seat) => kTokens[seat.abs() % kTokens.length];

/// Paints seat [seat]'s token as a disc with a chalk rim.
void paintToken(Canvas canvas, Offset c, double radius, int seat) {
  final TokenStyle s = tokenFor(seat);
  canvas.drawCircle(c, radius, Paint()..color = AppColors.chalk);
  final double r = radius * 0.92;
  final Paint a = Paint()..color = s.a;
  final Paint b = Paint()..color = s.b;
  canvas.save();
  canvas.clipPath(Path()..addOval(Rect.fromCircle(center: c, radius: r)));
  canvas.translate(c.dx, c.dy);
  // From here on the disc spans -1..1.
  canvas.scale(r);
  const Rect box = Rect.fromLTRB(-1.05, -1.05, 1.05, 1.05);
  canvas.drawRect(box, a);

  switch (s.pattern) {
    case TokenPattern.stripes:
      for (double y = -0.8; y < 1; y += 0.8) {
        canvas.drawRect(Rect.fromLTWH(-1.05, y - 0.2, 2.1, 0.4), b);
      }
    case TokenPattern.checks:
      for (int i = 0; i < 4; i++) {
        for (int j = i.isEven ? 0 : 1; j < 4; j += 2) {
          canvas.drawRect(
              Rect.fromLTWH(-1 + i * 0.5, -1 + j * 0.5, 0.5, 0.5), b);
        }
      }
    case TokenPattern.halves:
      canvas.drawRect(const Rect.fromLTRB(0, -1.05, 1.05, 1.05), b);
      const Rect inner = Rect.fromLTRB(-0.5, -0.5, 0.5, 0.5);
      canvas.drawArc(inner, math.pi / 2, math.pi, true, b);
      canvas.drawArc(inner, -math.pi / 2, math.pi, true, a);
    case TokenPattern.dots:
      for (int row = -2; row <= 2; row++) {
        for (int col = -2; col <= 2; col++) {
          final double shift = row.isOdd ? 0.26 : 0;
          canvas.drawCircle(Offset(col * 0.52 + shift, row * 0.45), 0.16, b);
        }
      }
    case TokenPattern.wedges:
      for (int i = 0; i < 8; i++) {
        canvas.drawArc(const Rect.fromLTRB(-1.2, -1.2, 1.2, 1.2),
            i * math.pi / 4, math.pi / 8, true, b);
      }
    case TokenPattern.diagonals:
      canvas.rotate(math.pi / 4);
      for (double x = -1.0; x < 1.2; x += 0.5) {
        canvas.drawRect(Rect.fromLTWH(x - 0.125, -1.3, 0.25, 2.6), b);
      }
    case TokenPattern.waves:
      final Paint line = Paint()
        ..color = s.b
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.2;
      for (int row = 0; row < 5; row++) {
        final double y = -0.9 + row * 0.45;
        final Path p = Path()..moveTo(-1.2, y);
        for (int k = 0; k < 4; k++) {
          p.relativeQuadraticBezierTo(0.15, k.isEven ? -0.34 : 0.34, 0.6, 0);
        }
        canvas.drawPath(p, line);
      }
    case TokenPattern.quarters:
      canvas.drawRect(const Rect.fromLTRB(0, -1.05, 1.05, 0), b);
      canvas.drawRect(const Rect.fromLTRB(-1.05, 0, 0, 1.05), b);
    case TokenPattern.crosses:
      for (final Offset o in const <Offset>[
        Offset(-0.42, -0.42),
        Offset(0.42, -0.42),
        Offset(-0.42, 0.42),
        Offset(0.42, 0.42),
      ]) {
        canvas.drawRect(Rect.fromCenter(center: o, width: 0.6, height: 0.2), b);
        canvas.drawRect(Rect.fromCenter(center: o, width: 0.2, height: 0.6), b);
      }
    case TokenPattern.zigzag:
      final Paint line = Paint()
        ..color = s.b
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.22;
      for (int row = 0; row < 5; row++) {
        final Path p = Path()..moveTo(-1.2, -0.95 + row * 0.5);
        for (int k = 0; k < 8; k++) {
          p.relativeLineTo(0.3, k.isEven ? 0.26 : -0.26);
        }
        canvas.drawPath(p, line);
      }
  }
  canvas.restore();
}

/// A player's token.
class Token extends StatelessWidget {
  const Token({super.key, required this.seat, required this.size});

  /// Position at the table. It says nothing about roles.
  final int seat;
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: CustomPaint(
          size: Size.square(size),
          painter: TokenPainter(seat),
        ),
      );
}

class TokenPainter extends CustomPainter {
  const TokenPainter(this.seat);

  final int seat;

  @override
  void paint(Canvas canvas, Size size) =>
      paintToken(canvas, size.center(Offset.zero), size.shortestSide / 2, seat);

  @override
  bool shouldRepaint(TokenPainter old) => old.seat != seat;
}

/// A seat nobody has taken yet.
class EmptySeat extends StatelessWidget {
  const EmptySeat({super.key, required this.size});

  final double size;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: AppField.of(context).line, width: 2),
        ),
      );
}
