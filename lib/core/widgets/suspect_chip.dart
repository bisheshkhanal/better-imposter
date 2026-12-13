import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:better_imposter/core/theme/app_theme.dart';

/// Square-cornered mono chip for files, timer presets and turn-order strips.
///
/// Unselected: hairline border, fog text. Selected: signalDim fill, signal
/// border, bone text. Taps fire a selection haptic. Minimum height 44.
class SuspectChip extends StatelessWidget {
  const SuspectChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.leading,
    this.highlight,
  });

  /// Chip text. Rendered uppercase.
  final String label;
  final bool selected;

  /// Null disables the chip.
  final VoidCallback? onTap;

  /// Small widget before the label (e.g. an emoji or index).
  final Widget? leading;

  /// Override for the selected accent, e.g. [AppColors.amber].
  final Color? highlight;

  @override
  Widget build(BuildContext context) {
    final accent = highlight ?? AppColors.signal;
    final fill = selected
        ? (highlight == null
            ? AppColors.signalDim
            : accent.withValues(alpha: 0.16))
        : Colors.transparent;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap == null
            ? null
            : () {
                HapticFeedback.selectionClick();
                onTap!();
              },
        child: AnimatedContainer(
          duration: AppMotion.of(context, AppDurations.select),
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: fill,
            borderRadius: AppRadii.chipBorder,
            border: Border.all(
              color: selected ? accent : AppColors.line,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              if (leading != null) ...<Widget>[
                leading!,
                const SizedBox(width: AppSpace.x2),
              ],
              Flexible(
                child: Text(
                  label.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.label12.copyWith(
                    color: selected ? AppColors.bone : AppColors.fog,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
