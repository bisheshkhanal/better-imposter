import 'package:flutter/material.dart';

import 'package:better_imposter/core/theme/app_theme.dart';
import 'package:better_imposter/core/widgets/field_scaffold.dart';
import 'package:better_imposter/core/widgets/responsive_frame.dart';

/// The sticky bar under every screen with a main action. Always dark, so the
/// yellow button is in the same place and the same colour all game long.
class ActionBar extends StatelessWidget {
  const ActionBar({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final bool onDark = AppField.of(context) == AppField.hidden;
    return FieldTheme(
      field: AppField.hidden,
      child: ColoredBox(
        color: onDark ? AppField.hidden.panel : AppField.hidden.ground,
        child: SafeArea(
          top: false,
          child: ResponsiveFrame(
            shrinkWrap: true,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.screen,
                AppSpace.x3,
                AppSpace.screen,
                AppSpace.x3,
              ),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}
