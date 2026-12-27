import 'package:flutter/material.dart';

import '../constants.dart';
import '../models/schedule_item.dart';
import '../services/class_alarm_service.dart';
import 'line_icon.dart';
import 'subject_picture.dart';

enum ClassAction { edit, delete }

/// Everything about one class, and what can be done with it.
Future<ClassAction?> showClassSheet(BuildContext context, ScheduleItem item) =>
    showModalBottomSheet<ClassAction>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => _ClassSheet(item),
    );

class _ClassSheet extends StatelessWidget {
  const _ClassSheet(this.item);

  final ScheduleItem item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    void close(ClassAction action) => Navigator.of(context).pop(action);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            spacing: 16,
            children: [
              SubjectPicture(title: item.title, color: item.color, size: 64),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.title, style: theme.textTheme.headlineSmall),
                    Text(
                      weekdayNames[item.dayIndex],
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          InfoLine(Glyph.clock, '${item.timeRange} (${item.durationLabel})'),
          if (item.room.isNotEmpty) InfoLine(Glyph.pin, item.room),
          if (item.instructor.isNotEmpty)
            InfoLine(Glyph.person, item.instructor),
          if (item.weekPattern != WeekPattern.everyWeek)
            InfoLine(Glyph.repeat, '${item.weekPattern.label} only'),
          InfoLine(
            ClassAlarmService.ringsFor(item) ? Glyph.alarm : Glyph.bell,
            ClassAlarmService.ringsFor(item)
                ? 'Alarm ${item.reminderLabel}'
                : item.reminderMinutesBefore > 0
                ? 'Reminder ${item.reminderLabel}'
                : 'No reminder',
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () => close(ClassAction.edit),
            child: const Text('Edit'),
          ),
          const SizedBox(height: 8),
          TextButton(
            style: TextButton.styleFrom(
              backgroundColor: colors.errorContainer,
              foregroundColor: colors.onErrorContainer,
            ),
            onPressed: () => close(ClassAction.delete),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}

/// One fact with a small icon in front.
class InfoLine extends StatelessWidget {
  const InfoLine(this.icon, this.text, {super.key});

  final Glyph icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 10,
        children: [
          LineIcon(icon, size: 20, color: theme.colorScheme.onSurfaceVariant),
          Expanded(child: Text(text, style: theme.textTheme.bodyMedium)),
        ],
      ),
    );
  }
}
