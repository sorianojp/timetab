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
    expect(find.textContaining('student'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('student-name-continue')));
    await tester.pump();
    expect(find.text('Please enter your name'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('student-name-field')),
      '  Maya  ',
    );
    await tester.tap(find.byKey(const ValueKey('student-name-continue')));
    await tester.pumpAndSettle();

    expect(find.textContaining(', Maya'), findsOneWidget);
    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getString('timetab.profile.studentName'), 'Maya');

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(const TimeTabApp());
    await tester.pumpAndSettle();

    expect(find.text('What should we call you?'), findsNothing);
    expect(find.textContaining(', Maya'), findsOneWidget);
  });

  testWidgets('shows the student timetable dashboard', (tester) async {
    await tester.pumpWidget(const TimeTabApp());
    await tester.pumpAndSettle();

    expect(find.text('TimeTab'), findsOneWidget);
    expect(find.textContaining(', Alex'), findsOneWidget);
    expect(find.text('Dashboard'), findsWidgets);
    expect(find.text('Week'), findsNothing);
    expect(find.text('Build your timetable'), findsOneWidget);
  });

  testWidgets('opens the add class form', (tester) async {
    await tester.pumpWidget(const TimeTabApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('List'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('add-class-button')));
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
    await tester.ensureVisible(
      find.byKey(const ValueKey('subject-color-Purple')),
    );
    await tester.pumpAndSettle();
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
    await tester.tap(find.byKey(const ValueKey('add-class-button')));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(0), 'Design Lab');
    await tester.enterText(find.byType(TextFormField).at(1), 'Room 8');
    await tester.enterText(find.byType(TextFormField).at(2), 'Prof. Santos');
    // Dismiss the keyboard so the sheet can scroll to the button.
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump();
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

    expect(find.text('Week'), findsOneWidget);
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

  test('finds the class in progress or the next one this week', () {
    ScheduleItem item(String id, int day, int start, int end) => ScheduleItem(
      id: id,
      title: id,
      room: '',
      instructor: '',
      dayIndex: day,
      startMinute: start,
      endMinute: end,
      color: const Color(0xFF2563EB),
    );
    // Wednesday 2026-08-19, 9:30 AM.
    final now = DateTime(2026, 8, 19, 9, 30);
    final items = [
      item('early', 2, 420, 480),
      item('current', 2, 540, 600),
      item('friday', 4, 480, 540),
    ];

    final current = nextUpcomingClass(items, now: now)!;
    expect(current.item.id, 'current');
    expect(current.daysAhead, 0);
    expect(isScheduleInProgress(current.item, now: now), isTrue);

    final later = nextUpcomingClass(items, now: DateTime(2026, 8, 19, 18))!;
    expect(later.item.id, 'friday');
    expect(later.daysAhead, 2);

    final nextWeek = nextUpcomingClass([
      items.first,
    ], now: DateTime(2026, 8, 19, 18))!;
    expect(nextWeek.daysAhead, 7);
  });

  testWidgets('adds one class to several days at once', (tester) async {
    await tester.pumpWidget(const TimeTabApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('List'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mon'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('add-class-button')));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(0), 'Calculus');
    await tester.tap(find.text('Wed').last);
    await tester.tap(find.text('Fri').last);
    await tester.pump();
    await tester.ensureVisible(find.text('Add 3 classes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add 3 classes'));
    await tester.pumpAndSettle();

    final preferences = await SharedPreferences.getInstance();
    final saved = preferences.getString('timetab.schedule.items')!;
    expect(RegExp('Calculus').allMatches(saved), hasLength(3));
    expect(find.text('Calculus'), findsOneWidget);
  });

  testWidgets('swipes a class away and can undo', (tester) async {
    setStoredScheduleItems(
      '[{"id":"swipe-me","title":"Biology","room":"Lab 4","instructor":"Ms. Cruz","dayIndex":3,"startMinute":480,"endMinute":540,"color":4283217777}]',
    );

    await tester.pumpWidget(const TimeTabApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('List'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Thu'));
    await tester.pumpAndSettle();

    await tester.drag(find.text('Biology'), const Offset(-600, 0));
    await tester.pumpAndSettle();

    expect(find.text('Biology'), findsNothing);
    expect(find.text('Biology deleted'), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('Biology'), findsOneWidget);
  });

  testWidgets('dashboard shows up next card and today list', (tester) async {
    final today = DateTime.now().weekday - 1;
    setStoredScheduleItems(
      '[{"id":"all-day","title":"Long Study Block","room":"Library","instructor":"","dayIndex":$today,"startMinute":0,"endMinute":1439,"color":4283217777}]',
    );

    await tester.pumpWidget(const TimeTabApp());
    await tester.pumpAndSettle();

    expect(find.text('NOW'), findsOneWidget);
    expect(find.text('Today at a glance'), findsOneWidget);
    expect(find.text('Long Study Block'), findsNWidgets(2));
  });

  testWidgets('sets a reminder for all classes at once', (tester) async {
    setStoredScheduleItems(
      '[{"id":"one","title":"Biology","room":"Lab 4","instructor":"","dayIndex":1,"startMinute":480,"endMinute":540,"color":4283217777},{"id":"two","title":"History","room":"","instructor":"","dayIndex":3,"startMinute":600,"endMinute":660,"color":4283217777,"reminderMinutesBefore":5}]',
    );

    await tester.pumpWidget(const TimeTabApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('More options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reminders for all classes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('15 minutes before'));
    await tester.pumpAndSettle();

    final preferences = await SharedPreferences.getInstance();
    final saved = preferences.getString('timetab.schedule.items')!;
    expect(
      RegExp('"reminderMinutesBefore":15').allMatches(saved),
      hasLength(2),
    );
  });
}

void setStoredScheduleItems(String value) {
  SharedPreferences.setMockInitialValues({
    'timetab.profile.studentName': 'Alex',
    'timetab.schedule.items': value,
  });
}
