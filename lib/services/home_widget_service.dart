import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';

import '../models/schedule_item.dart';
import '../models/term_settings.dart';
import '../utils/schedule_utils.dart';

/// Feeds the Android home screen widget with upcoming classes.
class NextClassWidgetService {
  const NextClassWidgetService._();

  static const androidName = 'NextClassWidgetProvider';

  static bool get isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// The JSON the widget reads: upcoming occurrences with epoch-millisecond
  /// start/end times, so the widget can choose the right one by itself.
  static String encodeUpcoming(List<ClassOccurrence> occurrences) {
    return jsonEncode([
      for (final occurrence in occurrences)
        {
          'title': occurrence.item.title,
          'room': occurrence.item.room,
          'start': occurrence.start.millisecondsSinceEpoch,
          'end': occurrence.end.millisecondsSinceEpoch,
          'color': occurrence.item.color.toARGB32(),
        },
    ]);
  }

  /// Saves the next two weeks of classes and schedules a widget refresh at
  /// every class start and end. Safe to call often; never throws.
  static Future<void> update(
    List<ScheduleItem> items, {
    TermSettings term = TermSettings.empty,
  }) async {
    if (!isSupported) {
      return;
    }
    try {
      final now = DateTime.now();
      final occurrences = upcomingOccurrences(items, now: now, term: term);
      await HomeWidget.saveWidgetData<String>(
        'upcoming',
        encodeUpcoming(occurrences),
      );
      await HomeWidget.updateWidget(androidName: androidName);
      final refreshTimes = <DateTime>{
        for (final occurrence in occurrences) ...[
          occurrence.start,
          occurrence.end,
        ],
      }.where((time) => time.isAfter(now)).toList()..sort();
      await HomeWidget.scheduleWidgetUpdates(
        refreshTimes,
        androidName: androidName,
      );
    } catch (_) {
      // The widget is optional; never let it break the app.
    }
  }

  /// Whether the launcher can add the widget from inside the app.
  static Future<bool> canPin() async {
    if (!isSupported) {
      return false;
    }
    try {
      return await HomeWidget.isRequestPinWidgetSupported() ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Asks the launcher to add the widget to the home screen.
  static Future<void> pin() =>
      HomeWidget.requestPinWidget(androidName: androidName);
}
