import 'package:flutter/material.dart';

import '../constants.dart';
import '../utils/time_formatting.dart';

class ScheduleItem {
  const ScheduleItem({
    required this.id,
    required this.title,
    required this.room,
    required this.instructor,
    required this.dayIndex,
    required this.startMinute,
    required this.endMinute,
    required this.color,
    this.reminderMinutesBefore = 0,
  });

  final String id;
  final String title;
  final String room;
  final String instructor;
  final int dayIndex;
  final int startMinute;
  final int endMinute;
  final Color color;
  final int reminderMinutesBefore;

  factory ScheduleItem.fromJson(Map<String, dynamic> json) {
    return ScheduleItem(
      id: json['id'] as String,
      title: json['title'] as String,
      room: json['room'] as String,
      instructor: json['instructor'] as String,
      dayIndex: (json['dayIndex'] as num).toInt(),
      startMinute: (json['startMinute'] as num).toInt(),
      endMinute: (json['endMinute'] as num).toInt(),
      color: json['color'] is num
          ? Color((json['color'] as num).toInt())
          : defaultClassColor,
      reminderMinutesBefore: json['reminderMinutesBefore'] is num
          ? (json['reminderMinutesBefore'] as num).toInt()
          : 0,
    );
  }

  ScheduleItem copyWith({int? reminderMinutesBefore}) {
    return ScheduleItem(
      id: id,
      title: title,
      room: room,
      instructor: instructor,
      dayIndex: dayIndex,
      startMinute: startMinute,
      endMinute: endMinute,
      color: color,
      reminderMinutesBefore:
          reminderMinutesBefore ?? this.reminderMinutesBefore,
    );
  }

  int get durationMinutes => endMinute - startMinute;

  String get timeRange =>
      '${formatMinute(startMinute)} - ${formatMinute(endMinute)}';

  String get durationLabel {
    final hours = durationMinutes ~/ minutesPerHour;
    final minutes = durationMinutes % minutesPerHour;
    if (hours == 0) {
      return '${minutes}m';
    }
    if (minutes == 0) {
      return '${hours}h';
    }
    return '${hours}h ${minutes}m';
  }

  String get reminderLabel {
    if (reminderMinutesBefore <= 0) {
      return 'Off';
    }
    if (reminderMinutesBefore == 60) {
      return '1 hour before';
    }
    return '$reminderMinutesBefore min before';
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'room': room,
      'instructor': instructor,
      'dayIndex': dayIndex,
      'startMinute': startMinute,
      'endMinute': endMinute,
      'color': color.toARGB32(),
      'reminderMinutesBefore': reminderMinutesBefore,
    };
  }
}
