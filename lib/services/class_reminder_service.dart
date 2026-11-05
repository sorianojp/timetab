import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as timezone_data;
import 'package:timezone/timezone.dart' as tz;

import '../models/schedule_item.dart';

enum ReminderSyncResult {
  scheduled,

  /// Scheduled, but Android may deliver it a few minutes late because the
  /// "Alarms & reminders" (exact alarm) permission is not granted.
  scheduledInexact,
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
  final StreamController<String> _openedItemIds =
      StreamController<String>.broadcast();

  /// IDs of classes whose reminder the user tapped while the app was running.
  Stream<String> get openedItemIds => _openedItemIds.stream;

  /// Initializes notifications at startup so taps are delivered, and returns
  /// the class ID if the app was launched by tapping a reminder.
  Future<String?> start() async {
    if (!_isSupported) {
      return null;
    }
    try {
      await _ensureInitialized();
      final details = await _notifications.getNotificationAppLaunchDetails();
      if (details?.didNotificationLaunchApp ?? false) {
        return details!.notificationResponse?.payload;
      }
    } catch (_) {
      // Reminders are optional; never block startup.
    }
    return null;
  }

  Future<void>? _initializationFuture;

  bool get _isSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.macOS);

  /// Schedules (or cancels) the weekly reminder for [item]. When
  /// [requestPermission] is false the user is never prompted; the reminder is
  /// only scheduled if notifications are already allowed.
  Future<ReminderSyncResult> syncItem(
    ScheduleItem item, {
    bool requestPermission = true,
  }) async {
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

      final allowed = requestPermission
          ? await _requestPermission()
          : await _hasPermission();
      if (!allowed) {
        return ReminderSyncResult.permissionDenied;
      }
      final exact = await canScheduleExact();

      final reminderTime = nextReminderDate(
        item: item,
        location: tz.local,
        now: tz.TZDateTime.now(tz.local),
      );
      await _notifications.zonedSchedule(
        id: notificationIdForSchedule(item.id),
        title: '${item.title} starts soon',
        body: item.room.isEmpty
            ? item.timeRange
            : '${item.room} · ${item.timeRange}',
        scheduledDate: reminderTime,
        notificationDetails: _notificationDetails,
        androidScheduleMode: exact
            ? AndroidScheduleMode.exactAllowWhileIdle
            : AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
        payload: item.id,
      );
      return exact
          ? ReminderSyncResult.scheduled
          : ReminderSyncResult.scheduledInexact;
    } catch (_) {
      return ReminderSyncResult.failed;
    }
  }

  /// Re-creates every reminder from the saved timetable without prompting.
  /// Run at startup so reminders follow time zone changes, reinstalls, and
  /// restored data.
  Future<void> resyncAll(List<ScheduleItem> items) async {
    final withReminders = items
        .where((item) => item.reminderMinutesBefore > 0)
        .toList();
    if (!_isSupported || withReminders.isEmpty) {
      return;
    }
    try {
      await _ensureInitialized();
      await _notifications.cancelAllPendingNotifications();
      for (final item in withReminders) {
        await syncItem(item, requestPermission: false);
      }
    } catch (_) {
      // Startup must never fail because of notification housekeeping.
    }
  }

  /// Whether Android will deliver reminders at the exact minute. Always true
  /// on Apple platforms, which have no such restriction.
  Future<bool> canScheduleExact() async {
    if (defaultTargetPlatform != TargetPlatform.android) {
      return true;
    }
    try {
      await _ensureInitialized();
      final allowed = await _notifications
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.canScheduleExactNotifications();
      return allowed ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Opens the Android "Alarms & reminders" setting for this app.
  Future<bool> requestExactAlarms() async {
    if (defaultTargetPlatform != TargetPlatform.android) {
      return true;
    }
    try {
      await _ensureInitialized();
      final granted = await _notifications
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.requestExactAlarmsPermission();
      return granted ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> _hasPermission() async {
    if (defaultTargetPlatform == TargetPlatform.android) {
      final enabled = await _notifications
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.areNotificationsEnabled();
      return enabled ?? false;
    }
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      final options = await _notifications
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >()
          ?.checkPermissions();
      return options?.isEnabled ?? false;
    }
    final options = await _notifications
        .resolvePlatformSpecificImplementation<
          MacOSFlutterLocalNotificationsPlugin
        >()
        ?.checkPermissions();
    return options?.isEnabled ?? false;
  }

  /// Cancels every scheduled class reminder.
  Future<void> cancelAll() async {
    if (!_isSupported) {
      return;
    }
    try {
      await _ensureInitialized();
      await _notifications.cancelAllPendingNotifications();
    } catch (_) {
      // Nothing to clean up if notifications are unavailable.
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
      onDidReceiveNotificationResponse: (response) {
        final itemId = response.payload;
        if (itemId != null && itemId.isNotEmpty) {
          _openedItemIds.add(itemId);
        }
      },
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
