import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Case File type tokens.
///
/// Display (BarlowCondensed 900, call sites uppercase the text), body
/// (Barlow) and label (IBMPlexMono, uppercase, wide tracking).
class AppText {
  AppText._();

  static const String displayFamily = 'BarlowCondensed';
  static const String bodyFamily = 'Barlow';
  static const String monoFamily = 'IBMPlexMono';

  static const TextStyle display72 = TextStyle(
    fontFamily: displayFamily,
    fontWeight: FontWeight.w900,
    fontSize: 72,
    height: 1.0,
    letterSpacing: -0.5,
    color: AppColors.bone,
  );
  static final TextStyle display56 = display72.copyWith(fontSize: 56);
  static final TextStyle display40 = display72.copyWith(fontSize: 40);
  static final TextStyle display32 =
      display72.copyWith(fontSize: 32, height: 1.05, letterSpacing: -0.25);

  /// 22px condensed title.
  static const TextStyle title22 = TextStyle(
    fontFamily: displayFamily,
    fontWeight: FontWeight.w800,
    fontSize: 22,
    height: 1.1,
    letterSpacing: 0,
    color: AppColors.bone,
  );

  static const TextStyle body16 = TextStyle(
    fontFamily: bodyFamily,
    fontWeight: FontWeight.w400,
    fontSize: 16,
    height: 1.45,
    color: AppColors.bone,
  );
  static final TextStyle body14 = body16.copyWith(fontSize: 14);

  /// Buttons: Barlow 600, uppercase at call site, tracking 1.2.
  static const TextStyle button = TextStyle(
    fontFamily: bodyFamily,
    fontWeight: FontWeight.w600,
    fontSize: 16,
    height: 1.2,
    letterSpacing: 1.2,
    color: AppColors.bone,
  );

  /// Mono data label, 12px. Uppercase at call site.
  static const TextStyle label12 = TextStyle(
    fontFamily: monoFamily,
    fontWeight: FontWeight.w500,
    fontSize: 12,
    height: 1.3,
    letterSpacing: 1.5,
    color: AppColors.fog,
    fontFeatures: <FontFeature>[FontFeature.tabularFigures()],
  );
  static final TextStyle label11 = label12.copyWith(fontSize: 11);
  static final TextStyle label13 = label12.copyWith(fontSize: 13);

  /// Mono digits for timers and counters.
  static const TextStyle monoDigits = TextStyle(
    fontFamily: monoFamily,
    fontWeight: FontWeight.w600,
    fontSize: 56,
    height: 1.0,
    letterSpacing: 0,
    color: AppColors.bone,
    fontFeatures: <FontFeature>[FontFeature.tabularFigures()],
  );

  /// Text theme mapped onto Material roles so unstyled widgets look right.
  static TextTheme get textTheme => TextTheme(
        displayLarge: display72,
        displayMedium: display56,
        displaySmall: display40,
        headlineLarge: display32,
        headlineMedium: title22.copyWith(fontSize: 28),
        headlineSmall: title22,
        titleLarge: title22,
        titleMedium: body16.copyWith(fontWeight: FontWeight.w600),
        titleSmall: body14.copyWith(fontWeight: FontWeight.w600),
        bodyLarge: body16,
        bodyMedium: body14,
        bodySmall: body14.copyWith(fontSize: 12, color: AppColors.fog),
        labelLarge: button,
        labelMedium: label12,
        labelSmall: label11,
      );
}
