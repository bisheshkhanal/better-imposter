import 'package:flutter/material.dart';

/// Case File colour tokens. Screens read colours from here; never inline hex.
///
/// One loud colour ([signal]). Everything else is ink, paper and hairlines.
class AppColors {
  AppColors._();

  /// App background.
  static const Color ink = Color(0xFF0E0D0B);

  /// Raised surface: sections, list rows, sheets.
  static const Color ink2 = Color(0xFF191714);

  /// Pressed or selected-on-dark surface.
  static const Color ink3 = Color(0xFF24211D);

  /// Hairline borders and dividers on ink.
  static const Color line = Color(0xFF34302A);

  /// Primary text on ink.
  static const Color bone = Color(0xFFEDE6D8);

  /// Secondary text on ink.
  static const Color fog = Color(0xFF9A9183);

  /// Document cards.
  static const Color paper = Color(0xFFF2EADB);

  /// Rules on paper.
  static const Color paperLine = Color(0xFFD9CFBC);

  /// Text on paper.
  static const Color paperInk = Color(0xFF1B1813);

  /// Redaction bars on paper (same as [ink]).
  static const Color redaction = ink;

  /// Stamp red: primary CTA, imposter, danger, selected accent.
  static const Color signal = Color(0xFFE5322D);

  /// Red tint surface (selected chip background on ink).
  static const Color signalDim = Color(0xFF3A1614);

  /// Attention: timer under 30s, tie notices.
  static const Color amber = Color(0xFFE9B949);

  /// Crew win.
  static const Color mint = Color(0xFF8CC7B0);

  /// Mint darkened to stay legible as ink on [paper].
  static const Color mintOnPaper = Color(0xFF2F6F5A);

  /// Text colour for content sitting on [signal].
  static const Color onSignal = Color(0xFFFFF6EA);
}
