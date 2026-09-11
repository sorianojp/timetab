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
