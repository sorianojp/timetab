import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as timezone_data;
import 'package:timezone/timezone.dart' as tz;

import '../models/schedule_item.dart';

enum ReminderSyncResult {
  scheduled,
  disabled,
  permissionDenied,
  unsupported,
  failed,
}

class ClassReminderService {
  ClassReminderService._();

  static final ClassReminderService instance = ClassReminderService._();

  static const _notificationDetails = NotificationDetails(
    android: AndroidNotificationDetails(
      'class_reminders',
      'Class reminders',
      channelDescription: 'Reminders before scheduled classes begin',
      importance: Importance.high,
      priority: Priority.high,
    ),
    iOS: DarwinNotificationDetails(),
    macOS: DarwinNotificationDetails(),
  );

  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();
  Future<void>? _initializationFuture;

  bool get _isSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.macOS);

  Future<ReminderSyncResult> syncItem(ScheduleItem item) async {
    if (!_isSupported) {
      return item.reminderMinutesBefore <= 0
          ? ReminderSyncResult.disabled
          : ReminderSyncResult.unsupported;
    }

    try {
      await _ensureInitialized();
      await _notifications.cancel(id: notificationIdForSchedule(item.id));

      if (item.reminderMinutesBefore <= 0) {
        return ReminderSyncResult.disabled;
      }

      if (!await _requestPermission()) {
        return ReminderSyncResult.permissionDenied;
      }

      final reminderTime = nextReminderDate(
        item: item,
        location: tz.local,
        now: tz.TZDateTime.now(tz.local),
      );
      await _notifications.zonedSchedule(
        id: notificationIdForSchedule(item.id),
        title: '${item.title} starts soon',
        body: '${item.room} · ${item.timeRange}',
        scheduledDate: reminderTime,
        notificationDetails: _notificationDetails,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
        payload: item.id,
      );
      return ReminderSyncResult.scheduled;
    } catch (_) {
      return ReminderSyncResult.failed;
    }
  }

  Future<void> cancelItem(String itemId) async {
    if (!_isSupported) {
      return;
    }
    try {
      await _ensureInitialized();
      await _notifications.cancel(id: notificationIdForSchedule(itemId));
    } catch (_) {
      // A class should still be removable if notification cleanup fails.
    }
  }

  Future<void> _ensureInitialized() async {
    final initialization = _initializationFuture ??= _initialize();
    try {
      await initialization;
    } catch (_) {
      if (identical(_initializationFuture, initialization)) {
        _initializationFuture = null;
      }
      rethrow;
    }
  }

  Future<void> _initialize() async {
    timezone_data.initializeTimeZones();
    final timeZone = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(timeZone.identifier));

    const android = AndroidInitializationSettings('ic_notification');
    const darwin = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    await _notifications.initialize(
      settings: const InitializationSettings(
        android: android,
        iOS: darwin,
        macOS: darwin,
      ),
    );
  }

  Future<bool> _requestPermission() async {
    if (defaultTargetPlatform == TargetPlatform.android) {
      final granted = await _notifications
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.requestNotificationsPermission();
      return granted ?? true;
    }
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      final granted = await _notifications
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >()
          ?.requestPermissions(alert: true, sound: true);
      return granted ?? false;
    }
    final granted = await _notifications
        .resolvePlatformSpecificImplementation<
          MacOSFlutterLocalNotificationsPlugin
        >()
        ?.requestPermissions(alert: true, sound: true);
    return granted ?? false;
  }
}

int notificationIdForSchedule(String itemId) {
  var hash = 0x811C9DC5;
  for (final codeUnit in itemId.codeUnits) {
    hash ^= codeUnit;
    hash = (hash * 0x01000193) & 0x7FFFFFFF;
  }
  return hash;
}

tz.TZDateTime nextReminderDate({
  required ScheduleItem item,
  required tz.Location location,
  required tz.TZDateTime now,
}) {
  final classWeekday = item.dayIndex + DateTime.monday;
  final daysUntilClass = (classWeekday - now.weekday) % DateTime.daysPerWeek;
  final classTime = tz.TZDateTime(
    location,
    now.year,
    now.month,
    now.day + daysUntilClass,
    item.startMinute ~/ 60,
    item.startMinute % 60,
  );
  var reminderTime = classTime.subtract(
    Duration(minutes: item.reminderMinutesBefore),
  );
  if (!reminderTime.isAfter(now)) {
    reminderTime = tz.TZDateTime(
      location,
      reminderTime.year,
      reminderTime.month,
      reminderTime.day + DateTime.daysPerWeek,
      reminderTime.hour,
      reminderTime.minute,
    );
  }
  return reminderTime;
}
