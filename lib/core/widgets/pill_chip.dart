import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:better_imposter/core/theme/app_theme.dart';

/// Round toggle for categories and timer presets.
///
/// Selected chips are filled and swap [icon] for a check mark, so the state
/// never rests on colour alone.
class PillChip extends StatelessWidget {
  const PillChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    this.fill = false,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  /// Take the width the parent gives instead of hugging the label.
  final bool fill;

  void _tap() {
    HapticFeedback.selectionClick();
    onTap();
  }

  @override
  Widget build(BuildContext context) {
    final AppField f = AppField.of(context);
    final Color text = selected ? f.onAction : f.on;
    final IconData? glyph = selected ? Icons.check : icon;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      onTap: _tap,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: _tap,
          borderRadius: AppRadii.control,
          child: AnimatedContainer(
            duration: AppMotion.of(context, AppDurations.select),
            constraints: const BoxConstraints(minHeight: AppSpace.tap),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: selected ? f.action : f.panel,
              borderRadius: AppRadii.control,
              border: Border.all(
                color: selected ? f.action : f.line,
                width: 1.5,
              ),
            ),
            child: Row(
              mainAxisSize: fill ? MainAxisSize.max : MainAxisSize.min,
              children: <Widget>[
                if (glyph != null) ...<Widget>[
                  Icon(glyph, size: 20, color: selected ? text : f.muted),
                  const SizedBox(width: AppSpace.x2),
                ],
                Flexible(
                  child: Text(label,
                      style: AppText.strong15.copyWith(color: text)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
