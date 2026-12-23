import 'package:flutter/material.dart';

import 'package:better_imposter/core/art/rings.dart';
import 'package:better_imposter/core/theme/app_theme.dart';

/// BETTER IMPOSTER, where one letter does not belong: the O is the imposter
/// mark.
class Wordmark extends StatelessWidget {
  const Wordmark({super.key, this.size = 72});

  /// Font size of both lines.
  final double size;

  @override
  Widget build(BuildContext context) {
    final TextStyle style = AppText.display.copyWith(
      fontSize: size,
      height: 0.94,
      color: AppField.of(context).on,
    );
    // Slightly taller than the capitals, as a round letter should be.
    final double o = size * 0.8;
    return Semantics(
      header: true,
      label: 'Better Imposter',
      excludeSemantics: true,
      child: MediaQuery.withNoTextScaling(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text('BETTER', style: style),
            Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: <Widget>[
                Text('IMP', style: style),
                SizedBox(width: size * 0.03),
                Baseline(
                  baseline: o * 0.97,
                  baselineType: TextBaseline.alphabetic,
                  child: RingMark(size: o),
                ),
                SizedBox(width: size * 0.04),
                Text('STER', style: style),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
