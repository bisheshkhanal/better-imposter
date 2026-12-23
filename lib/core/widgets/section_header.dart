import 'package:flutter/material.dart';

import 'package:better_imposter/core/theme/app_theme.dart';

/// Section title with an optional note on the right.
class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.note});

  final String title;

  /// Quiet text such as `5 of 10`.
  final String? note;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      // The note drops under the title when they do not fit side by side.
      child: SizedBox(
        width: double.infinity,
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.end,
          spacing: 12,
          children: <Widget>[
            Text(title.toUpperCase(), style: AppText.title24),
            if (note != null)
              Text(
                note!,
                style: AppText.body15.copyWith(
                  color: AppField.of(context).muted,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
