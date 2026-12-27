import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../models/schedule_item.dart';
import 'class_reminder_service.dart';

/// Rings before a class until someone stops it. ClassAlarms.kt does the
/// ringing, so this is only for Android.
class ClassAlarmService {
  const ClassAlarmService._();

  static const _channel = MethodChannel('timetab/alarms');

  static bool get isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// Whether [item] rings. Other phones show a notification for it.
  static bool ringsFor(ScheduleItem item) =>
      isSupported && item.alarm && item.reminderMinutesBefore > 0;

  /// Forgets the alarms from before and sets these.
  static Future<void> replaceAll(Iterable<PlannedReminder> reminders) async {
    if (!isSupported) return;
    await _channel.invokeMethod<void>('set', [
      for (final reminder in reminders)
        {
          'id': reminder.notificationId,
          'time': reminder.time.millisecondsSinceEpoch,
          'weekly': reminder.repeatsWeekly,
          'title': reminder.title,
          'body': reminder.body,
        },
    ]);
  }

  /// False when the alarm cannot open by itself on a locked phone.
  static Future<bool> canFillScreen() async {
    if (!isSupported) return true;
    try {
      return await _channel.invokeMethod<bool>('canFillScreen') ?? false;
    } catch (_) {
      return false;
    }
  }
}
