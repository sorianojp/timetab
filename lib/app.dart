import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'constants.dart';
import 'screens/name_onboarding_page.dart';
import 'screens/timetable_home_page.dart';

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
      _darkMode = preferences.getBool(darkModeStorageKey) ?? false;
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
      home: !_preferencesLoaded
          ? const Scaffold(body: SizedBox.shrink())
          : studentName == null
          ? NameOnboardingPage(onContinue: _saveStudentName)
          : TimetableHomePage(
              studentName: studentName,
              darkMode: _darkMode,
              onDarkModeChanged: _setDarkMode,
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
        shape: RoundedRectangleBorder(borderRadius: radius),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: text,
        side: BorderSide(color: text.withValues(alpha: 0.34)),
        shape: RoundedRectangleBorder(borderRadius: radius),
      ),
    ),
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
