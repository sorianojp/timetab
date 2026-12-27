import 'package:flutter/services.dart';
import 'package:flutter/material.dart';

import 'widgets/line_icon.dart';

const leafGreen = Color(0xFF2F6B3C);

/// The same design as Nay, Ano Ulam: file names and widgets match, so a change
/// in one app is easy to bring to the other.
///
/// Comes with the app, so it looks the same on every phone.
const appFont = 'GoogleSans';

/// The app's own colors, for light and for dark. Screens take them from the
/// theme, never as fixed colors. Green is the only accent:
/// - primary: the main button, what is chosen, and links
/// - primaryContainer: soft green, behind the buddy's tip, small icons and
///   chosen things
/// - errorContainer: soft red, for clashes and for deleting
/// The only other colors are the ones students give their subjects.
/// - surface: the page, a soft grey green, and surfaceContainerLow: the cards
///   and fields on it
/// - outlineVariant: thin lines between groups
ColorScheme _colors(Brightness brightness) => switch (brightness) {
  Brightness.light => ColorScheme.fromSeed(
    seedColor: leafGreen,
    primary: leafGreen,
    primaryContainer: const Color(0xFFDDEBD9),
    surface: const Color(0xFFF3F6F1),
    surfaceContainerLowest: Colors.white,
    surfaceContainerLow: Colors.white,
    outlineVariant: const Color(0xFFE3E8E0),
  ),
  Brightness.dark => ColorScheme.fromSeed(
    seedColor: leafGreen,
    brightness: Brightness.dark,
    primary: const Color(0xFF9BD3A2),
    primaryContainer: const Color(0xFF22382A),
    // The usual dark red is much louder than everything else here.
    errorContainer: const Color(0xFF4A2420),
    onErrorContainer: const Color(0xFFFFB4AB),
    surface: const Color(0xFF0F110F),
    surfaceContainerLowest: const Color(0xFF20231F),
    surfaceContainerLow: const Color(0xFF1A1D1A),
    surfaceContainer: const Color(0xFF232421),
    surfaceContainerHigh: const Color(0xFF292A27),
    surfaceContainerHighest: const Color(0xFF333430),
    outlineVariant: const Color(0xFF30312D),
  ),
};

/// Keeps the phone's own icons at the top and bottom readable.
SystemUiOverlayStyle systemBars(ColorScheme colors) {
  final isDark = colors.brightness == Brightness.dark;
  final icons = isDark ? Brightness.light : Brightness.dark;
  return SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarBrightness: colors.brightness,
    statusBarIconBrightness: icons,
    systemNavigationBarColor: colors.surface,
    // No grey strip behind the phone's own buttons.
    systemNavigationBarContrastEnforced: false,
    systemNavigationBarIconBrightness: icons,
  );
}

ThemeData buildTheme(Brightness brightness) {
  final colors = _colors(brightness);
  // Without this step the styles have no sizes yet, and text given one of them
  // directly would fall back to 14.
  final plain = ThemeData(colorScheme: colors, fontFamily: appFont);
  final base = ThemeData.localize(
    plain,
    plain.typography.englishLike,
  ).textTheme;
  TextStyle? title(TextStyle? style, double size) => style?.copyWith(
    fontSize: size,
    fontWeight: FontWeight.w600,
    letterSpacing: size > 20 ? -0.4 : 0,
  );
  final text = base.copyWith(
    headlineMedium: title(base.headlineMedium, 28),
    headlineSmall: title(base.headlineSmall, 23),
    titleLarge: title(base.titleLarge, 20),
    titleMedium: title(base.titleMedium, 16),
    bodyLarge: base.bodyLarge?.copyWith(letterSpacing: 0.1),
    bodyMedium: base.bodyMedium?.copyWith(letterSpacing: 0.1),
  );
  final buttonLine = BorderSide(color: colors.outline.withValues(alpha: 0.45));
  final buttonText = text.titleMedium?.copyWith(fontSize: 15);
  OutlineInputBorder field(BorderSide line) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: line,
  );
  RoundedRectangleBorder corners(double radius) =>
      RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius));
  return ThemeData(
    colorScheme: colors,
    fontFamily: appFont,
    textTheme: text,
    scaffoldBackgroundColor: colors.surface,
    actionIconTheme: ActionIconThemeData(
      backButtonIconBuilder: (_) => const LineIcon(Glyph.back),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: colors.surface,
      systemOverlayStyle: systemBars(colors),
      scrolledUnderElevation: 0,
      foregroundColor: colors.onSurface,
      centerTitle: false,
      toolbarHeight: 64,
      titleTextStyle: text.headlineSmall?.copyWith(color: colors.onSurface),
    ),
    cardTheme: CardThemeData(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: colors.surfaceContainerLow,
      shape: corners(20),
    ),
    dividerTheme: DividerThemeData(
      color: colors.outlineVariant,
      thickness: 1,
      space: 1,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        minimumSize: const Size.fromHeight(52),
        textStyle: buttonText,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        side: BorderSide.none,
        backgroundColor: colors.primaryContainer,
        foregroundColor: colors.primary,
        minimumSize: const Size(0, 48),
        textStyle: buttonText,
      ),
    ),
    // No button is see-through. The main one is solid green and all others are
    // soft green.
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        backgroundColor: colors.primaryContainer,
        foregroundColor: colors.primary,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        minimumSize: const Size(0, 48),
        textStyle: buttonText?.copyWith(fontSize: 14),
      ),
    ),
    chipTheme: ChipThemeData(
      shape: const StadiumBorder(),
      side: WidgetStateBorderSide.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? BorderSide(color: colors.primary)
            : buttonLine,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
      // The filled color already says it.
      showCheckmark: false,
      color: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? colors.primary
            : colors.surfaceContainerLow,
      ),
      labelStyle: text.labelLarge?.copyWith(
        fontWeight: FontWeight.w500,
        color: WidgetStateColor.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? colors.onPrimary
              : colors.onSurface,
        ),
      ),
    ),
    tabBarTheme: TabBarThemeData(
      dividerColor: colors.outlineVariant,
      indicatorSize: TabBarIndicatorSize.tab,
      labelColor: colors.primary,
      unselectedLabelColor: colors.onSurfaceVariant,
      labelStyle: buttonText,
      unselectedLabelStyle: buttonText?.copyWith(fontWeight: FontWeight.w500),
    ),
    checkboxTheme: CheckboxThemeData(
      shape: const CircleBorder(),
      side: BorderSide(color: colors.outline, width: 1.5),
    ),
    listTileTheme: ListTileThemeData(
      titleTextStyle: text.titleMedium?.copyWith(
        color: colors.onSurface,
        fontWeight: FontWeight.w500,
      ),
      subtitleTextStyle: text.bodyMedium?.copyWith(
        color: colors.onSurfaceVariant,
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: colors.surfaceContainerLow,
      elevation: 0,
      dragHandleColor: colors.outline.withValues(alpha: 0.45),
    ),
    popupMenuTheme: PopupMenuThemeData(elevation: 2, shape: corners(16)),
    timePickerTheme: TimePickerThemeData(
      dayPeriodColor: WidgetStateColor.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? colors.primaryContainer
            : colors.surfaceContainerHighest,
      ),
      dayPeriodTextColor: WidgetStateColor.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? colors.primary
            : colors.onSurfaceVariant,
      ),
      confirmButtonStyle: TextButton.styleFrom(
        backgroundColor: colors.primary,
        foregroundColor: colors.onPrimary,
      ),
    ),
    // Floats like the bottom bar, instead of filling the space above it.
    snackBarTheme: SnackBarThemeData(
      actionBackgroundColor: colors.onInverseSurface.withValues(alpha: 0.14),
      actionTextColor: colors.onInverseSurface,
      behavior: SnackBarBehavior.floating,
      elevation: 0,
      insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      shape: corners(16),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: colors.surfaceContainerLow,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: field(BorderSide.none),
      enabledBorder: field(BorderSide.none),
      focusedBorder: field(BorderSide(color: colors.primary, width: 1.5)),
      errorBorder: field(BorderSide(color: colors.error)),
      focusedErrorBorder: field(BorderSide(color: colors.error, width: 1.5)),
    ),
  );
}

/// Follows the phone when the student did not choose.
ThemeMode themeModeFor(bool? dark) => switch (dark) {
  null => ThemeMode.system,
  true => ThemeMode.dark,
  false => ThemeMode.light,
};
