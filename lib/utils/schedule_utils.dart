import '../constants.dart';
import '../models/schedule_item.dart';
import '../models/term_settings.dart';
import '../models/time_range.dart';
import 'time_formatting.dart';

int currentSchoolDayIndex() {
  return DateTime.now().weekday - 1;
}

bool isSchedulePast(ScheduleItem item, {DateTime? now}) {
  final currentTime = now ?? DateTime.now();
  final currentMinute = minutes(currentTime.hour, currentTime.minute);

  return item.dayIndex == currentTime.weekday - 1 &&
      item.endMinute <= currentMinute;
}

List<int> weekdayIndexesStartingAt(int firstDayIndex) {
  final dayCount = weekdayNames.length;
  final normalizedFirstDayIndex = firstDayIndex % dayCount;

  return [
    for (var offset = 0; offset < dayCount; offset++)
      (normalizedFirstDayIndex + offset) % dayCount,
  ];
}

/// Week A and Week B classes never meet in the same week, so they cannot
/// clash with each other even at the same time.
bool canMeetInSameWeek(WeekPattern a, WeekPattern b) =>
    a == WeekPattern.everyWeek || b == WeekPattern.everyWeek || a == b;

Set<String> conflictingItemIds(List<ScheduleItem> items) {
  final conflicts = <String>{};

  for (var i = 0; i < items.length; i++) {
    for (var j = i + 1; j < items.length; j++) {
      final first = items[i];
      final second = items[j];
      final overlaps =
          first.dayIndex == second.dayIndex &&
          canMeetInSameWeek(first.weekPattern, second.weekPattern) &&
          first.startMinute < second.endMinute &&
          second.startMinute < first.endMinute;

      if (overlaps) {
        conflicts
          ..add(first.id)
          ..add(second.id);
      }
    }
  }

  return conflicts;
}

List<TimeRange> overlapSegmentsForItem(
  ScheduleItem item,
  List<ScheduleItem> items,
) {
  final segments = <TimeRange>[];

  for (final other in items) {
    if (other.id == item.id ||
        other.dayIndex != item.dayIndex ||
        !canMeetInSameWeek(item.weekPattern, other.weekPattern)) {
      continue;
    }

    final startMinute = item.startMinute > other.startMinute
        ? item.startMinute
        : other.startMinute;
    final endMinute = item.endMinute < other.endMinute
        ? item.endMinute
        : other.endMinute;

    if (startMinute < endMinute) {
      segments.add(TimeRange(startMinute: startMinute, endMinute: endMinute));
    }
  }

  segments.sort((a, b) => a.startMinute.compareTo(b.startMinute));

  final mergedSegments = <TimeRange>[];
  for (final segment in segments) {
    if (mergedSegments.isEmpty ||
        segment.startMinute > mergedSegments.last.endMinute) {
      mergedSegments.add(segment);
      continue;
    }

    if (segment.endMinute > mergedSegments.last.endMinute) {
      final previous = mergedSegments.removeLast();
      mergedSegments.add(
        TimeRange(
          startMinute: previous.startMinute,
          endMinute: segment.endMinute,
        ),
      );
    }
  }

  return mergedSegments;
}

bool isScheduleInProgress(ScheduleItem item, {DateTime? now}) {
  final currentTime = now ?? DateTime.now();
  final currentMinute = minutes(currentTime.hour, currentTime.minute);

  return item.dayIndex == currentTime.weekday - 1 &&
      item.startMinute <= currentMinute &&
      currentMinute < item.endMinute;
}

/// Week number used for Week A / Week B, counted in whole weeks from the
/// Monday of the term start (or a fixed Monday when no term is set).
int weekNumberFor(DateTime date, TermSettings term) {
  DateTime mondayOf(DateTime day) {
    final d = dateOnly(day);
    return DateTime(d.year, d.month, d.day - (d.weekday - DateTime.monday));
  }

  final anchor = mondayOf(term.startDate ?? DateTime(2024, 1, 1));
  final days = mondayOf(date).difference(anchor).inHours / 24;
  return (days / 7).round();
}

/// Whether [item] meets on the calendar [date], taking the term dates,
/// holidays and Week A/B into account.
bool occursOn(ScheduleItem item, DateTime date, TermSettings term) {
  if (item.dayIndex != date.weekday - 1 ||
      term.isHoliday(date) ||
      term.isBeforeTerm(date) ||
      term.isAfterTerm(date)) {
    return false;
  }
  final isWeekA = weekNumberFor(date, term).isEven;
  return switch (item.weekPattern) {
    WeekPattern.everyWeek => true,
    WeekPattern.weekA => isWeekA,
    WeekPattern.weekB => !isWeekA,
  };
}

/// "Week A" or "Week B" for [date].
String weekLabelFor(DateTime date, TermSettings term) =>
    weekNumberFor(date, term).isEven ? 'Week A' : 'Week B';

class UpcomingClass {
  const UpcomingClass({
    required this.item,
    required this.daysAhead,
    required this.date,
  });

  final ScheduleItem item;

  /// 0 = today, 1 = tomorrow, and so on.
  final int daysAhead;

  /// The calendar day of this occurrence.
  final DateTime date;
}

/// How far ahead to look for the next class: long enough to cover
/// alternating weeks and a holiday break.
const upcomingSearchDays = 60;

/// The class happening now, or the next one coming up.
UpcomingClass? nextUpcomingClass(
  List<ScheduleItem> items, {
  DateTime? now,
  TermSettings term = TermSettings.empty,
}) {
  if (items.isEmpty) {
    return null;
  }
  final currentTime = now ?? DateTime.now();
  final today = dateOnly(currentTime);
  final currentMinute = minutes(currentTime.hour, currentTime.minute);

  for (var offset = 0; offset <= upcomingSearchDays; offset++) {
    final date = DateTime(today.year, today.month, today.day + offset);
    final dayItems = items.where((item) => occursOn(item, date, term)).toList()
      ..sort((a, b) => a.startMinute.compareTo(b.startMinute));
    for (final item in dayItems) {
      if (offset == 0 && item.endMinute <= currentMinute) {
        continue;
      }
      return UpcomingClass(item: item, daysAhead: offset, date: date);
    }
  }
  return null;
}

/// Hours shown in the weekly grid: the default school day, stretched so
/// early-morning and evening classes are never cut off.
({int startHour, int endHour}) gridHourRange(List<ScheduleItem> items) {
  var startHour = gridStartHour;
  var endHour = gridEndHour;
  for (final item in items) {
    final firstHour = item.startMinute ~/ minutesPerHour;
    final lastHour = (item.endMinute - 1) ~/ minutesPerHour;
    if (firstHour < startHour) {
      startHour = firstHour;
    }
    if (lastHour > endHour) {
      endHour = lastHour;
    }
  }
  return (startHour: startHour.clamp(0, 23), endHour: endHour.clamp(0, 23));
}

/// Classes in [others] that overlap a class on [dayIndex] from
/// [startMinute] to [endMinute], ignoring the class with [ignoreId].
List<ScheduleItem> clashingItems({
  required List<ScheduleItem> others,
  required int dayIndex,
  required int startMinute,
  required int endMinute,
  String? ignoreId,
  WeekPattern weekPattern = WeekPattern.everyWeek,
}) {
  return others
      .where(
        (other) =>
            other.id != ignoreId &&
            other.dayIndex == dayIndex &&
            canMeetInSameWeek(weekPattern, other.weekPattern) &&
            other.startMinute < endMinute &&
            startMinute < other.endMinute,
      )
      .toList()
    ..sort((a, b) => a.startMinute.compareTo(b.startMinute));
}

/// A single dated meeting of a class.
class ClassOccurrence {
  const ClassOccurrence({
    required this.item,
    required this.start,
    required this.end,
  });

  final ScheduleItem item;
  final DateTime start;
  final DateTime end;
}

/// Upcoming meetings (including one in progress), soonest first, honouring
/// holidays, term dates, and Week A/B.
List<ClassOccurrence> upcomingOccurrences(
  List<ScheduleItem> items, {
  required DateTime now,
  TermSettings term = TermSettings.empty,
  int days = 14,
  int limit = 40,
}) {
  final today = dateOnly(now);
  final occurrences = <ClassOccurrence>[];
  for (var offset = 0; offset <= days; offset++) {
    final date = DateTime(today.year, today.month, today.day + offset);
    for (final item in items) {
      if (!occursOn(item, date, term)) {
        continue;
      }
      final start = DateTime(
        date.year,
        date.month,
        date.day,
        0,
        item.startMinute,
      );
      final end = DateTime(date.year, date.month, date.day, 0, item.endMinute);
      if (end.isAfter(now)) {
        occurrences.add(ClassOccurrence(item: item, start: start, end: end));
      }
    }
  }
  occurrences.sort((a, b) => a.start.compareTo(b.start));
  return occurrences.take(limit).toList();
}
