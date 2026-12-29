// Generates store screenshots from the real app with demo data.
//
//   flutter test tool/store_screenshots_test.dart --update-goldens
//
// Output: store/screenshots/{android,ios,ios-medium}/*.png
// Not part of the normal test run (it lives outside test/).
// ignore_for_file: invalid_use_of_visible_for_testing_member
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timetab/main.dart';
import 'package:timetab/models/schedule_item.dart';
import 'package:timetab/screens/scan_schedule_page.dart';
import 'package:timetab/services/schedule_ocr_service.dart';

import 'plain_png.dart';

const _sizes = {
  // Google Play phone screenshot, 9:16.
  'android': Size(1080, 1920),
  // App Store 6.7" iPhone.
  'ios': Size(1290, 2796),
  // App Store 6.3" iPhone. App Store Connect asks for this size.
  'ios-medium': Size(1206, 2622),
};

class _FakeOcr extends ScheduleOcrService {
  const _FakeOcr();

  @override
  Future<List<String>> recognizeRows(String imagePath) async => const [
    'IT 101   Intro to Computing   MWF   8:00-9:00 AM   Rm 301   Mr. Juan Cruz',
    'MATH 102   Calculus   TTh   9:30-11:00 AM   Rm 204   Dr. Ana Reyes',
    'CS 110   Programming   MW   1:00-2:30 PM   CL 2   Engr. Paolo Lim',
  ];
}

Future<void> _loadFonts() async {
  final font = FontLoader('GoogleSans');
  for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
    font.addFont(rootBundle.load('assets/fonts/GoogleSans-$weight.ttf'));
  }
  await font.load();
  final flutterRoot =
      Platform.environment['FLUTTER_ROOT'] ??
      File(
        Platform.resolvedExecutable,
      ).parent.parent.parent.parent.parent.parent.path;
  final iconFile = File(
    '$flutterRoot/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  );
  if (iconFile.existsSync()) {
    final icons = FontLoader('MaterialIcons')
      ..addFont(Future.value(ByteData.sublistView(iconFile.readAsBytesSync())));
    await icons.load();
  }
}

String _demoItems() {
  final now = DateTime.now();
  final today = now.weekday - 1;
  final nowMinute = now.hour * 60 + now.minute;
  // A class in progress today keeps the dashboard lively whenever this runs.
  // Literature moves on a Tuesday, so it does not clash with that class.
  final start = (nowMinute - 25).clamp(0, 1300);
  String entry(
    String id,
    String title,
    String room,
    String teacher,
    int day,
    int startMinute,
    int endMinute,
    int color, {
    int reminder = 10,
    int pattern = 0,
  }) =>
      '{"id":"$id","title":"$title","room":"$room","instructor":"$teacher",'
      '"dayIndex":$day,"startMinute":$startMinute,"endMinute":$endMinute,'
      '"color":$color,"reminderMinutesBefore":$reminder,"weekPattern":$pattern}';

  return '[${[entry('a', 'Data Structures', 'CL 3', 'Engr. Paolo Lim', today, start, start + 90, 0xFF2563EB), entry('b', 'Calculus', 'Rm 204', 'Dr. Ana Reyes', today, (start + 120).clamp(0, 1380), (start + 210).clamp(0, 1439), 0xFF0F766E), entry('c', 'Intro to Computing', 'Rm 301', 'Mr. Juan Cruz', 0, 480, 540, 0xFF9333EA), entry('d', 'Intro to Computing', 'Rm 301', 'Mr. Juan Cruz', 2, 480, 540, 0xFF9333EA), entry('e', 'Intro to Computing', 'Rm 301', 'Mr. Juan Cruz', 4, 480, 540, 0xFF9333EA), entry('f', 'Physics Lab', 'Lab 2', 'Dr. Lee', 2, 780, 960, 0xFFEA580C, reminder: 15, pattern: 1), entry('g', 'Chemistry Lab', 'Lab 4', 'Ms. Cruz', 2, 780, 960, 0xFFDB2777, reminder: 15, pattern: 2), entry('h', 'Literature', 'Rm 110', 'Mr. Santos', today == 1 ? 4 : 1, 600, 690, 0xFFCA8A04), entry('i', 'Physical Education', 'Gym', 'Coach Ramos', 3, 420, 540, 0xFF16A34A)].join(',')}]';
}

void main() {
  tearDownAll(() async {
    if (!autoUpdateGoldenFiles) return;
    for (final platform in _sizes.keys) {
      for (final file in Directory('store/screenshots/$platform').listSync()) {
        if (!file.path.endsWith('.png')) continue;
        final codec = await ui.instantiateImageCodec(
          File(file.path).readAsBytesSync(),
        );
        await writePlainPng(file.path, (await codec.getNextFrame()).image);
      }
    }
  });

  for (final MapEntry(key: platform, value: size) in _sizes.entries) {
    testWidgets('store screenshots ($platform)', (tester) async {
      await _loadFonts();
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({
        'timetab.profile.studentName': 'Alex',
        'timetab.schedule.items': _demoItems(),
        'timetab.term':
            // No last day, so there are classes whenever this runs.
            '{"startDate":"2026-08-17","holidays":[]}',
      });

      Future<void> shot(String name) => expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('../store/screenshots/$platform/$name.png'),
      );

      await tester.pumpWidget(const TimeTabApp());
      await tester.pumpAndSettle();
      await shot('1_dashboard');

      await tester.tap(find.text('Classes'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Wed'));
      await tester.pumpAndSettle();
      await shot('2_list');

      await tester.tap(find.text('Week'));
      await tester.pumpAndSettle();
      await shot('3_grid');

      final navigator = tester.state<NavigatorState>(
        find.byType(Navigator).first,
      );
      navigator.push(
        MaterialPageRoute<List<ScheduleItem>>(
          builder: (context) => const ScanSchedulePage(
            imagePath: 'demo.png',
            existingItems: [],
            ocrService: _FakeOcr(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await shot('4_scan');
      navigator.pop();
      await tester.pumpAndSettle();

      await tester.tap(find.text('Today'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Share as image'));
      await tester.pumpAndSettle();
      await shot('5_share');
    });
  }
}
