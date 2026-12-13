import 'package:flutter/material.dart';

import 'package:better_imposter/core/theme/app_theme.dart';

/// Mono section header: optional index, title, right-aligned meta, hairline.
///
/// Renders like `01  SUSPECTS            5/10`. Put a small action widget in
/// [trailing] when the section needs one (e.g. a Clear text button).
class SectionLabel extends StatelessWidget {
  const SectionLabel(
    this.title, {
    super.key,
    this.index,
    this.meta,
    this.trailing,
    this.showRule = true,
  });

  /// Section title. Rendered uppercase.
  final String title;

  /// Section number such as `01`. Rendered in signal red.
  final String? index;

  /// Muted text on the right, such as `5/10` or `3 selected`.
  final String? meta;

  /// Extra widget on the far right, after [meta].
  final Widget? trailing;

  /// Draws the hairline under the row.
  final bool showRule;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              if (index != null) ...<Widget>[
                Text(index!,
                    style: AppText.label12.copyWith(color: AppColors.signal)),
                const SizedBox(width: AppSpace.x3),
              ],
              Expanded(
                child: Text(
                  title.toUpperCase(),
                  style: AppText.label12.copyWith(
                    color: AppColors.bone,
                    fontWeight: FontWeight.w600,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (meta != null)
                Text(meta!.toUpperCase(), style: AppText.label12),
              if (trailing != null) ...<Widget>[
                const SizedBox(width: AppSpace.x2),
                trailing!,
              ],
            ],
          ),
          if (showRule) ...<Widget>[
            const SizedBox(height: AppSpace.x2),
            const Divider(height: 1, thickness: 1, color: AppColors.line),
          ],
        ],
      ),
    );
  }
}
