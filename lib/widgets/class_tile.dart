import 'package:flutter/material.dart';

import '../models/schedule_item.dart';
import '../services/class_alarm_service.dart';
import 'info_pill.dart';
import 'line_icon.dart';
import 'subject_picture.dart';

/// A class in a list.
class ClassTile extends StatelessWidget {
  const ClassTile({
    super.key,
    required this.item,
    required this.onTap,
    this.hasConflict = false,
    this.isPast = false,
    this.inProgress = false,
    this.highlighted = false,
    this.showTeacher = false,
  });

  final ScheduleItem item;
  final VoidCallback onTap;
  final bool hasConflict;
  final bool isPast;
  final bool inProgress;

  /// Its reminder was just tapped.
  final bool highlighted;
  final bool showTeacher;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final rings = ClassAlarmService.ringsFor(item);
    final where = [
      if (item.room.isNotEmpty) item.room,
      if (showTeacher && item.instructor.isNotEmpty) item.instructor,
    ].join(' · ');
    final pills = [
      if (inProgress) const InfoPill(icon: Glyph.clock, label: 'Now'),
      if (item.weekPattern != WeekPattern.everyWeek)
        InfoPill(icon: Glyph.repeat, label: item.weekPattern.label),
      if (hasConflict)
        const InfoPill(icon: Glyph.alert, label: 'Conflict', danger: true),
    ];
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      tileColor: highlighted ? colors.primaryContainer : null,
      onTap: onTap,
      leading: SubjectPicture(
        title: item.title,
        color: item.color,
        done: isPast,
      ),
      title: Text(item.title),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(item.timeRange),
          if (where.isNotEmpty) Text(where),
          if (pills.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6, bottom: 2),
              child: Wrap(spacing: 6, runSpacing: 6, children: pills),
            ),
        ],
      ),
      trailing: item.reminderMinutesBefore > 0
          ? Tooltip(
              message: '${rings ? 'Alarm' : 'Reminder'} ${item.reminderLabel}',
              child: LineIcon(
                rings ? Glyph.alarm : Glyph.bell,
                size: 18,
                color: colors.onSurfaceVariant,
              ),
            )
          : null,
    );
  }
}
