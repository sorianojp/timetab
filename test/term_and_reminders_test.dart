import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timetab/models/schedule_item.dart';
import 'package:timetab/models/term_settings.dart';
import 'package:timetab/services/class_alarm_service.dart';
import 'package:timetab/services/class_reminder_service.dart';
import 'package:timetab/services/home_widget_service.dart';
import 'package:timetab/services/timetable_backup.dart';
import 'package:timetab/utils/schedule_utils.dart';

// Monday 2026-08-17 is the first day of the test term.
final termStart = DateTime(2026, 8, 17);

ScheduleItem item(
  String id, {
  int day = 0,
  int start = 480,
  int reminder = 10,
  bool alarm = false,
  WeekPattern pattern = WeekPattern.everyWeek,
}) => ScheduleItem(
  id: id,
  title: id,
  room: '',
  instructor: '',
  dayIndex: day,
  startMinute: start,
  endMinute: start + 60,
  color: const Color(0xFF2563EB),
  reminderMinutesBefore: reminder,
  alarm: alarm,
  weekPattern: pattern,
);

void main() {
  group('occursOn', () {
    final term = TermSettings(
      startDate: termStart,
      endDate: DateTime(2026, 12, 18),
      holidays: {DateTime(2026, 8, 24)},
    );

    test('respects the weekday, holidays, and term dates', () {
      final monday = item('m');
      expect(occursOn(monday, DateTime(2026, 8, 17, 9), term), isTrue);
      expect(occursOn(monday, DateTime(2026, 8, 18), term), isFalse);
      expect(occursOn(monday, DateTime(2026, 8, 24), term), isFalse);
      expect(occursOn(monday, DateTime(2026, 8, 10), term), isFalse);
      expect(occursOn(monday, DateTime(2026, 12, 21), term), isFalse);
    });

    test('alternates Week A and Week B from the term start', () {
      final a = item('a', pattern: WeekPattern.weekA);
      final b = item('b', pattern: WeekPattern.weekB);
      final week1 = DateTime(2026, 8, 17);
      final week2 = DateTime(2026, 8, 31); // skips the holiday week
      final week3 = DateTime(2026, 9, 7);

      expect(weekLabelFor(week1, term), 'Week A');
      expect(occursOn(a, week1, term), isTrue);
      expect(occursOn(b, week1, term), isFalse);
      expect(weekLabelFor(week2, term), 'Week A');
      expect(occursOn(b, week3, term), isTrue);
      expect(occursOn(a, week3, term), isFalse);
    });
  });

  test('next class skips holidays', () {
    final term = TermSettings(holidays: {DateTime(2026, 8, 17)});
    final upcoming = nextUpcomingClass(
      [item('m')],
      now: DateTime(2026, 8, 16, 12),
      term: term,
    )!;
    expect(upcoming.date, DateTime(2026, 8, 24));
    expect(upcoming.daysAhead, 8);
  });

  test('a class remembers its alarm, and older classes have none', () {
    final json = item('a', alarm: true).toJson();
    expect(ScheduleItem.fromJson(json).alarm, isTrue);
    expect(
      ScheduleItem.fromJson(json).copyWith(reminderMinutesBefore: 5).alarm,
      isTrue,
    );
    expect(ScheduleItem.fromJson(json..remove('alarm')).alarm, isFalse);
  });

  testWidgets('only Android rings, and only with a reminder', (tester) async {
    expect(ClassAlarmService.ringsFor(item('a', alarm: true)), isTrue);
    expect(ClassAlarmService.ringsFor(item('a')), isFalse);
    expect(
      ClassAlarmService.ringsFor(item('a', alarm: true, reminder: 0)),
      isFalse,
    );
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    final ringsOnIphone = ClassAlarmService.ringsFor(item('a', alarm: true));
    debugDefaultTargetPlatformOverride = null;
    expect(ringsOnIphone, isFalse);
  });

  testWidgets('sends the phone what to ring', (tester) async {
    MethodCall? call;
    const channel = MethodChannel('timetab/alarms');
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (sent) async {
      call = sent;
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    await ClassAlarmService.replaceAll(
      planReminders(
        [item('Math', alarm: true)],
        term: TermSettings.empty,
        now: DateTime(2026, 8, 16, 12),
      ),
    );
    expect(call!.method, 'set');
    expect(call!.arguments, [
      {
        'id': notificationIdForSchedule('Math'),
        'time': DateTime(2026, 8, 17, 7, 50).millisecondsSinceEpoch,
        'weekly': true,
        'title': 'Math starts soon',
        'body': '8:00 AM - 9:00 AM',
      },
    ]);
  });

  group('planReminders', () {
    final now = DateTime(2026, 8, 16, 12); // Sunday

    test('uses one repeating reminder when nothing limits the class', () {
      final plan = planReminders(
        [item('m'), item('off', reminder: 0)],
        term: TermSettings.empty,
        now: now,
      );
      expect(plan, hasLength(1));
      expect(plan.single.repeatsWeekly, isTrue);
      expect(plan.single.time, DateTime(2026, 8, 17, 7, 50));
    });

    test('schedules dated reminders that skip holidays and Week B', () {
      final term = TermSettings(
        startDate: termStart,
        holidays: {DateTime(2026, 8, 24)},
      );
      final plan = planReminders(
        [item('a', pattern: WeekPattern.weekA)],
        term: term,
        now: now,
      );
      expect(plan.every((r) => !r.repeatsWeekly), isTrue);
      // Aug 24 is a holiday, Sep 7 is Week B, and Sep 14 is past the
      // 28-day window (it is added when the app next opens).
      expect(plan.map((r) => r.time), [
        DateTime(2026, 8, 17, 7, 50),
        DateTime(2026, 8, 31, 7, 50),
      ]);
      expect(plan.map((r) => r.notificationId).toSet(), hasLength(2));
    });

    test('stays under the iOS pending notification limit', () {
      final term = TermSettings(startDate: termStart);
      final plan = planReminders(
        [
          for (var day = 0; day < 7; day++)
            for (var hour = 7; hour < 12; hour++)
              item('c$day-$hour', day: day, start: hour * 60),
        ],
        term: term,
        now: now,
      );
      expect(plan, hasLength(maxPendingReminders));
      expect(plan.first.time.isBefore(plan.last.time), isTrue);
    });
  });

  test('term settings and week pattern survive a backup', () {
    final term = TermSettings(
      startDate: termStart,
      endDate: DateTime(2026, 12, 18),
      holidays: {DateTime(2026, 8, 24)},
    );
    final contents = decodeBackup(
      encodeBackup([item('a', pattern: WeekPattern.weekB)], term: term),
    );
    expect(contents.items.single.weekPattern, WeekPattern.weekB);
    expect(contents.term!.startDate, termStart);
    expect(contents.term!.endDate, DateTime(2026, 12, 18));
    expect(contents.term!.holidays, {DateTime(2026, 8, 24)});
  });

  test('widget data lists upcoming meetings with times', () {
    final now = DateTime(2026, 8, 17, 8, 30); // Monday, during class "m"
    final occurrences = upcomingOccurrences(
      [item('m'), item('tue', day: 1, start: 600)],
      now: now,
      days: 7,
    );
    // Seven days ahead includes next Monday's meeting too.
    expect(occurrences.map((o) => o.item.id), ['m', 'tue', 'm']);
    expect(occurrences.first.start, DateTime(2026, 8, 17, 8));

    final decoded =
        jsonDecode(NextClassWidgetService.encodeUpcoming(occurrences))
            as List<dynamic>;
    expect(decoded.first['title'], 'm');
    expect(
      decoded.first['end'],
      DateTime(2026, 8, 17, 9).millisecondsSinceEpoch,
    );
  });

  test('Week A and Week B classes at the same time do not clash', () {
    final a = item('a', day: 2, start: 780, pattern: WeekPattern.weekA);
    final b = item('b', day: 2, start: 780, pattern: WeekPattern.weekB);
    final every = item('every', day: 2, start: 800);

    expect(conflictingItemIds([a, b]), isEmpty);
    expect(conflictingItemIds([a, b, every]), {'a', 'b', 'every'});
    expect(overlapSegmentsForItem(a, [a, b]), isEmpty);
    expect(
      clashingItems(
        others: [a],
        dayIndex: 2,
        startMinute: 780,
        endMinute: 840,
        weekPattern: WeekPattern.weekB,
      ),
      isEmpty,
    );
  });
}
