import 'package:flutter/material.dart';

import 'package:better_imposter/core/theme/app_theme.dart';

/// Tabular mono readout such as `3/10`, `S-01` or `02:45`.
///
/// Use [MonoCounter.pair] for current/total and [MonoCounter.new] for any
/// preformatted text. Digits are tabular so the width does not jitter.
class MonoCounter extends StatelessWidget {
  const MonoCounter(
    this.text, {
    super.key,
    this.size = 12,
    this.color = AppColors.fog,
    this.weight = FontWeight.w500,
  });

  /// `current/total`, optionally zero padded to [pad] digits.
  MonoCounter.pair(
    int current,
    int total, {
    super.key,
    int pad = 1,
    this.size = 12,
    this.color = AppColors.fog,
    this.weight = FontWeight.w500,
  }) : text = '${current.toString().padLeft(pad, '0')}/'
            '${total.toString().padLeft(pad, '0')}';

  final String text;
  final double size;
  final Color color;
  final FontWeight weight;

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: AppText.label12
          .copyWith(fontSize: size, color: color, fontWeight: weight),
    );
  }
}
