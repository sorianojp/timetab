import '../constants.dart';

int minutes(int hour, int minute) => hour * minutesPerHour + minute;

/// Mirrors the device's 24-hour clock setting. Updated by the app shell from
/// [MediaQueryData.alwaysUse24HourFormat] whenever it changes.
bool use24HourClock = false;

String formatHour(int hour) {
  if (use24HourClock) {
    return '${hour.toString().padLeft(2, '0')}:00';
  }
  final period = hour >= 12 ? 'PM' : 'AM';
  final hour12 = hour % 12 == 0 ? 12 : hour % 12;
  return '$hour12 $period';
}

String formatMinute(int minuteOfDay) {
  final hour = minuteOfDay ~/ minutesPerHour;
  final minute = minuteOfDay % minutesPerHour;
  if (use24HourClock) {
    return '${hour.toString().padLeft(2, '0')}:'
        '${minute.toString().padLeft(2, '0')}';
  }
  final period = hour >= 12 ? 'PM' : 'AM';
  final hour12 = hour % 12 == 0 ? 12 : hour % 12;
  final minuteText = minute.toString().padLeft(2, '0');
  return '$hour12:$minuteText $period';
}

/// Short human duration, e.g. "25 min", "1h", "1h 10m".
String formatDuration(int totalMinutes) {
  final hours = totalMinutes ~/ minutesPerHour;
  final minutes = totalMinutes % minutesPerHour;
  if (hours == 0) {
    return '$minutes min';
  }
  if (minutes == 0) {
    return '${hours}h';
  }
  return '${hours}h ${minutes}m';
}
