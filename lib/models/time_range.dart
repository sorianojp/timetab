class TimeRange {
  const TimeRange({required this.startMinute, required this.endMinute});

  final int startMinute;
  final int endMinute;

  int get durationMinutes => endMinute - startMinute;

  bool overlaps(int start, int end) => startMinute < end && start < endMinute;
}
