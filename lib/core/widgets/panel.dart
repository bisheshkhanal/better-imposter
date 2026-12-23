import 'package:flutter/material.dart';

import 'package:better_imposter/core/theme/app_theme.dart';

/// A raised surface on the current field.
class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpace.x4),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppField.of(context).panel,
      borderRadius: AppRadii.panel,
      clipBehavior: Clip.antiAlias,
      child: Padding(padding: padding, child: child),
    );
  }
}
