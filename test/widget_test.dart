import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart' show XFile;
import 'package:shared_preferences/shared_preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';

import 'package:timetab/main.dart';
import 'package:timetab/models/schedule_item.dart';
import 'package:timetab/models/term_settings.dart';
import 'package:timetab/services/class_reminder_service.dart';
import 'package:timetab/services/timetable_backup.dart';
import 'package:timetab/utils/schedule_utils.dart';
import 'package:timetab/widgets/subject_picture.dart';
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

    expect(find.textContaining(', Alex'), findsOneWidget);
    for (final tab in ['Today', 'Classes', 'Week']) {
      expect(find.text(tab), findsOneWidget);
    }
    expect(find.text('Build your timetable'), findsOneWidget);
  });

  testWidgets('opens the add class form', (tester) async {
    await tester.pumpWidget(const TimeTabApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Classes'));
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
          .widget<PictureChoice>(
            find.byKey(const ValueKey('subject-color-Blue')),
          )
          .isChosen,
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
          .widget<PictureChoice>(
            find.byKey(const ValueKey('subject-color-Purple')),
          )
          .isChosen,
      isTrue,
    );
  });

  testWidgets('saves added classes locally and restores after reload', (
    tester,
  ) async {
    await tester.pumpWidget(const TimeTabApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Classes'));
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
    await tester.tap(find.text('Classes'));
    await tester.pumpAndSettle();

    expect(find.text('Design Lab'), findsWidgets);
  });

  testWidgets('opens the weekly grid timetable page', (tester) async {
    setStoredScheduleItems(
      '[{"id":"saved-grid-lecture","title":"Studio Methods","room":"Room 204","instructor":"Ms. Reyes","dayIndex":0,"startMinute":480,"endMinute":555,"color":4278190080}]',
    );

    await tester.pumpWidget(const TimeTabApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Week'));
    await tester.pumpAndSettle();

    expect(find.text('Your week'), findsOneWidget);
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
    await tester.tap(find.text('Classes'));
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
    await tester.tap(find.text('Week'));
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

    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dark mode'));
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

    await tester.tap(find.text('Classes'));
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
    await tester.tap(find.text('Classes'));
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

    // On the card and in the list below it.
    expect(find.text('Now'), findsNWidgets(2));
    expect(find.text('Today at a glance'), findsOneWidget);
    expect(find.text('Long Study Block'), findsNWidgets(2));
  });

  testWidgets('sets a reminder for all classes at once', (tester) async {
    setStoredScheduleItems(
      '[{"id":"one","title":"Biology","room":"Lab 4","instructor":"","dayIndex":1,"startMinute":480,"endMinute":540,"color":4283217777},{"id":"two","title":"History","room":"","instructor":"","dayIndex":3,"startMinute":600,"endMinute":660,"color":4283217777,"reminderMinutesBefore":5}]',
    );

    await tester.pumpWidget(const TimeTabApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reminders for all classes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('15'));
    await tester.pumpAndSettle();

    final preferences = await SharedPreferences.getInstance();
    final saved = preferences.getString('timetab.schedule.items')!;
    expect(
      RegExp('"reminderMinutesBefore":15').allMatches(saved),
      hasLength(2),
    );
  });

  testWidgets('reports an error when saving a class throws', (tester) async {
    SharedPreferencesStorePlatform.instance = _ThrowingSaveStore();

    await tester.pumpWidget(const TimeTabApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Classes'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('add-class-button')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'Design Lab');
    // Dismiss the keyboard so the sheet can scroll to the button.
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump();
    await tester.ensureVisible(find.text('Add').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add').last);
    await tester.pumpAndSettle();

    expect(
      find.text('Could not save your timetable on this device.'),
      findsOneWidget,
    );
  });

  testWidgets('reports an error when saving term settings throws', (
    tester,
  ) async {
    SharedPreferencesStorePlatform.instance = _ThrowingSaveStore();

    await tester.pumpWidget(const TimeTabApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Term & holidays'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(
      find.text('Could not save your timetable on this device.'),
      findsOneWidget,
    );
    expect(find.text('Term settings saved'), findsNothing);
  });

  group('restoring a backup', () {
    const saveError = 'Could not save your timetable on this device.';
    final today = DateTime.now().weekday - 1;
    // Class reminders are unsupported on Windows, so syncing them does not
    // wait for a notification plugin that tests do not have.
    final platform = TargetPlatformVariant.only(TargetPlatform.windows);

    ScheduleItem allDay(String title) => ScheduleItem(
      id: title,
      title: title,
      room: '',
      instructor: '',
      dayIndex: today,
      startMinute: 0,
      endMinute: 1439,
      color: Colors.blue,
    );

    /// Starts with Biology, then replaces it with a backup of Chemistry that
    /// also has term dates.
    Future<void> replaceFromBackup(
      WidgetTester tester,
      _ThrowingSaveStore store,
    ) async {
      final realPicker = FilePickerPlatform.instance;
      addTearDown(() => FilePickerPlatform.instance = realPicker);
      FilePickerPlatform.instance = _FakeFilePicker(
        encodeBackup([
          allDay('Chemistry'),
        ], term: TermSettings(startDate: DateTime(2020))),
      );
      SharedPreferencesStorePlatform.instance = store;

      await tester.pumpWidget(const TimeTabApp());
      await tester.pumpAndSettle();
      expect(find.text('Biology'), findsWidgets);
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Restore from backup'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Restore from backup'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Replace'));
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
    }

    Future<SharedPreferences> storedPreferences() async {
      final preferences = await SharedPreferences.getInstance();
      // Drop values that were cached but never written.
      await preferences.reload();
      return preferences;
    }

    _ThrowingSaveStore storeWithBiology(Set<String> failingKeys) =>
        _ThrowingSaveStore(
          failingKeys: failingKeys,
          items: jsonEncode([allDay('Biology').toJson()]),
        );

    for (final failingKey in ['timetab.schedule.items', 'timetab.term']) {
      testWidgets('keeps the old timetable when $failingKey cannot be saved', (
        tester,
      ) async {
        await replaceFromBackup(tester, storeWithBiology({failingKey}));

        expect(find.text(saveError), findsOneWidget);
        expect(find.text('Biology'), findsWidgets);
        expect(find.text('Chemistry'), findsNothing);
        final preferences = await storedPreferences();
        expect(
          preferences.getString('timetab.schedule.items'),
          contains('Biology'),
        );
        expect(
          preferences.getString('timetab.term') ?? '',
          isNot(contains('startDate')),
        );

        // No success message is waiting behind the error.
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();
        expect(find.text('Restored 1 class'), findsNothing);
      }, variant: platform);
    }

    testWidgets('can be undone', (tester) async {
      await replaceFromBackup(tester, storeWithBiology({}));
      expect(find.text('Restored 1 class'), findsOneWidget);
      expect(find.text('Chemistry'), findsWidgets);

      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();

      expect(find.text('Biology'), findsWidgets);
      final preferences = await storedPreferences();
      expect(
        preferences.getString('timetab.schedule.items'),
        contains('Biology'),
      );
      expect(
        preferences.getString('timetab.term'),
        isNot(contains('startDate')),
      );
    }, variant: platform);

    testWidgets('reports an error when undo cannot be saved', (tester) async {
      final store = storeWithBiology({});
      await replaceFromBackup(tester, store);

      store.failingKeys.add('timetab.term');
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();

      expect(find.text(saveError), findsOneWidget);
      expect(find.text('Chemistry'), findsWidgets);
      final preferences = await storedPreferences();
      expect(
        preferences.getString('timetab.schedule.items'),
        contains('Chemistry'),
      );
    }, variant: platform);
  });
}

/// Loads normally but throws when writing [failingKeys], like a failing
/// platform plugin.
class _ThrowingSaveStore extends InMemorySharedPreferencesStore {
  _ThrowingSaveStore({
    this.failingKeys = const {'timetab.schedule.items', 'timetab.term'},
    String? items,
  }) : super.withData({
         'flutter.timetab.profile.studentName': 'Alex',
         'flutter.timetab.schedule.items': ?items,
       });

  final Set<String> failingKeys;

  @override
  Future<bool> setValue(String valueType, String key, Object value) async {
    if (failingKeys.any((failing) => key == 'flutter.$failing')) {
      throw Exception('Storage is unavailable');
    }
    return super.setValue(valueType, key, value);
  }
}

/// Always "picks" a file with the given text.
class _FakeFilePicker extends FilePickerPlatform {
  _FakeFilePicker(this.text);

  final String text;

  @override
  Future<List<PlatformFile>> pickFiles({
    String? dialogTitle,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    Function(FilePickerStatus)? onFileLoading,
    int compressionQuality = 0,
    AndroidOptions androidOptions = const AndroidOptions(),
    DarwinOptions darwinOptions = const DarwinOptions(),
    WindowsOptions windowsOptions = const WindowsOptions(),
    LinuxOptions linuxOptions = const LinuxOptions(),
    WebOptions webOptions = const WebOptions(),
  }) async => [_FakeFile(utf8.encode(text))];
}

final class _FakeFile extends PlatformFile {
  _FakeFile(this.bytes);

  final Uint8List bytes;

  @override
  String get name => 'timetab-backup.json';

  @override
  Uri get uri => Uri.parse('memory:$name');

  @override
  XFile get xFile => XFile.fromData(bytes, name: name);

  @override
  int? lengthSync() => bytes.length;

  @override
  Future<int?> length() async => bytes.length;

  @override
  Future<Uint8List> readAsBytes() async => bytes;

  @override
  Stream<Uint8List> readAsByteStream() => Stream.value(bytes);
}

void setStoredScheduleItems(String value) {
  SharedPreferences.setMockInitialValues({
    'timetab.profile.studentName': 'Alex',
    'timetab.schedule.items': value,
  });
}
