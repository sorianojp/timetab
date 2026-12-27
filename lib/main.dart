import 'package:flutter/material.dart';

import 'app.dart';
import 'screens/alarm_screen.dart';

export 'app.dart';

void main() {
  runApp(const TimeTabApp());
}

/// Started by AlarmActivity.kt when a class alarm rings.
@pragma('vm:entry-point')
void alarmMain() {
  final binding = WidgetsFlutterBinding.ensureInitialized();
  runApp(AlarmApp(route: binding.platformDispatcher.defaultRouteName));
}
