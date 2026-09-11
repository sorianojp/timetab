import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:timetab/main.dart';
import 'package:timetab/models/schedule_item.dart';
import 'package:timetab/services/class_reminder_service.dart';
import 'package:timetab/utils/schedule_utils.dart';
import 'package:timezone/timezone.dart' as tz;

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({
      'timetab.profile.studentName': 'Alex',
    });
  });

  testWidgets('requires and saves a name on first launch', (tester) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(const TimeTabApp());
    await tester.pumpAndSettle();

    expect(find.text('What should we call you?'), findsOneWidget);
    expect(find.text('Hi, student'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('student-name-continue')));
    await tester.pump();
    expect(find.text('Please enter your name'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('student-name-field')),
      '  Maya  ',
    );
    await tester.tap(find.byKey(const ValueKey('student-name-continue')));
    await tester.pumpAndSettle();

    expect(find.text('Hi, Maya'), findsOneWidget);
    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getString('timetab.profile.studentName'), 'Maya');

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(const TimeTabApp());
    await tester.pumpAndSettle();

    expect(find.text('What should we call you?'), findsNothing);
    expect(find.text('Hi, Maya'), findsOneWidget);
  });

  testWidgets('shows the student timetable dashboard', (tester) async {
    await tester.pumpWidget(const TimeTabApp());
    await tester.pumpAndSettle();

    expect(find.text('TimeTab'), findsOneWidget);
    expect(find.text('Hi, Alex'), findsOneWidget);
    expect(find.text('Dashboard'), findsWidgets);
    expect(find.text('Schedule'), findsNothing);
    expect(find.text('Today at a glance'), findsOneWidget);
  });

  testWidgets('opens the add class form', (tester) async {
    await tester.pumpWidget(const TimeTabApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('List'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Class'));
    await tester.pumpAndSettle();

    expect(find.text('Add a class'), findsOneWidget);
    expect(find.text('Subject'), findsOneWidget);
    expect(find.text('Room'), findsOneWidget);
    expect(find.text('Teacher'), findsOneWidget);
    expect(find.text('Subject color'), findsOneWidget);
    expect(find.text('Reminder'), findsOneWidget);

    expect(
      tester
          .widget<ChoiceChip>(find.byKey(const ValueKey('subject-color-Blue')))
          .selected,
      isTrue,
    );
    await tester.tap(find.byKey(const ValueKey('subject-color-Purple')));
    await tester.pump();
    expect(
      tester
          .widget<ChoiceChip>(
            find.byKey(const ValueKey('subject-color-Purple')),
          )
          .selected,
      isTrue,
    );
  });

  testWidgets('saves added classes locally and restores after reload', (
    tester,
  ) async {
    await tester.pumpWidget(const TimeTabApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('List'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Class'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(0), 'Design Lab');
    await tester.enterText(find.byType(TextFormField).at(1), 'Room 8');
    await tester.enterText(find.byType(TextFormField).at(2), 'Prof. Santos');
    await tester.ensureVisible(find.text('Add').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add').last);
    await tester.pumpAndSettle();

    final preferences = await SharedPreferences.getInstance();
    final savedItems = preferences.getString('timetab.schedule.items');
    expect(savedItems, contains('Design Lab'));

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(const TimeTabApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('List'));
    await tester.pumpAndSettle();

    expect(find.text('Design Lab'), findsWidgets);
  });

  testWidgets('opens the weekly grid timetable page', (tester) async {
    setStoredScheduleItems(
      '[{"id":"saved-grid-lecture","title":"Studio Methods","room":"Room 204","instructor":"Ms. Reyes","dayIndex":0,"startMinute":480,"endMinute":555,"color":4278190080}]',
    );

    await tester.pumpWidget(const TimeTabApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Grid'));
    await tester.pumpAndSettle();

    expect(find.text('Schedule'), findsOneWidget);
    expect(find.text('Mon'), findsOneWidget);
    expect(find.text('Tue'), findsOneWidget);
    expect(find.text('Sat'), findsOneWidget);
    expect(find.text('Sun'), findsOneWidget);
    expect(find.text('8 AM'), findsOneWidget);
    expect(find.text('7 PM'), findsOneWidget);
    expect(find.text('Studio Methods'), findsWidgets);
  });

  testWidgets('restores saved local timetable items', (tester) async {
    setStoredScheduleItems(
      '[{"id":"math-mon","title":"General Mathematics","room":"Room 204","instructor":"Ms. Reyes","dayIndex":3,"startMinute":480,"endMinute":540,"color":4278190080},{"id":"saved-class","title":"Biology","room":"Lab 4","instructor":"Ms. Cruz","dayIndex":3,"startMinute":480,"endMinute":540,"color":4283217777}]',
    );

    await tester.pumpWidget(const TimeTabApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('List'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Thu'));
    await tester.pumpAndSettle();

    expect(find.text('Biology'), findsWidgets);
    expect(find.text('General Mathematics'), findsNothing);
    expect(find.text('Mathematics'), findsNothing);
  });

  testWidgets('marks only overlapping grid time slices in red', (tester) async {
    setStoredScheduleItems(
      '[{"id":"overlap-early","title":"Physics","room":"Lab 1","instructor":"Dr. Lee","dayIndex":3,"startMinute":480,"endMinute":600,"color":4278190080},{"id":"overlap-late","title":"Chemistry","room":"Lab 2","instructor":"Dr. Park","dayIndex":3,"startMinute":540,"endMinute":660,"color":4278190080}]',
    );

    await tester.pumpWidget(const TimeTabApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Grid'));
    await tester.pumpAndSettle();

    expect(find.text('Physics'), findsWidgets);
    expect(find.text('Chemistry'), findsWidgets);
    expect(find.byKey(const ValueKey('overlap-segment')), findsNWidgets(2));
    expect(find.text('Conflict'), findsNothing);
  });

  test('orders weekdays from a selected first day', () {
    expect(weekdayIndexesStartingAt(5), [5, 6, 0, 1, 2, 3, 4]);
  });

  test('preserves subject color and reminder settings in storage', () {
    const item = ScheduleItem(
      id: 'design-lab',
      title: 'Design Lab',
      room: 'Room 8',
      instructor: 'Prof. Santos',
      dayIndex: 2,
      startMinute: 540,
      endMinute: 600,
      color: Color(0xFF9333EA),
      reminderMinutesBefore: 15,
    );

    final restored = ScheduleItem.fromJson(item.toJson());

    expect(restored.color, item.color);
    expect(restored.reminderMinutesBefore, 15);
    expect(restored.reminderLabel, '15 min before');
  });

  test('calculates the next weekly reminder before class', () {
    const item = ScheduleItem(
      id: 'weekly-class',
      title: 'Biology',
      room: 'Lab 4',
      instructor: 'Ms. Cruz',
      dayIndex: 2,
      startMinute: 540,
      endMinute: 600,
      color: Color(0xFF16A34A),
      reminderMinutesBefore: 15,
    );
    final now = tz.TZDateTime(tz.UTC, 2026, 8, 18, 12);

    final reminder = nextReminderDate(item: item, location: tz.UTC, now: now);

    expect(reminder, tz.TZDateTime(tz.UTC, 2026, 8, 19, 8, 45));
  });

  testWidgets('toggles and persists dark mode', (tester) async {
    await tester.pumpWidget(const TimeTabApp());
    await tester.pumpAndSettle();

    expect(
      Theme.of(tester.element(find.byType(Scaffold))).brightness,
      Brightness.light,
    );

    await tester.tap(find.byTooltip('Use dark mode'));
    await tester.pumpAndSettle();

    expect(
      Theme.of(tester.element(find.byType(Scaffold))).brightness,
      Brightness.dark,
    );
    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getBool('timetab.settings.darkMode'), isTrue);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(const TimeTabApp());
    await tester.pumpAndSettle();

    expect(
      Theme.of(tester.element(find.byType(Scaffold))).brightness,
      Brightness.dark,
    );
  });
}

void setStoredScheduleItems(String value) {
  SharedPreferences.setMockInitialValues({
    'timetab.profile.studentName': 'Alex',
    'timetab.schedule.items': value,
  });
}
