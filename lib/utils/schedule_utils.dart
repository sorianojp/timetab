import '../constants.dart';
import '../models/schedule_item.dart';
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

Set<String> conflictingItemIds(List<ScheduleItem> items) {
  final conflicts = <String>{};

  for (var i = 0; i < items.length; i++) {
    for (var j = i + 1; j < items.length; j++) {
      final first = items[i];
      final second = items[j];
      final overlaps =
          first.dayIndex == second.dayIndex &&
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
    if (other.id == item.id || other.dayIndex != item.dayIndex) {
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

class UpcomingClass {
  const UpcomingClass({required this.item, required this.daysAhead});

  final ScheduleItem item;

  /// 0 = today, 1 = tomorrow, ... 7 = same weekday next week.
  final int daysAhead;
}

/// The class happening now, or the next one coming up within a week.
UpcomingClass? nextUpcomingClass(List<ScheduleItem> items, {DateTime? now}) {
  if (items.isEmpty) {
    return null;
  }
  final currentTime = now ?? DateTime.now();
  final todayIndex = currentTime.weekday - 1;
  final currentMinute = minutes(currentTime.hour, currentTime.minute);

  for (var offset = 0; offset <= weekdayNames.length; offset++) {
    final dayIndex = (todayIndex + offset) % weekdayNames.length;
    final dayItems = items.where((item) => item.dayIndex == dayIndex).toList()
      ..sort((a, b) => a.startMinute.compareTo(b.startMinute));
    for (final item in dayItems) {
      if (offset == 0 && item.endMinute <= currentMinute) {
        continue;
      }
      return UpcomingClass(item: item, daysAhead: offset);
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
}) {
  return others
      .where(
        (other) =>
            other.id != ignoreId &&
            other.dayIndex == dayIndex &&
            other.startMinute < endMinute &&
            startMinute < other.endMinute,
      )
      .toList()
    ..sort((a, b) => a.startMinute.compareTo(b.startMinute));
}
