import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'constants.dart';
import 'screens/name_onboarding_page.dart';
import 'screens/timetable_home_page.dart';
import 'theme.dart';
import 'utils/time_formatting.dart';

class TimeTabApp extends StatefulWidget {
  const TimeTabApp({super.key});

  @override
  State<TimeTabApp> createState() => _TimeTabAppState();
}

class _TimeTabAppState extends State<TimeTabApp> {
  /// Null follows the phone.
  bool? _darkMode;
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
      _darkMode = preferences.getBool(darkModeStorageKey);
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
    final phoneIsDark =
        WidgetsBinding.instance.platformDispatcher.platformBrightness ==
        Brightness.dark;
    // The same as the phone means following the phone again.
    final choice = enabled == phoneIsDark ? null : enabled;
    setState(() => _darkMode = choice);
    final preferences = await SharedPreferences.getInstance();
    if (choice == null) {
      await preferences.remove(darkModeStorageKey);
    } else {
      await preferences.setBool(darkModeStorageKey, choice);
    }
  }

  @override
  Widget build(BuildContext context) {
    final studentName = _studentName;

    return MaterialApp(
      title: appTitle,
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      themeMode: themeModeFor(_darkMode),
      builder: (context, child) {
        // Follow the phone's 12/24-hour setting everywhere times are shown.
        use24HourClock = MediaQuery.alwaysUse24HourFormatOf(context);
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: systemBars(Theme.of(context).colorScheme),
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: !_preferencesLoaded
          ? const Scaffold(body: SizedBox.shrink())
          : studentName == null
          ? NameOnboardingPage(onContinue: _saveStudentName)
          : TimetableHomePage(
              studentName: studentName,
              onDarkModeChanged: _setDarkMode,
              onStudentNameChanged: _saveStudentName,
            ),
    );
  }
}
