import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:better_imposter/core/theme/app_theme.dart';

/// A cream document card, the only light surface in the app.
///
/// Use for the secret-word dossier, verdict and ledger. Hero cards pass a
/// [rotation] of about -1.5 degrees. [tab] adds a small mono label tab that
/// sits on the top edge.
class PaperCard extends StatelessWidget {
  const PaperCard({
    super.key,
    required this.child,
    this.rotation = 0,
    this.padding = const EdgeInsets.all(AppSpace.x6),
    this.tab,
  });

  /// Card content. Default text colour on paper is [AppColors.paperInk].
  final Widget child;

  /// Tilt in degrees. Negative tilts counter-clockwise.
  final double rotation;

  final EdgeInsetsGeometry padding;

  /// Optional tab label, e.g. `EYES ONLY`. Rendered uppercase.
  final String? tab;

  @override
  Widget build(BuildContext context) {
    final card = DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.paper,
        borderRadius: AppRadii.cardBorder,
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Color(0x66000000),
            blurRadius: 24,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Padding(
        padding: padding,
        child: DefaultTextStyle.merge(
          style: const TextStyle(color: AppColors.paperInk),
          child: child,
        ),
      ),
    );

    final content = tab == null
        ? card
        : Stack(
            clipBehavior: Clip.none,
            children: <Widget>[
              card,
              Positioned(
                left: AppSpace.x4,
                top: -22,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: AppSpace.x3, vertical: 5),
                  decoration: const BoxDecoration(
                    color: AppColors.paper,
                    borderRadius: BorderRadius.vertical(
                        top: Radius.circular(AppRadii.card)),
                  ),
                  child: Text(
                    tab!.toUpperCase(),
                    style: AppText.label11.copyWith(
                      color: AppColors.paperInk,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          );

    if (rotation == 0) return content;
    return Transform.rotate(angle: rotation * math.pi / 180, child: content);
  }
}
