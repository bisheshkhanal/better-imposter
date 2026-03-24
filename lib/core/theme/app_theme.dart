// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Defines the global visual theme for BetterImposter.
///
/// "Neon Syndicate" Aesthetic:
/// A dark, suspenseful, cyberpunk-inspired theme optimized for tension.
/// Uses deep void backgrounds, aggressive neon accents, and sharp geometry
/// to evoke a feeling of deception and high-stakes hacking.
class AppTheme {
  AppTheme._();

  // ── Brand Colors ──────────────────────────────────────────────
  static const Color _background = Color(0xFF09090B);
  static const Color _surface = Color(0xFF18181B);
  static const Color _primary = Color(0xFF00F0FF); // Neon Cyan
  static const Color _error = Color(0xFFFF003C); // Neon Crimson
  static const Color _secondary = Color(0xFFB026FF); // Deep Purple
  static const Color _outline = Color(0xFF27272A);

  static ThemeData get dark {
    final colorScheme = const ColorScheme.dark(
      primary: _primary,
      onPrimary: _background,
      secondary: _secondary,
      onSecondary: Colors.white,
      surface: _surface,
      onSurface: Colors.white,
      error: _error,
      onError: Colors.white,
      background: _background,
      onBackground: Colors.white,
      outline: _outline,
    );

    final baseTextTheme = Typography.material2021().white;

    final textTheme = baseTextTheme.copyWith(
      displayLarge: GoogleFonts.rajdhani(
          fontSize: 40,
          fontWeight: FontWeight.w700,
          letterSpacing: 2.0,
          height: 1.2,
          color: Colors.white),
      displayMedium: GoogleFonts.rajdhani(
          fontSize: 32,
          fontWeight: FontWeight.w600,
          letterSpacing: 1.5,
          height: 1.2,
          color: Colors.white),
      headlineLarge: GoogleFonts.rajdhani(
          fontSize: 28,
          fontWeight: FontWeight.w600,
          letterSpacing: 1.2,
          height: 1.3,
          color: Colors.white),
      headlineMedium: GoogleFonts.rajdhani(
          fontSize: 24,
          fontWeight: FontWeight.w600,
          letterSpacing: 1.0,
          height: 1.3,
          color: Colors.white),
      titleLarge: GoogleFonts.spaceGrotesk(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.5,
          height: 1.4,
          color: Colors.white),
      titleMedium: GoogleFonts.spaceGrotesk(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.5,
          height: 1.4,
          color: Colors.white),
      bodyLarge: GoogleFonts.spaceGrotesk(
          fontSize: 16,
          fontWeight: FontWeight.w400,
          height: 1.5,
          color: Colors.white70),
      bodyMedium: GoogleFonts.spaceGrotesk(
          fontSize: 14,
          fontWeight: FontWeight.w400,
          height: 1.5,
          color: Colors.white70),
      labelLarge: GoogleFonts.spaceGrotesk(
          fontSize: 16, fontWeight: FontWeight.w700, letterSpacing: 1.5),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: _background,
      textTheme: textTheme,

      // ── Input Decoration (TextFields) ────────────────────────
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: _surface,
        labelStyle:
            textTheme.bodyMedium?.copyWith(color: _primary.withOpacity(0.7)),
        hintStyle: textTheme.bodyMedium?.copyWith(color: Colors.white38),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(4), // Sharp corners
          borderSide: const BorderSide(color: _outline, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(4),
          borderSide: const BorderSide(color: _outline, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(4),
          borderSide:
              const BorderSide(color: _primary, width: 2), // Neon glow effect
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(4),
          borderSide: const BorderSide(color: _error, width: 2),
        ),
      ),

      // ── Card ─────────────────────────────────────────────────
      cardTheme: CardThemeData(
        elevation: 8,
        shadowColor: _primary.withOpacity(0.2),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(color: _outline.withOpacity(0.5)),
        ),
        color: _surface,
        margin: EdgeInsets.zero,
      ),

      // ── Elevated Button ──────────────────────────────────────
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          elevation: 8,
          shadowColor: _primary.withOpacity(0.5),
          backgroundColor: _primary,
          foregroundColor: _background,
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 18),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(4), // Sharp, aggressive corners
          ),
          textStyle: textTheme.labelLarge,
        ).copyWith(
          overlayColor: WidgetStateProperty.resolveWith<Color?>(
              (Set<WidgetState> states) {
            if (states.contains(WidgetState.pressed)) {
              return Colors.white.withOpacity(0.2);
            }
            return null;
          }),
        ),
      ),

      // ── Text Button ──────────────────────────────────────────
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: _primary,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
          textStyle: textTheme.labelLarge,
        ),
      ),

      // ── AppBar ───────────────────────────────────────────────
      appBarTheme: AppBarTheme(
        backgroundColor: _background,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          color: _primary,
          letterSpacing: 2.0,
          shadows: [Shadow(color: _primary.withOpacity(0.5), blurRadius: 8)],
        ),
        iconTheme: const IconThemeData(color: _primary),
      ),

      // ── Switch ───────────────────────────────────────────────
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith<Color>((states) {
          if (states.contains(WidgetState.selected)) return _background;
          return Colors.white54;
        }),
        trackColor: WidgetStateProperty.resolveWith<Color>((states) {
          if (states.contains(WidgetState.selected)) return _primary;
          return _surface;
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith<Color>((states) {
          if (states.contains(WidgetState.selected)) return _primary;
          return _outline;
        }),
      ),
    );
  }
}
