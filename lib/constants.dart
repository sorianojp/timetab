import 'package:flutter/material.dart';

const appTitle = 'TimeTab';

const scheduleStorageKey = 'timetab.schedule.items';
const darkModeStorageKey = 'timetab.settings.darkMode';
const studentNameStorageKey = 'timetab.profile.studentName';
const termStorageKey = 'timetab.term';
const exactAlarmPromptedStorageKey = 'timetab.settings.exactAlarmPrompted';
const removedDemoScheduleIds = {
  'math-mon',
  'science-mon',
  'english-tue',
  'history-wed',
  'pe-fri',
  'grid-class',
  'first',
  'second',
};

const weekdayNames = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];
const weekdayShortNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const monthShortNames = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

const gridTimeColumnWidth = 70.0;
const gridDayColumnWidth = 150.0;
const gridHeaderHeight = 48.0;
const gridRowHeight = 88.0;
const gridStartHour = 7;
const gridEndHour = 19;

const defaultClassStartHour = 8;
const defaultClassEndHour = 9;
const minutesPerHour = 60;
const minutesPerDay = 24 * minutesPerHour;
const defaultClassColor = Color(0xFF2563EB);
const classColorOptions = <Color>[
  Color(0xFF2563EB),
  Color(0xFF0F766E),
  Color(0xFF16A34A),
  Color(0xFFCA8A04),
  Color(0xFFEA580C),
  Color(0xFFDC2626),
  Color(0xFF9333EA),
  Color(0xFFDB2777),
];
const classColorNames = <String>[
  'Blue',
  'Teal',
  'Green',
  'Gold',
  'Orange',
  'Red',
  'Purple',
  'Pink',
];
const reminderMinuteOptions = <int>[0, 5, 10, 15, 30, 60];

String reminderOptionLabel(int minutesBefore) {
  if (minutesBefore == 0) {
    return 'Off';
  }
  if (minutesBefore == 60) {
    return '1 hour before';
  }
  return '$minutesBefore minutes before';
}

/// "1 class" or "3 classes".
String classCount(int count) => count == 1 ? '1 class' : '$count classes';
