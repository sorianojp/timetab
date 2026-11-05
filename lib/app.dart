import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'constants.dart';
import 'screens/name_onboarding_page.dart';
import 'screens/timetable_home_page.dart';
import 'utils/time_formatting.dart';

class TimeTabApp extends StatefulWidget {
  const TimeTabApp({super.key});

  @override
  State<TimeTabApp> createState() => _TimeTabAppState();
}

class _TimeTabAppState extends State<TimeTabApp> {
  bool _darkMode = false;
  bool _preferencesLoaded = false;
  String? _studentName;

  @override
  void initState() {
    super.initState();
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.reload();
    if (!mounted) {
      return;
    }
    final storedName = preferences.getString(studentNameStorageKey)?.trim();
    setState(() {
      // Follow the device setting until the user picks a mode.
      _darkMode =
          preferences.getBool(darkModeStorageKey) ??
          SchedulerBinding.instance.platformDispatcher.platformBrightness ==
              Brightness.dark;
      _studentName = storedName == null || storedName.isEmpty
          ? null
          : storedName;
      _preferencesLoaded = true;
    });
  }

  Future<bool> _saveStudentName(String name) async {
    final trimmedName = name.trim();
    try {
      final preferences = await SharedPreferences.getInstance();
      final saved = await preferences.setString(
        studentNameStorageKey,
        trimmedName,
      );
      if (saved && mounted) {
        setState(() => _studentName = trimmedName);
      }
      return saved;
    } catch (_) {
      return false;
    }
  }

  Future<void> _setDarkMode(bool enabled) async {
    setState(() => _darkMode = enabled);
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool(darkModeStorageKey, enabled);
  }

  @override
  Widget build(BuildContext context) {
    final studentName = _studentName;

    return MaterialApp(
      title: appTitle,
      debugShowCheckedModeBanner: false,
      theme: _buildTheme(Brightness.light),
      darkTheme: _buildTheme(Brightness.dark),
      themeMode: _darkMode ? ThemeMode.dark : ThemeMode.light,
      themeAnimationDuration: const Duration(milliseconds: 220),
      builder: (context, child) {
        // Follow the phone's 12/24-hour setting everywhere times are shown.
        use24HourClock = MediaQuery.alwaysUse24HourFormatOf(context);
        return child ?? const SizedBox.shrink();
      },
      home: !_preferencesLoaded
          ? const Scaffold(body: SizedBox.shrink())
          : studentName == null
          ? NameOnboardingPage(onContinue: _saveStudentName)
          : TimetableHomePage(
              studentName: studentName,
              darkMode: _darkMode,
              onDarkModeChanged: _setDarkMode,
              onStudentNameChanged: _saveStudentName,
            ),
    );
  }
}

ThemeData _buildTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final surface = dark ? appDarkSurfaceColor : appSurfaceColor;
  final text = dark ? appSurfaceColor : appTextColor;
  final background = dark ? appDarkBackgroundColor : appSurfaceColor;
  final colorScheme = ColorScheme(
    brightness: brightness,
    primary: text,
    onPrimary: surface,
    secondary: surface,
    onSecondary: text,
    error: appConflictColor,
    onError: appSurfaceColor,
    surface: surface,
    onSurface: text,
  );
  final radius = BorderRadius.circular(appControlRadius);

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: colorScheme,
    scaffoldBackgroundColor: background,
    canvasColor: surface,
    cardColor: surface,
    fontFamily: appFontFamily,
    appBarTheme: AppBarTheme(
      backgroundColor: background,
      foregroundColor: text,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: text,
        foregroundColor: surface,
        minimumSize: const Size(0, 44),
        textStyle: const TextStyle(
          fontFamily: appFontFamily,
          fontWeight: FontWeight.w800,
        ),
        shape: RoundedRectangleBorder(borderRadius: radius),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: text,
        minimumSize: const Size(0, 44),
        textStyle: const TextStyle(
          fontFamily: appFontFamily,
          fontWeight: FontWeight.w700,
        ),
        side: BorderSide(color: text.withValues(alpha: 0.34)),
        shape: RoundedRectangleBorder(borderRadius: radius),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: text,
        textStyle: const TextStyle(
          fontFamily: appFontFamily,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
    cardTheme: CardThemeData(
      color: surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(appCardRadius),
        side: BorderSide(color: text.withValues(alpha: 0.14)),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: surface,
      surfaceTintColor: Colors.transparent,
      showDragHandle: false,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(editorSheetRadius),
        ),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: surface,
      // The scheme's secondary colour equals the surface, which made dialog
      // icons invisible.
      iconColor: text,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(editorSheetRadius),
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: radius),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: text,
      contentTextStyle: TextStyle(
        color: surface,
        fontFamily: appFontFamily,
        fontWeight: FontWeight.w600,
      ),
      actionTextColor: surface,
      shape: RoundedRectangleBorder(borderRadius: radius),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: text),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateColor.resolveWith(
        (states) =>
            states.contains(WidgetState.selected) ? text : Colors.transparent,
      ),
      checkColor: WidgetStatePropertyAll(surface),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
    ),
    dividerTheme: DividerThemeData(color: text.withValues(alpha: 0.1)),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: surface,
      border: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: text.withValues(alpha: 0.14)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: text.withValues(alpha: 0.14)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: text),
      ),
    ),
    timePickerTheme: TimePickerThemeData(
      backgroundColor: surface,
      dialBackgroundColor: background,
      dialHandColor: text,
      dialTextColor: text,
      dayPeriodColor: WidgetStateColor.resolveWith(
        (states) => states.contains(WidgetState.selected) ? text : surface,
      ),
      dayPeriodTextColor: WidgetStateColor.resolveWith(
        (states) => states.contains(WidgetState.selected) ? surface : text,
      ),
      dayPeriodBorderSide: BorderSide(color: text.withValues(alpha: 0.34)),
      entryModeIconColor: text,
      hourMinuteColor: WidgetStateColor.resolveWith(
        (states) => states.contains(WidgetState.selected) ? text : background,
      ),
      hourMinuteTextColor: WidgetStateColor.resolveWith(
        (states) => states.contains(WidgetState.selected) ? surface : text,
      ),
    ),
  );
}
