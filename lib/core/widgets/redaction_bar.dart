import 'package:flutter/material.dart';

import 'package:better_imposter/core/theme/app_theme.dart';

/// A solid black redaction bar.
///
/// When [lifted] flips to true the bar slides off to the right (160ms) and
/// slides back when it flips to false. Reduced motion jumps to the end state.
/// The bar clips itself, so the secret underneath is only visible once the
/// bar has left its bounds. Pass [lifted] false for a static bar.
class RedactionBar extends StatelessWidget {
  const RedactionBar({
    super.key,
    this.lifted = false,
    this.height = 24,
    this.width,
    this.color = AppColors.redaction,
    this.child,
  });

  final bool lifted;
  final double height;

  /// Fixed width, or null to fill the available width.
  final double? width;
  final Color color;

  /// Optional content on the bar, e.g. a mono hint such as `HOLD`.
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final bar = SizedBox(
      width: width,
      height: height,
      child: ColoredBox(color: color, child: Center(child: child)),
    );
    return ClipRect(
      child: AnimatedSlide(
        offset: lifted ? const Offset(1.05, 0) : Offset.zero,
        duration: AppMotion.of(context, AppDurations.redactionLift),
        curve: AppMotion.lift,
        child: bar,
      ),
    );
  }
}
