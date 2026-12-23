import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:better_imposter/core/theme/app_theme.dart';

/// A [Scaffold] on one colour field.
///
/// Sets the ground, the theme, the status bar and the [AppField] every shared
/// widget below reads. [backdrop] is painted behind [child], edge to edge.
class FieldScaffold extends StatelessWidget {
  const FieldScaffold({
    super.key,
    required this.field,
    required this.child,
    this.backdrop,
    this.appBar,
  });

  final AppField field;
  final Widget child;
  final Widget? backdrop;
  final PreferredSizeWidget? appBar;

  @override
  Widget build(BuildContext context) {
    final bool dark = field.brightness == Brightness.dark;
    return FieldTheme(
      field: field,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
        child: Scaffold(
          backgroundColor: field.ground,
          appBar: appBar,
          body: AnimatedContainer(
            duration: AppMotion.of(context, AppDurations.field),
            color: field.ground,
            child: backdrop == null
                ? child
                : Stack(
                    fit: StackFit.expand,
                    children: <Widget>[
                      ExcludeSemantics(child: backdrop!),
                      child,
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

/// Applies an [AppField] to a subtree: theme, default text colour and scope.
class FieldTheme extends StatelessWidget {
  const FieldTheme({super.key, required this.field, required this.child});

  final AppField field;
  final Widget child;

  static final Map<AppField, ThemeData> _themes = <AppField, ThemeData>{};

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: _themes[field] ??= AppTheme.forField(field),
      child: FieldScope(
        field: field,
        child: DefaultTextStyle.merge(
          style: AppText.body17.copyWith(color: field.on),
          child: child,
        ),
      ),
    );
  }
}
