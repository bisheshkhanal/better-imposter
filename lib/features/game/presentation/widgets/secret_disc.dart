import 'package:flutter/material.dart';

import 'package:better_imposter/core/art/rings.dart';
import 'package:better_imposter/core/art/token.dart';
import 'package:better_imposter/core/theme/app_theme.dart';

/// A player's token that opens from the middle while it is held.
///
/// SECRECY: everything a bystander could read from across the table (colour,
/// brightness, size, timing) depends only on [seat] and [open], never on the
/// role. What differs is the text, laid out in one shared block, and whether
/// the faint rings behind it line up. Those rings are printed almost tone on
/// tone, so they only show at reading distance.
class SecretDisc extends StatelessWidget {
  const SecretDisc({
    super.key,
    required this.seat,
    required this.size,
    required this.open,
    required this.imposter,
    required this.secretBuilder,
  });

  final int seat;
  final double size;

  /// 0 closed, 1 fully open.
  final Animation<double> open;

  final bool imposter;

  /// Called only while the disc is at least partly open, so the secret is not
  /// in the tree otherwise.
  final WidgetBuilder secretBuilder;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: AnimatedBuilder(
        animation: open,
        builder: (BuildContext context, Widget? _) {
          final double t = open.value.clamp(0.0, 1.0);
          return CustomPaint(
            painter: _DiscPainter(seat, t, t > 0 && imposter),
            child: t > 0
                ? Opacity(opacity: t, child: secretBuilder(context))
                : Align(
// Low on the disc, so the thumb stays off the words.
                    alignment: const Alignment(0, 0.72),
                    child: Container(
                      width: size * 0.25,
                      height: size * 0.25,
                      decoration: const BoxDecoration(
                        color: AppColors.chalk,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.fingerprint,
                        size: size * 0.18,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
          );
        },
      ),
    );
  }
}

class _DiscPainter extends CustomPainter {
  const _DiscPainter(this.seat, this.t, this.slipped);

  final int seat;
  final double t;
  final bool slipped;

  /// Barely darker than the disc itself.
  static const Color _ring = Color(0xFFF9CF3F);

  @override
  void paint(Canvas canvas, Size size) {
    final Offset c = size.center(Offset.zero);
    final double r = size.shortestSide / 2;
    paintToken(canvas, c, r, seat);
    if (t <= 0) return;
    paintRings(
      canvas,
      c,
      r * 0.92 * t,
      colors: const <Color>[AppColors.butter, _ring],
      count: 8,
      slip: slipped ? kSlip : 0,
    );
  }

  @override
  bool shouldRepaint(_DiscPainter old) =>
      old.seat != seat || old.t != t || old.slipped != slipped;
}
