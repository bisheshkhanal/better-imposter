import 'package:flutter/material.dart';

/// Spacing on an 8pt grid.
class AppSpace {
  AppSpace._();

  static const double x1 = 4;
  static const double x2 = 8;
  static const double x3 = 12;
  static const double x4 = 16;
  static const double x5 = 20;
  static const double x6 = 24;
  static const double x8 = 32;
  static const double x10 = 40;
  static const double x12 = 48;

  /// Horizontal padding for every screen.
  static const double screen = 20;

  /// Max content width on web and tablet.
  static const double maxContentWidth = 480;
}

/// Corner radii. Square and sober, no pills.
class AppRadii {
  AppRadii._();

  /// Cards, buttons, inputs.
  static const double card = 4;

  /// Chips.
  static const double chip = 2;

  static const BorderRadius cardBorder =
      BorderRadius.all(Radius.circular(card));
  static const BorderRadius chipBorder =
      BorderRadius.all(Radius.circular(chip));
}

/// Motion durations and curves. Honour reduced motion via
/// [AppMotion.reduced] before animating.
class AppDurations {
  AppDurations._();

  static const Duration page = Duration(milliseconds: 220);
  static const Duration redactionLift = Duration(milliseconds: 160);
  static const Duration stamp = Duration(milliseconds: 200);
  static const Duration select = Duration(milliseconds: 120);
}

/// Motion helpers.
class AppMotion {
  AppMotion._();

  static const Curve page = Curves.easeOutCubic;
  static const Curve stamp = Curves.easeOutBack;
  static const Curve lift = Curves.easeOutCubic;

  /// True when the platform asks for reduced motion.
  static bool reduced(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  /// [d] unless motion is reduced, then [Duration.zero].
  static Duration of(BuildContext context, Duration d) =>
      reduced(context) ? Duration.zero : d;
}
