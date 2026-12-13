import 'package:flutter/material.dart';

import 'package:better_imposter/core/theme/app_theme.dart';

/// Centres content and caps its width (480 by default) on wide screens.
///
/// Wrap a screen body in it. Backgrounds painted by the Scaffold still fill
/// the whole window.
class ResponsiveFrame extends StatelessWidget {
  const ResponsiveFrame({
    super.key,
    required this.child,
    this.maxWidth = AppSpace.maxContentWidth,
  });

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}
