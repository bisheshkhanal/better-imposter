import 'package:flutter/material.dart';

/// Type tokens. None of them set a colour: text inherits it from the field.
///
/// Bowlby One is wood-type poster lettering, heavy enough to read across a
/// table. Its lower case clogs up at small sizes, so call sites set it in
/// capitals. Atkinson Hyperlegible was drawn for low-vision readers, which is
/// what everybody is in a dim room.
class AppText {
  AppText._();

  static const String displayFamily = 'BowlbyOne';
  static const String bodyFamily = 'AtkinsonHyperlegible';

  static const TextStyle display = TextStyle(
    fontFamily: displayFamily,
    fontFamilyFallback: <String>[bodyFamily],
    fontWeight: FontWeight.w400,
    fontSize: 64,
    height: 1,
    letterSpacing: 0,
  );
  static final TextStyle display48 = display.copyWith(fontSize: 48);
  static final TextStyle display34 =
      display.copyWith(fontSize: 34, height: 1.08);
  static final TextStyle title24 = display.copyWith(fontSize: 24, height: 1.15);
  static final TextStyle title18 = display.copyWith(fontSize: 18, height: 1.2);

  static const TextStyle body17 = TextStyle(
    fontFamily: bodyFamily,
    fontWeight: FontWeight.w400,
    fontSize: 17,
    height: 1.4,
  );
  static final TextStyle body15 = body17.copyWith(fontSize: 15);
  static final TextStyle strong17 =
      body17.copyWith(fontWeight: FontWeight.w700, height: 1.25);
  static final TextStyle strong15 = strong17.copyWith(fontSize: 15);

  /// Buttons use the display face so the action reads first.
  static final TextStyle button =
      display.copyWith(fontSize: 18, height: 1.2, letterSpacing: 0.2);

  /// Text theme mapped onto Material roles so unstyled widgets look right.
  static TextTheme get textTheme => TextTheme(
        displayLarge: display,
        displayMedium: display48,
        displaySmall: display34,
        headlineLarge: title24,
        headlineMedium: title24,
        headlineSmall: title18,
        titleLarge: title18,
        titleMedium: strong17,
        titleSmall: strong15,
        bodyLarge: body17,
        bodyMedium: body15,
        bodySmall: body15,
        labelLarge: button,
        labelMedium: strong15,
        labelSmall: strong15,
      );
}
