import 'package:flutter/material.dart';

/// The six inks of the "Off-Centre" poster palette. Screens rarely use these
/// directly: text, panels and buttons read their colours from the current
/// [AppField], and only art uses raw inks.
class AppColors {
  AppColors._();

  /// Near-black aubergine: text on bright fields, ground of private screens.
  static const Color ink = Color(0xFF17121F);

  /// Warm white: text on dark fields, token rims, dialogs.
  static const Color chalk = Color(0xFFFBF6EC);

  static const Color cobalt = Color(0xFF2B3FD6);
  static const Color pink = Color(0xFFFF9CC8);
  static const Color tomato = Color(0xFFFF5A36);
  static const Color butter = Color(0xFFFFD64A);
  static const Color fern = Color(0xFF16A37B);

  /// Second tone of each poster ground, for rings printed tone on tone.
  static const Color cobaltDeep = Color(0xFF2536BE);
  static const Color pinkLight = Color(0xFFFFB3D5);
  static const Color tomatoLight = Color(0xFFFF7656);
  static const Color butterLight = Color(0xFFFFE27C);
  static const Color inkLight = Color(0xFF1F1929);
}

/// A colour field: one flat ground plus every colour that may sit on it.
///
/// Fields carry meaning. [hidden] is dark and means the phone is private, so
/// only the person holding it should look. Bright fields mean the screen
/// belongs to the whole table. All text pairs are at least 4.5:1, which
/// `test/unit/core/theme/app_field_test.dart` checks.
@immutable
class AppField {
  const AppField({
    required this.ground,
    required this.tone,
    required this.panel,
    required this.on,
    required this.muted,
    required this.line,
    required this.action,
    required this.onAction,
    required this.error,
    required this.brightness,
  });

  /// Background.
  final Color ground;

  /// Ground-adjacent ink for background rings. Text may sit on it.
  final Color tone;

  /// Raised surface on [ground].
  final Color panel;

  /// Primary text and icons, on [ground], [tone] or [panel].
  final Color on;

  /// Secondary text, on [ground], [tone] or [panel].
  final Color muted;

  /// Outlines of controls (3:1 on [ground]).
  final Color line;

  /// Primary button and selected state.
  final Color action;
  final Color onAction;

  final Color error;

  /// Brightness of [ground], used for the status bar.
  final Brightness brightness;

  /// Setup, settings and rules.
  static const AppField home = AppField(
    ground: AppColors.cobalt,
    tone: AppColors.cobaltDeep,
    panel: Color(0xFF2233B3),
    on: AppColors.chalk,
    muted: Color(0xFFD9DDFF),
    line: Color(0xFF97A3FF),
    action: AppColors.butter,
    onAction: AppColors.ink,
    error: Color(0xFFFFD0C4),
    brightness: Brightness.dark,
  );

  /// Private screens: reveal and voting. Also the action bar.
  static const AppField hidden = AppField(
    ground: AppColors.ink,
    tone: AppColors.inkLight,
    panel: Color(0xFF2C2538),
    on: AppColors.chalk,
    muted: Color(0xFFC7BFD3),
    line: Color(0xFF8B8199),
    action: AppColors.butter,
    onAction: AppColors.ink,
    error: Color(0xFFFFB8A6),
    brightness: Brightness.dark,
  );

  /// Discussion and the vote count.
  static const AppField talk = AppField(
    ground: AppColors.pink,
    tone: AppColors.pinkLight,
    panel: Color(0xFFFFC0DC),
    on: AppColors.ink,
    muted: Color(0xFF4A2338),
    line: Color(0xFF9C2C66),
    action: AppColors.ink,
    onAction: AppColors.chalk,
    error: Color(0xFF7A1408),
    brightness: Brightness.light,
  );

  /// The last seconds of discussion, the last chance, and an imposter win.
  static const AppField alarm = AppField(
    ground: AppColors.tomato,
    tone: AppColors.tomatoLight,
    panel: Color(0xFFFF8468),
    on: AppColors.ink,
    muted: Color(0xFF2A1210),
    line: Color(0xFF7A1D08),
    action: AppColors.ink,
    onAction: AppColors.chalk,
    error: AppColors.ink,
    brightness: Brightness.light,
  );

  /// A crew win.
  static const AppField won = AppField(
    ground: AppColors.butter,
    tone: AppColors.butterLight,
    panel: Color(0xFFFFE68F),
    on: AppColors.ink,
    muted: Color(0xFF4A3B0C),
    line: Color(0xFF7D6000),
    action: AppColors.ink,
    onAction: AppColors.chalk,
    error: Color(0xFF7A1408),
    brightness: Brightness.light,
  );

  /// Dialogs.
  static const AppField sheet = AppField(
    ground: AppColors.chalk,
    tone: AppColors.chalk,
    panel: Color(0xFFEFE6D3),
    on: AppColors.ink,
    muted: Color(0xFF55495F),
    line: Color(0xFF857A8C),
    action: AppColors.ink,
    onAction: AppColors.chalk,
    error: Color(0xFFB3260A),
    brightness: Brightness.light,
  );

  /// The field of the nearest [FieldScope], or [home].
  static AppField of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<FieldScope>()?.field ?? home;
}

/// Hands an [AppField] to the widgets below it.
class FieldScope extends InheritedWidget {
  const FieldScope({super.key, required this.field, required super.child});

  final AppField field;

  @override
  bool updateShouldNotify(FieldScope oldWidget) => field != oldWidget.field;
}
