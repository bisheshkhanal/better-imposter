import 'package:flutter/material.dart';

import 'package:better_imposter/core/theme/app_theme.dart';

/// Centres content and caps its width (480 by default) on wide screens.
///
/// Backgrounds painted outside it still fill the whole window.
class ResponsiveFrame extends StatelessWidget {
  const ResponsiveFrame({
    super.key,
    required this.child,
    this.maxWidth = AppSpace.maxContentWidth,
    this.shrinkWrap = false,
  });

  final Widget child;
  final double maxWidth;

  /// Take the child's height instead of filling the parent.
  final bool shrinkWrap;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      heightFactor: shrinkWrap ? 1 : null,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}
