import 'package:flutter/material.dart';

import 'package:better_imposter/core/theme/app_theme.dart';

/// A player's name as large as the space allows, never cut off.
///
/// Long names with a space go onto two lines before they shrink. The text
/// scales as a whole, so it cannot overflow at any text size.
class FitName extends StatelessWidget {
  const FitName(
    this.name, {
    super.key,
    this.textKey,
    this.height = 68,
    this.alignment = Alignment.center,
  });

  /// Shown in capitals.
  final String name;
  final Key? textKey;
  final double height;
  final Alignment alignment;

  static String _balance(String text) {
    if (text.length <= 12) return text;
    final int middle = text.length ~/ 2;
    int best = -1;
    for (int i = text.indexOf(' '); i != -1; i = text.indexOf(' ', i + 1)) {
      if (best == -1 || (i - middle).abs() < (best - middle).abs()) best = i;
    }
    return best <= 0 ? text : text.replaceRange(best, best + 1, '\n');
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: alignment,
        child: Text(
          _balance(name.toUpperCase()),
          key: textKey,
          textAlign: alignment.x < 0 ? TextAlign.left : TextAlign.center,
          style: AppText.display,
        ),
      ),
    );
  }
}
