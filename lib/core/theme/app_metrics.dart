import 'package:flutter/material.dart';

/// Spacing on a 4pt grid.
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

  /// Horizontal padding for every screen.
  static const double screen = 20;

  /// Max content width on web and tablet.
  static const double maxContentWidth = 480;

  /// Window width from which Setup splits into poster and form.
  static const double wide = 900;

  /// Smallest touch target.
  static const double tap = 48;
}

/// Corner shapes. Everything is a circle or cut from one.
class AppRadii {
  AppRadii._();

  /// Buttons: fully round at one line, still tidy when a label wraps.
  static const BorderRadius button = BorderRadius.all(Radius.circular(29));

  /// Chips, fields and rows.
  static const BorderRadius control = BorderRadius.all(Radius.circular(24));

  /// Panels and dialogs.
  static const BorderRadius panel = BorderRadius.all(Radius.circular(28));
}

/// Motion durations. Honour reduced motion through [AppMotion].
class AppDurations {
  AppDurations._();

  static const Duration page = Duration(milliseconds: 220);
  static const Duration select = Duration(milliseconds: 180);

  /// A token opening while it is held.
  static const Duration open = Duration(milliseconds: 180);

  /// The discussion field changing colour near the end of the timer.
  static const Duration field = Duration(milliseconds: 500);

  /// A token flipping over on the verdict.
  static const Duration flip = Duration(milliseconds: 900);

  /// The whole vote count, including the hold on the result.
  static const Duration tally = Duration(milliseconds: 3200);
}

/// Motion helpers.
class AppMotion {
  AppMotion._();

  static const Curve page = Curves.easeOutCubic;
  static const Curve open = Curves.easeOutCubic;
  static const Curve pop = Curves.easeOutBack;

  /// True when the platform asks for reduced motion.
  static bool reduced(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  /// [d] unless motion is reduced, then [Duration.zero].
  static Duration of(BuildContext context, Duration d) =>
      reduced(context) ? Duration.zero : d;
}
