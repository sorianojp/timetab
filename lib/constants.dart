import 'package:flutter/material.dart';

const appTitle = 'TimeTab';
const appFontFamily = 'Plus Jakarta Sans Variable';

const appSurfaceColor = Colors.white;
const appTextColor = Colors.black;
const appConflictColor = Color(0xFFD32F2F);
const appDarkBackgroundColor = Color(0xFF0D0D0D);
const appDarkSurfaceColor = Color(0xFF1A1A1A);

const appCardRadius = 18.0;
const appControlRadius = 14.0;
const editorSheetRadius = 28.0;
const editorSheetAnimationDuration = Duration(milliseconds: 180);

const wideLayoutBreakpoint = 880.0;
const dashboardMaxWidth = 720.0;
const desktopPageHorizontalPadding = 32.0;
const mobilePageHorizontalPadding = 16.0;
const pageTopPadding = 12.0;
// Keep the page flowing behind the floating navigation instead of ending in a
// large empty strip. The navigation remains readable because it paints its own
// Material surface.
const pageBottomPadding = 24.0;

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
