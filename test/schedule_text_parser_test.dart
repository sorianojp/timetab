import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:timetab/utils/schedule_text_parser.dart';

void main() {
  group('parseScheduleText', () {
    test('parses a registration-form row with compact day codes', () {
      final result = parseScheduleText([
        'IT 101   Intro to Computing   MWF   8:00-9:00 AM   Rm 301   Mr. Juan M. Cruz',
      ]);

      expect(result, hasLength(3));
      expect(result.map((c) => c.dayIndex), [0, 2, 4]);
      for (final entry in result) {
        expect(entry.title, 'Intro to Computing');
        expect(entry.room, 'Rm 301');
        expect(entry.instructor, 'Mr. Juan M. Cruz');
        expect(entry.startMinute, 8 * 60);
        expect(entry.endMinute, 9 * 60);
      }
    });

    test('handles TTh and a start time without AM/PM', () {
      final result = parseScheduleText([
        'Data Structures   TTh   11:30-1:00 PM   Lab 2',
      ]);

      expect(result.map((c) => c.dayIndex), [1, 3]);
      expect(result.first.startMinute, 11 * 60 + 30);
      expect(result.first.endMinute, 13 * 60);
      expect(result.first.room, 'Lab 2');
    });

    test('uses day header rows and 24-hour times', () {
      final result = parseScheduleText([
        'MONDAY',
        '13:00 - 14:30   Physics   Room 12',
        '15:00 - 16:00   Chemistry',
        'Tuesday',
        '08:00 - 09:00   Biology',
      ]);

      expect(result, hasLength(3));
      expect(result[0].title, 'Physics');
      expect(result[0].dayIndex, 0);
      expect(result[0].startMinute, 13 * 60);
      expect(result[1].title, 'Chemistry');
      expect(result[1].dayIndex, 0);
      expect(result[2].title, 'Biology');
      expect(result[2].dayIndex, 1);
    });

    test('parses day names and ranges', () {
      final result = parseScheduleText([
        'Mon, Wed 1:00-2:30 Calculus',
        'Mon-Fri 7:30am-8:00am Homeroom',
      ]);

      final calculus = result.where((c) => c.title == 'Calculus').toList();
      expect(calculus.map((c) => c.dayIndex), [0, 2]);
      expect(calculus.first.startMinute, 13 * 60);
      expect(calculus.first.endMinute, 14 * 60 + 30);

      final homeroom = result.where((c) => c.title == 'Homeroom').toList();
      expect(homeroom.map((c) => c.dayIndex), [0, 1, 2, 3, 4]);
    });

    test('supports lecture and lab times on one row', () {
      final result = parseScheduleText([
        'CS 102   Programming   MW 9:00-10:00 AM   F 1:00-4:00 PM',
      ]);

      expect(result, hasLength(3));
      expect(result[2].dayIndex, 4);
      expect(result[2].startMinute, 13 * 60);
      expect(result[2].endMinute, 16 * 60);
    });

    test('repairs "Rm" misread as "Rrn" by OCR', () {
      final result = parseScheduleText([
        'MATH 102   Calculus   TTh   9:30-11:00 AM   Rrn 204   Dr. Ana Reyes',
      ]);
      expect(result.first.room, 'Rm 204');
      expect(result.first.title, 'Calculus');
    });

    test('ignores rows without a time range', () {
      expect(
        parseScheduleText(['Student Name: Juan', 'Units 1-3', 'Total 21']),
        isEmpty,
      );
    });
  });

  test('keeps the room number when the scan splits it from "Rm"', () {
    final classes = parseScheduleText([
      'IT 101   Intro to Computing   MWF   8:00-9:00 AM   Rm   301   Mr. Juan Cruz',
      'MATH 102   Calculus   Rm   9:30-11:00 AM   TTh',
    ]);

    expect(
      classes.where((c) => c.title == 'Intro to Computing').first.room,
      'Rm 301',
    );
    final calculus = classes.where((c) => c.title == 'Calculus').first;
    expect(calculus.startMinute, 9 * 60 + 30);
    expect(calculus.endMinute, 11 * 60);
  });

  test('groupLinesIntoRows merges cells on the same line', () {
    final rows = groupLinesIntoRows([
      const OcrLine('8:00-9:00 AM', Rect.fromLTWH(300, 102, 80, 20)),
      const OcrLine('Math', Rect.fromLTWH(10, 100, 60, 20)),
      const OcrLine('Science', Rect.fromLTWH(10, 140, 60, 20)),
      const OcrLine('MWF', Rect.fromLTWH(200, 98, 40, 20)),
    ]);

    expect(rows, ['Math   MWF   8:00-9:00 AM', 'Science']);
  });
}
