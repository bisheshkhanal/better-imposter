import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_metrics.dart';
import 'app_text.dart';

export 'app_colors.dart';
export 'app_metrics.dart';
export 'app_text.dart';

/// Page transition: a short fade with a slight upward settle.
/// Jumps straight to the end state when reduced motion is on.
class SettlePageTransitionsBuilder extends PageTransitionsBuilder {
  const SettlePageTransitionsBuilder();

  @override
  Duration get transitionDuration => AppDurations.page;

  @override
  Duration get reverseTransitionDuration => AppDurations.page;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (AppMotion.reduced(context)) return child;
    final curved = CurvedAnimation(
      parent: animation,
      curve: AppMotion.page,
      reverseCurve: Curves.easeInCubic,
    );
    return FadeTransition(
      opacity: curved,
      child: AnimatedBuilder(
        animation: curved,
        builder: (BuildContext context, Widget? child) => Transform.translate(
          offset: Offset(0, 16 * (1 - curved.value)),
          child: child,
        ),
        child: child,
      ),
    );
  }
}

/// The "Off-Centre" theme: flat poster colour, patterned discs, and rings that
/// slip out of line for the imposter.
class AppTheme {
  AppTheme._();

  /// App-wide theme, built on [AppField.home]. Screens on another field wrap
  /// themselves in `FieldScaffold`, which applies [forField].
  static final ThemeData offCentre = forField(AppField.home);

  static ThemeData forField(AppField f) {
    final ColorScheme scheme = ColorScheme(
      brightness: f.brightness,
      primary: f.action,
      onPrimary: f.onAction,
      secondary: f.action,
      onSecondary: f.onAction,
      error: f.error,
      onError: f.ground,
      surface: f.ground,
      onSurface: f.on,
      onSurfaceVariant: f.muted,
      outline: f.line,
      outlineVariant: f.line,
      surfaceTint: Colors.transparent,
    );

    OutlineInputBorder inputBorder(Color c, double w) => OutlineInputBorder(
          borderRadius: AppRadii.control,
          borderSide: BorderSide(color: c, width: w),
        );

    const OutlinedBorder round =
        RoundedRectangleBorder(borderRadius: AppRadii.button);
    const EdgeInsets buttonPadding =
        EdgeInsets.symmetric(horizontal: 24, vertical: 14);
    const Size buttonSize = Size(64, 58);
    final Color disabledFill = Color.lerp(f.ground, f.on, 0.16)!;

    return ThemeData(
      useMaterial3: true,
      brightness: f.brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: f.ground,
      canvasColor: f.ground,
      fontFamily: AppText.bodyFamily,
      textTheme: AppText.textTheme.apply(bodyColor: f.on, displayColor: f.on),
      splashFactory: NoSplash.splashFactory,
      highlightColor: f.on.withValues(alpha: 0.08),
      hoverColor: f.on.withValues(alpha: 0.06),
      focusColor: f.on.withValues(alpha: 0.18),
      pageTransitionsTheme: PageTransitionsTheme(
        builders: <TargetPlatform, PageTransitionsBuilder>{
          for (final TargetPlatform p in TargetPlatform.values)
            p: const SettlePageTransitionsBuilder(),
        },
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: f.ground,
        foregroundColor: f.on,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: AppText.title24.copyWith(color: f.on),
        iconTheme: IconThemeData(color: f.on),
        actionsIconTheme: IconThemeData(color: f.on),
      ),
      iconTheme: IconThemeData(color: f.on),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: f.on,
          disabledForegroundColor: f.on.withValues(alpha: 0.35),
          minimumSize: const Size.square(AppSpace.tap),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: f.panel,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        labelStyle: AppText.body17.copyWith(color: f.muted),
        floatingLabelStyle: AppText.strong15.copyWith(color: f.on),
        hintStyle: AppText.body17.copyWith(color: f.muted),
        helperStyle: AppText.body15.copyWith(color: f.muted),
        helperMaxLines: 3,
        errorStyle: AppText.body15.copyWith(color: f.error),
        border: inputBorder(f.line, 1.5),
        enabledBorder: inputBorder(f.line, 1.5),
        focusedBorder: inputBorder(f.on, 2.5),
        errorBorder: inputBorder(f.error, 1.5),
        focusedErrorBorder: inputBorder(f.error, 2.5),
        disabledBorder: inputBorder(f.line, 1.5),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: f.on,
        selectionColor: f.action.withValues(alpha: 0.35),
        selectionHandleColor: f.action,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          elevation: 0,
          backgroundColor: f.action,
          foregroundColor: f.onAction,
          disabledBackgroundColor: disabledFill,
          disabledForegroundColor: f.on.withValues(alpha: 0.75),
          padding: buttonPadding,
          minimumSize: buttonSize,
          shape: round,
          textStyle: AppText.button,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: f.on,
          disabledForegroundColor: f.on.withValues(alpha: 0.6),
          side: BorderSide(color: f.on, width: 2),
          padding: buttonPadding,
          minimumSize: buttonSize,
          shape: round,
          textStyle: AppText.button,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: f.on,
          disabledForegroundColor: f.on.withValues(alpha: 0.5),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          minimumSize: const Size(AppSpace.tap, AppSpace.tap),
          shape: round,
          textStyle: AppText.strong17,
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith<Color>(
          (states) => states.contains(WidgetState.selected) ? f.onAction : f.on,
        ),
        trackColor: WidgetStateProperty.resolveWith<Color>(
          (states) =>
              states.contains(WidgetState.selected) ? f.action : f.ground,
        ),
        trackOutlineColor: WidgetStateProperty.resolveWith<Color>(
          (states) => states.contains(WidgetState.selected) ? f.action : f.line,
        ),
        thumbIcon: WidgetStateProperty.resolveWith<Icon?>(
          (states) => states.contains(WidgetState.selected)
              ? Icon(Icons.check, color: f.action)
              : null,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.chalk,
        contentTextStyle: AppText.body17.copyWith(color: AppColors.ink),
        actionTextColor: AppField.sheet.error,
        elevation: 0,
        shape: const RoundedRectangleBorder(borderRadius: AppRadii.panel),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.chalk,
        surfaceTintColor: Colors.transparent,
        barrierColor: AppColors.ink.withValues(alpha: 0.7),
        elevation: 0,
        shape: const RoundedRectangleBorder(borderRadius: AppRadii.panel),
        titleTextStyle: AppText.title24.copyWith(color: AppColors.ink),
        contentTextStyle: AppText.body17.copyWith(color: AppField.sheet.muted),
      ),
      dividerTheme: DividerThemeData(
        color: f.on.withValues(alpha: 0.18),
        thickness: 1.5,
        space: 1.5,
      ),
      tooltipTheme: TooltipThemeData(
        decoration: const BoxDecoration(
          color: AppColors.chalk,
          borderRadius: AppRadii.control,
        ),
        textStyle: AppText.body15.copyWith(color: AppColors.ink),
      ),
    );
  }
}
