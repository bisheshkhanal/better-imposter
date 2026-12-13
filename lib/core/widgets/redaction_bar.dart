import 'package:flutter/material.dart';

import 'package:better_imposter/core/theme/app_theme.dart';

/// A solid black redaction bar.
///
/// Two modes:
/// * [lifted] (default): when it flips to true the bar slides off to the
///   right (160ms) and slides back when it flips to false.
/// * [RedactionBar.driven]: the caller owns an [Animation] (0 covering, 1
///   lifted), useful when other content must follow the same timeline.
///
/// Reduced motion jumps to the end state. The bar clips itself, so whatever
/// sits under it is only visible once the bar has left its bounds.
class RedactionBar extends StatelessWidget {
  const RedactionBar({
    super.key,
    this.lifted = false,
    this.height = 24,
    this.width,
    this.color = AppColors.redaction,
    this.child,
  }) : progress = null;

  /// Bar whose position follows [progress] (0 covering, 1 fully lifted).
  const RedactionBar.driven({
    super.key,
    required Animation<double> this.progress,
    this.height = 24,
    this.width,
    this.color = AppColors.redaction,
    this.child,
  }) : lifted = false;

  final bool lifted;
  final Animation<double>? progress;
  final double height;

  /// Fixed width, or null to fill the available width.
  final double? width;
  final Color color;

  /// Optional content on the bar, e.g. a mono hint such as `HOLD TO READ`.
  final Widget? child;

  static const Offset _away = Offset(1.05, 0);

  @override
  Widget build(BuildContext context) {
    final bar = SizedBox(
      width: width,
      height: height,
      child: ColoredBox(color: color, child: Center(child: child)),
    );
    final Animation<double>? driver = progress;
    return ClipRect(
      child: driver != null
          ? SlideTransition(
              position:
                  Tween<Offset>(begin: Offset.zero, end: _away).animate(driver),
              child: bar,
            )
          : AnimatedSlide(
              offset: lifted ? _away : Offset.zero,
              duration: AppMotion.of(context, AppDurations.redactionLift),
              curve: AppMotion.lift,
              child: bar,
            ),
    );
  }
}
