import '../constants.dart';

int minutes(int hour, int minute) => hour * minutesPerHour + minute;

String formatHour(int hour) {
  final period = hour >= 12 ? 'PM' : 'AM';
  final hour12 = hour % 12 == 0 ? 12 : hour % 12;
  return '$hour12 $period';
}

String formatMinute(int minuteOfDay) {
  final hour = minuteOfDay ~/ minutesPerHour;
  final minute = minuteOfDay % minutesPerHour;
  final period = hour >= 12 ? 'PM' : 'AM';
  final hour12 = hour % 12 == 0 ? 12 : hour % 12;
  final minuteText = minute.toString().padLeft(2, '0');
  return '$hour12:$minuteText $period';
}
