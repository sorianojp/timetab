import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timetab/main.dart';
import 'package:timetab/models/schedule_item.dart';
import 'package:timetab/services/timetable_backup.dart';
import 'package:timetab/utils/schedule_utils.dart';
import 'package:timetab/utils/time_formatting.dart';

ScheduleItem item(
  String id, {
  int day = 0,
  int start = 480,
  int end = 540,
  int reminder = 0,
}) => ScheduleItem(
  id: id,
  title: 'Class $id',
  room: 'Room 1',
  instructor: '',
  dayIndex: day,
  startMinute: start,
  endMinute: end,
  color: const Color(0xFF2563EB),
  reminderMinutesBefore: reminder,
);

void main() {
  group('backup', () {
    test('round-trips every field', () {
      final items = [item('a', reminder: 15), item('b', day: 4, end: 600)];
      final restored = decodeBackup(encodeBackup(items)).items;

      expect(restored, hasLength(2));
      expect(restored.first.toJson(), items.first.toJson());
      expect(restored.last.toJson(), items.last.toJson());
    });

    test('accepts a bare list of classes', () {
      final restored = decodeBackup(
        '[{"id":"x","title":"Art","room":"","instructor":"","dayIndex":2,'
        '"startMinute":60,"endMinute":120}]',
      ).items;
      expect(restored.single.title, 'Art');
    });

    test('rejects files that are not TimeTab backups', () {
      expect(() => decodeBackup('hello'), throwsFormatException);
      expect(() => decodeBackup('{"format":"other"}'), throwsFormatException);
      expect(
        () =>
            decodeBackup('{"format":"timetab-backup","version":99,"items":[]}'),
        throwsFormatException,
      );
      expect(
        () => decodeBackup(
          '{"format":"timetab-backup","version":1,"items":[{"id":"x",'
          '"title":"Art","room":"","instructor":"","dayIndex":9,'
          '"startMinute":60,"endMinute":120}]}',
        ),
        throwsFormatException,
      );
    });

    test('names the file with the date', () {
      expect(
        backupFileName(DateTime(2026, 3, 7)),
        'timetab-backup-2026-03-07.json',
      );
    });
  });

  test('grid range stretches for early and late classes', () {
    expect(gridHourRange([]), (startHour: 7, endHour: 19));
    expect(gridHourRange([item('a', start: 6 * 60 + 30, end: 7 * 60 + 30)]), (
      startHour: 6,
      endHour: 19,
    ));
    expect(gridHourRange([item('a', start: 18 * 60, end: 21 * 60)]), (
      startHour: 7,
      endHour: 20,
    ));
  });

  test('finds clashing classes on the same day only', () {
    final others = [
      item('same-day', start: 500, end: 560),
      item('other-day', day: 1, start: 500, end: 560),
      item('back-to-back', start: 540, end: 600),
    ];
    final clashes = clashingItems(
      others: others,
      dayIndex: 0,
      startMinute: 480,
      endMinute: 540,
    );
    expect(clashes.map((c) => c.id), ['same-day']);
  });

  test('formats times with the 24-hour clock when enabled', () {
    addTearDown(() => use24HourClock = false);
    use24HourClock = true;
    expect(formatMinute(13 * 60 + 5), '13:05');
    expect(formatHour(8), '08:00');
    use24HourClock = false;
    expect(formatMinute(13 * 60 + 5), '1:05 PM');
  });

  testWidgets('editor warns about a clash but still saves', (tester) async {
    SharedPreferences.setMockInitialValues({
      'timetab.profile.studentName': 'Alex',
      'timetab.schedule.items':
          '[{"id":"bio","title":"Biology","room":"Lab 4","instructor":"",'
          '"dayIndex":0,"startMinute":480,"endMinute":540,"color":4283217777}]',
    });
    await tester.pumpWidget(const TimeTabApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Classes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mon'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('add-class-button')));
    await tester.pumpAndSettle();

    // The default new class (8:00-9:00 AM on Monday) overlaps Biology.
    expect(find.byKey(const ValueKey('clash-warning')), findsOneWidget);
    expect(find.textContaining('Clashes with Biology'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).first, 'Chemistry');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump();
    await tester.ensureVisible(find.text('Add').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add').last);
    await tester.pumpAndSettle();

    expect(find.text('Chemistry'), findsOneWidget);
    // Both classes are now flagged in the list.
    expect(find.text('Conflict'), findsNWidgets(2));
  });

  testWidgets('every screen fits a small phone with large text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(720, 1280);
    tester.view.devicePixelRatio = 2;
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    final today = DateTime.now().weekday - 1;
    SharedPreferences.setMockInitialValues({
      'timetab.profile.studentName': 'Alexandria Catherine',
      'timetab.schedule.items':
          '[{"id":"a","title":"Introduction to Computing and Programming",'
          '"room":"Engineering Building Room 301","instructor":"Prof. Maria '
          'Santos-Dela Cruz","dayIndex":$today,"startMinute":0,'
          '"endMinute":1439,"color":4283217777,"reminderMinutesBefore":15},'
          '{"id":"b","title":"PE","room":"Gym","instructor":"",'
          '"dayIndex":$today,"startMinute":420,"endMinute":450,'
          '"color":4292753960}]',
    });

    Future<void> tap(Finder finder) async {
      if (finder.evaluate().isEmpty) {
        // Further up in a list that was scrolled to its end.
        await tester.drag(
          find.byType(Scrollable).hitTestable().first,
          const Offset(0, 3000),
        );
        await tester.pumpAndSettle();
      }
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'after $finder');
    }

    /// Scrolls to the end, so everything on the page is laid out.
    Future<void> toEnd() async {
      await tester.drag(
        find.byType(Scrollable).hitTestable().first,
        const Offset(0, -3000),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }

    await tester.pumpWidget(const TimeTabApp());
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await toEnd();

    await tap(find.byTooltip('Settings'));
    await toEnd();
    await tap(find.text('Term & holidays'));
    await toEnd();
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tap(find.text('Share as image'));
    await toEnd();
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tap(find.text('Reminders for all classes'));
    await tap(find.text('Off'));
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tap(find.text('Classes'));
    await tap(find.text('PE'));
    await tap(find.text('Edit'));
    await toEnd();
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tap(find.text('Week'));
    await tap(find.byKey(const ValueKey('add-class-button')));
    await toEnd();
  });

  testWidgets('edits a class whose reminder came from a backup', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'timetab.profile.studentName': 'Alex',
      'timetab.schedule.items':
          '[{"id":"odd","title":"Odd Reminder","room":"","instructor":"",'
          '"dayIndex":0,"startMinute":480,"endMinute":540,"color":4283217777,'
          '"reminderMinutesBefore":2}]',
    });
    await tester.pumpWidget(const TimeTabApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Classes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mon'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Odd Reminder'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();

    expect(find.text('Edit class'), findsOneWidget);
    expect(find.text('2 minutes before'), findsOneWidget);
  });

  group('with one class', () {
    Future<void> open(WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({
        'timetab.profile.studentName': 'Alex',
        'timetab.schedule.items':
            '[{"id":"bio","title":"Biology","room":"Lab 4","instructor":"",'
            '"dayIndex":0,"startMinute":480,"endMinute":540,'
            '"color":4283217777}]',
      });
      await tester.pumpWidget(const TimeTabApp());
      await tester.pumpAndSettle();
    }

    Future<void> tap(WidgetTester tester, Finder finder) async {
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    testWidgets('settings show a change right away', (tester) async {
      await open(tester);
      await tap(tester, find.byTooltip('Settings'));
      await tap(tester, find.text('Your name'));
      await tester.enterText(find.byType(TextFormField), 'Maya');
      await tap(tester, find.text('Save'));
      expect(find.text('Maya'), findsOneWidget);

      await tap(tester, find.text('Reminders for all classes'));
      await tap(tester, find.text('30'));
      expect(find.text('30 minutes before'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.textContaining(', Maya'), findsOneWidget);
    });

    testWidgets('a class can ring like an alarm', (tester) async {
      await open(tester);
      await tap(tester, find.text('Classes'));
      await tap(tester, find.text('Mon'));
      await tap(tester, find.text('Biology'));
      expect(find.text('No reminder'), findsOneWidget);
      await tap(tester, find.text('Edit'));
      await tester.ensureVisible(find.text('Reminder'));
      await tester.pumpAndSettle();
      // Without a reminder there is nothing to ring.
      expect(find.text('Alarm'), findsNothing);
      await tap(tester, find.text('Reminder'));
      await tap(tester, find.text('10'));
      await tester.ensureVisible(find.text('Alarm'));
      await tester.pumpAndSettle();
      final notification = find.widgetWithText(ChoiceChip, 'Notification');
      expect(tester.widget<ChoiceChip>(notification).selected, isTrue);
      await tap(tester, find.text('Alarm'));
      expect(find.textContaining('until you stop it'), findsOneWidget);
      await tap(tester, find.text('Save'));

      expect(find.byTooltip('Alarm 10 min before'), findsOneWidget);
      final preferences = await SharedPreferences.getInstance();
      expect(
        preferences.getString('timetab.schedule.items'),
        contains('"alarm":true'),
      );
    });

    testWidgets('choosing a reminder does not reopen the keyboard', (
      tester,
    ) async {
      await open(tester);
      await tap(tester, find.text('Classes'));
      await tap(tester, find.byKey(const ValueKey('add-class-button')));
      await tester.enterText(find.byType(TextFormField).first, 'Art');
      await tester.pumpAndSettle();
      expect(tester.testTextInput.isVisible, isTrue);
      await tester.ensureVisible(find.text('Reminder'));
      await tester.pumpAndSettle();
      await tap(tester, find.text('Reminder'));
      await tap(tester, find.text('10'));
      expect(tester.testTextInput.isVisible, isFalse);
      expect(find.text('Alarm').hitTestable(), findsOneWidget);
    });

    testWidgets('settings open the privacy policy', (tester) async {
      await open(tester);
      await tap(tester, find.byTooltip('Settings'));
      await tester.scrollUntilVisible(find.text('Privacy policy'), 200);
      await tap(tester, find.text('Privacy policy'));
      expect(find.text('Photos you scan'), findsOneWidget);
    });

    testWidgets('deletes a class from its sheet', (tester) async {
      await open(tester);
      await tap(tester, find.text('Classes'));
      await tap(tester, find.text('Mon'));
      await tap(tester, find.text('Biology'));
      expect(find.text('Lab 4'), findsWidgets);
      await tap(tester, find.text('Delete'));

      expect(find.text('Biology'), findsNothing);
      expect(find.text('Biology deleted'), findsOneWidget);
    });

    testWidgets('asks before leaving a changed form', (tester) async {
      await open(tester);
      await tap(tester, find.text('Classes'));
      await tap(tester, find.byKey(const ValueKey('add-class-button')));

      // Nothing changed yet, so there is nothing to ask.
      await tap(tester, find.byTooltip('Back'));
      expect(find.text('Add a class'), findsNothing);

      await tap(tester, find.byKey(const ValueKey('add-class-button')));
      await tester.enterText(find.byType(TextFormField).first, 'Art');
      await tester.pump();
      await tap(tester, find.byTooltip('Back'));
      await tap(tester, find.text('Keep editing'));
      expect(find.text('Art'), findsOneWidget);

      await tap(tester, find.byTooltip('Back'));
      await tap(tester, find.text('Leave'));
      expect(find.text('Add a class'), findsNothing);
    });

    testWidgets('the names of the days stay above the hours', (tester) async {
      await open(tester);
      await tap(tester, find.text('Week'));
      final top = tester.getTopLeft(find.text('Mon')).dy;
      await tester.drag(
        find.byType(ListView).hitTestable(),
        const Offset(0, -300),
      );
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.text('Mon')).dy, closeTo(top, 8));
    });
  });
}
