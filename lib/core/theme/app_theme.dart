import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_metrics.dart';
import 'app_text.dart';

export 'app_colors.dart';
export 'app_metrics.dart';
export 'app_text.dart';

/// Page transition: fade plus a 16px upward slide, 220ms, easeOutCubic.
/// Jumps straight to the end state when reduced motion is on.
class CaseFilePageTransitionsBuilder extends PageTransitionsBuilder {
  const CaseFilePageTransitionsBuilder();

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

/// The "Case File" theme: dark ink scaffold, bone text, paper cards, one red.
class AppTheme {
  AppTheme._();

  static const ColorScheme colorScheme = ColorScheme.dark(
    primary: AppColors.signal,
    onPrimary: AppColors.onSignal,
    primaryContainer: AppColors.signalDim,
    onPrimaryContainer: AppColors.bone,
    secondary: AppColors.amber,
    onSecondary: AppColors.ink,
    secondaryContainer: AppColors.ink3,
    onSecondaryContainer: AppColors.bone,
    tertiary: AppColors.mint,
    onTertiary: AppColors.ink,
    tertiaryContainer: AppColors.ink3,
    onTertiaryContainer: AppColors.mint,
    error: AppColors.signal,
    onError: AppColors.onSignal,
    errorContainer: AppColors.signalDim,
    onErrorContainer: AppColors.bone,
    surface: AppColors.ink,
    onSurface: AppColors.bone,
    onSurfaceVariant: AppColors.fog,
    surfaceDim: AppColors.ink,
    surfaceBright: AppColors.ink3,
    surfaceContainerLowest: AppColors.ink,
    surfaceContainerLow: AppColors.ink2,
    surfaceContainer: AppColors.ink2,
    surfaceContainerHigh: AppColors.ink2,
    surfaceContainerHighest: AppColors.ink3,
    outline: AppColors.line,
    outlineVariant: AppColors.line,
    scrim: Colors.black,
    inverseSurface: AppColors.bone,
    onInverseSurface: AppColors.ink,
    inversePrimary: AppColors.signal,
    surfaceTint: Colors.transparent,
  );

  /// The one and only app theme.
  static ThemeData get caseFile {
    final textTheme = AppText.textTheme;
    const hairline = BorderSide(color: AppColors.line);
    const cardShape = RoundedRectangleBorder(
      borderRadius: AppRadii.cardBorder,
      side: hairline,
    );

    OutlineInputBorder inputBorder(Color c, [double w = 1]) =>
        OutlineInputBorder(
          borderRadius: AppRadii.cardBorder,
          borderSide: BorderSide(color: c, width: w),
        );

    const buttonPadding = EdgeInsets.symmetric(horizontal: 24, vertical: 16);

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.ink,
      canvasColor: AppColors.ink,
      fontFamily: AppText.bodyFamily,
      textTheme: textTheme,
      splashFactory: NoSplash.splashFactory,
      highlightColor: AppColors.ink3.withValues(alpha: 0.5),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: <TargetPlatform, PageTransitionsBuilder>{
          TargetPlatform.android: CaseFilePageTransitionsBuilder(),
          TargetPlatform.iOS: CaseFilePageTransitionsBuilder(),
          TargetPlatform.macOS: CaseFilePageTransitionsBuilder(),
          TargetPlatform.windows: CaseFilePageTransitionsBuilder(),
          TargetPlatform.linux: CaseFilePageTransitionsBuilder(),
          TargetPlatform.fuchsia: CaseFilePageTransitionsBuilder(),
        },
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.ink,
        foregroundColor: AppColors.bone,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: AppText.label12,
        iconTheme: const IconThemeData(color: AppColors.bone),
        actionsIconTheme: const IconThemeData(color: AppColors.bone),
      ),
      iconTheme: const IconThemeData(color: AppColors.bone),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: AppColors.bone,
          disabledForegroundColor: AppColors.line,
          shape:
              const RoundedRectangleBorder(borderRadius: AppRadii.cardBorder),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.ink2,
        isDense: false,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        labelStyle: AppText.body14.copyWith(color: AppColors.fog),
        floatingLabelStyle: AppText.label12,
        hintStyle: AppText.body16.copyWith(color: AppColors.fog),
        helperStyle: AppText.label11,
        errorStyle: AppText.body14.copyWith(color: AppColors.signal),
        border: inputBorder(AppColors.line),
        enabledBorder: inputBorder(AppColors.line),
        focusedBorder: inputBorder(AppColors.bone),
        errorBorder: inputBorder(AppColors.signal),
        focusedErrorBorder: inputBorder(AppColors.signal, 1.5),
        disabledBorder: inputBorder(AppColors.line),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: AppColors.signal,
        selectionColor: AppColors.signal.withValues(alpha: 0.35),
        selectionHandleColor: AppColors.signal,
      ),
      cardTheme: const CardThemeData(
        elevation: 0,
        color: AppColors.ink2,
        surfaceTintColor: Colors.transparent,
        shape: cardShape,
        margin: EdgeInsets.zero,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          elevation: 0,
          backgroundColor: AppColors.signal,
          foregroundColor: AppColors.onSignal,
          disabledBackgroundColor: AppColors.ink3,
          disabledForegroundColor: AppColors.fog,
          padding: buttonPadding,
          minimumSize: const Size(0, 52),
          shape:
              const RoundedRectangleBorder(borderRadius: AppRadii.cardBorder),
          textStyle: AppText.button,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          elevation: 0,
          backgroundColor: AppColors.signal,
          foregroundColor: AppColors.onSignal,
          disabledBackgroundColor: AppColors.ink3,
          disabledForegroundColor: AppColors.fog,
          padding: buttonPadding,
          minimumSize: const Size(0, 52),
          shape:
              const RoundedRectangleBorder(borderRadius: AppRadii.cardBorder),
          textStyle: AppText.button,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.bone,
          disabledForegroundColor: AppColors.fog,
          side: hairline,
          padding: buttonPadding,
          minimumSize: const Size(0, 52),
          shape:
              const RoundedRectangleBorder(borderRadius: AppRadii.cardBorder),
          textStyle: AppText.button,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.bone,
          disabledForegroundColor: AppColors.line,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          minimumSize: const Size(0, 44),
          shape:
              const RoundedRectangleBorder(borderRadius: AppRadii.cardBorder),
          textStyle: AppText.button.copyWith(fontSize: 14),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith<Color>((states) {
          if (states.contains(WidgetState.selected)) return AppColors.onSignal;
          return AppColors.fog;
        }),
        trackColor: WidgetStateProperty.resolveWith<Color>((states) {
          if (states.contains(WidgetState.selected)) return AppColors.signal;
          return AppColors.ink;
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith<Color>((states) {
          if (states.contains(WidgetState.selected)) return AppColors.signal;
          return AppColors.line;
        }),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith<Color>((states) =>
            states.contains(WidgetState.selected)
                ? AppColors.signal
                : Colors.transparent),
        checkColor: const WidgetStatePropertyAll<Color>(AppColors.onSignal),
        side: const BorderSide(color: AppColors.fog, width: 1.5),
        shape: const RoundedRectangleBorder(borderRadius: AppRadii.chipBorder),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.ink,
        selectedColor: AppColors.signalDim,
        disabledColor: AppColors.ink2,
        labelStyle: AppText.label12.copyWith(color: AppColors.fog),
        secondaryLabelStyle: AppText.label12.copyWith(color: AppColors.bone),
        side: hairline,
        shape: const RoundedRectangleBorder(borderRadius: AppRadii.chipBorder),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        showCheckmark: false,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.ink3,
        contentTextStyle: AppText.body14,
        actionTextColor: AppColors.signal,
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: AppRadii.cardBorder,
          side: BorderSide(color: AppColors.signal),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.ink2,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: cardShape,
        titleTextStyle: AppText.title22,
        contentTextStyle: AppText.body16.copyWith(color: AppColors.fog),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.ink2,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: AppColors.ink2,
        elevation: 0,
        showDragHandle: false,
        shape: RoundedRectangleBorder(
          borderRadius:
              BorderRadius.vertical(top: Radius.circular(AppRadii.card)),
          side: hairline,
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.line,
        thickness: 1,
        space: 1,
      ),
      listTileTheme: ListTileThemeData(
        iconColor: AppColors.fog,
        textColor: AppColors.bone,
        tileColor: AppColors.ink2,
        titleTextStyle: AppText.body16,
        subtitleTextStyle: AppText.body14.copyWith(color: AppColors.fog),
        shape: const RoundedRectangleBorder(borderRadius: AppRadii.cardBorder),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: AppColors.ink2,
        surfaceTintColor: Colors.transparent,
        textStyle: AppText.body16,
        shape: cardShape,
      ),
      dropdownMenuTheme: const DropdownMenuThemeData(
        textStyle: AppText.body16,
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: AppColors.ink3,
          borderRadius: AppRadii.chipBorder,
          border: Border.all(color: AppColors.line),
        ),
        textStyle: AppText.label11.copyWith(color: AppColors.bone),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.signal,
        linearTrackColor: AppColors.line,
      ),
    );
  }
}
