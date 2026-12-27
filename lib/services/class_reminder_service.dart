import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as timezone_data;
import 'package:timezone/timezone.dart' as tz;

import '../models/schedule_item.dart';
import '../models/term_settings.dart';
import '../utils/schedule_utils.dart';
import 'class_alarm_service.dart';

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

  /// Rebuilds every class reminder from the whole timetable.
  ///
  /// When [requestPermission] is false the user is never prompted; reminders
  /// are only scheduled if notifications are already allowed. Call this after
  /// any change, and at startup so reminders follow time zone changes,
  /// reinstalls, restored data, and the rolling window of one-off reminders.
  Future<ReminderSyncResult> syncAll(
    List<ScheduleItem> items, {
    TermSettings term = TermSettings.empty,
    bool requestPermission = false,
  }) async {
    final wantsReminders = items.any((item) => item.reminderMinutesBefore > 0);
    if (!_isSupported) {
      return wantsReminders
          ? ReminderSyncResult.unsupported
          : ReminderSyncResult.disabled;
    }

    try {
      await _ensureInitialized();
      await _notifications.cancelAllPendingNotifications();
      if (!wantsReminders) {
        await ClassAlarmService.replaceAll(const []);
        return ReminderSyncResult.disabled;
      }

      final allowed = requestPermission
          ? await _requestPermission()
          : await _hasPermission();
      if (!allowed) {
        // An alarm is a notification too, so it could not ring.
        await ClassAlarmService.replaceAll(const []);
        return ReminderSyncResult.permissionDenied;
      }
      final exact = await canScheduleExact();

      final plan = planReminders(items, term: term, now: DateTime.now());
      bool rings(PlannedReminder reminder) =>
          ClassAlarmService.ringsFor(reminder.item);
      await ClassAlarmService.replaceAll(plan.where(rings));
      for (final reminder in plan) {
        if (rings(reminder)) {
          continue;
        }
        final when = reminder.time;
        await _notifications.zonedSchedule(
          id: reminder.notificationId,
          title: reminder.title,
          body: reminder.body,
          scheduledDate: tz.TZDateTime(
            tz.local,
            when.year,
            when.month,
            when.day,
            when.hour,
            when.minute,
          ),
          notificationDetails: _notificationDetails,
          androidScheduleMode: exact
              ? AndroidScheduleMode.exactAllowWhileIdle
              : AndroidScheduleMode.inexactAllowWhileIdle,
          matchDateTimeComponents: reminder.repeatsWeekly
              ? DateTimeComponents.dayOfWeekAndTime
              : null,
          payload: reminder.item.id,
        );
      }
      return exact
          ? ReminderSyncResult.scheduled
          : ReminderSyncResult.scheduledInexact;
    } catch (_) {
      return ReminderSyncResult.failed;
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

  /// Opens the Android settings for what an alarm still needs: to ring at the
  /// exact minute, and to open on a locked phone.
  Future<void> requestAlarm() async {
    if (!ClassAlarmService.isSupported) {
      return;
    }
    if (!await canScheduleExact()) {
      await requestExactAlarms();
    }
    if (await ClassAlarmService.canFillScreen()) {
      return;
    }
    try {
      await _notifications
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.requestFullScreenIntentPermission();
    } catch (_) {
      // The alarm still rings, as a message at the top of the screen.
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
      await ClassAlarmService.replaceAll(const []);
    } catch (_) {
      // Nothing to clean up if notifications are unavailable.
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

/// One reminder to schedule.
class PlannedReminder {
  const PlannedReminder({
    required this.item,
    required this.time,
    required this.repeatsWeekly,
  });

  final ScheduleItem item;

  /// Local time of the (first) reminder.
  final DateTime time;

  /// Repeats every week at the same time, with no end.
  final bool repeatsWeekly;

  String get title => '${item.title} starts soon';

  String get body =>
      item.room.isEmpty ? item.timeRange : '${item.room} · ${item.timeRange}';

  int get notificationId => repeatsWeekly
      ? notificationIdForSchedule(item.id)
      : notificationIdForSchedule('${item.id}@${time.toIso8601String()}');
}

/// iOS keeps at most 64 pending notifications per app; stay under it.
const maxPendingReminders = 60;

/// One-off reminders are scheduled this far ahead and topped up whenever the
/// app opens.
const reminderWindowDays = 28;

/// Decides which reminders to schedule.
///
/// Classes that meet every week, with no term dates or holidays to skip,
/// get one repeating weekly reminder that never runs out. Everything else
/// (alternating weeks, term limits, holidays) gets individual reminders for
/// the next [reminderWindowDays] days, soonest first.
List<PlannedReminder> planReminders(
  List<ScheduleItem> items, {
  required TermSettings term,
  required DateTime now,
}) {
  final repeating = <PlannedReminder>[];
  final oneOff = <PlannedReminder>[];
  final today = dateOnly(now);

  for (final item in items) {
    if (item.reminderMinutesBefore <= 0) {
      continue;
    }
    if (!term.limitsOccurrences && item.weekPattern == WeekPattern.everyWeek) {
      final next = nextReminderDate(
        item: item,
        location: tz.UTC,
        now: tz.TZDateTime.utc(
          now.year,
          now.month,
          now.day,
          now.hour,
          now.minute,
          now.second,
        ),
      );
      repeating.add(
        PlannedReminder(
          item: item,
          time: DateTime(
            next.year,
            next.month,
            next.day,
            next.hour,
            next.minute,
          ),
          repeatsWeekly: true,
        ),
      );
      continue;
    }

    for (var offset = 0; offset <= reminderWindowDays; offset++) {
      final date = DateTime(today.year, today.month, today.day + offset);
      if (!occursOn(item, date, term)) {
        continue;
      }
      final time = DateTime(
        date.year,
        date.month,
        date.day,
        0,
        item.startMinute - item.reminderMinutesBefore,
      );
      if (time.isAfter(now)) {
        oneOff.add(
          PlannedReminder(item: item, time: time, repeatsWeekly: false),
        );
      }
    }
  }

  oneOff.sort((a, b) => a.time.compareTo(b.time));
  final budget = (maxPendingReminders - repeating.length).clamp(
    0,
    maxPendingReminders,
  );
  return [...repeating.take(maxPendingReminders), ...oneOff.take(budget)];
}
