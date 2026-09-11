import 'package:flutter/material.dart';

import '../constants.dart';
import '../models/schedule_item.dart';
import '../utils/schedule_utils.dart';
import 'info_pill.dart';

class OverviewColumn extends StatelessWidget {
  const OverviewColumn({
    super.key,
    required this.studentName,
    required this.todayItems,
    required this.nextClass,
    required this.conflictingIds,
    required this.weeklyClassCount,
    required this.weeklyMinutes,
  });

  final String studentName;
  final List<ScheduleItem> todayItems;
  final ScheduleItem? nextClass;
  final Set<String> conflictingIds;
  final int weeklyClassCount;
  final int weeklyMinutes;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Hi, $studentName',
          style: theme.textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.w800,
            color: colors.onSurface,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          _headlineText,
          style: theme.textTheme.bodyLarge?.copyWith(
            color: colors.onSurface.withValues(alpha: 0.72),
          ),
        ),
        const SizedBox(height: 18),
        _NextClassCard(nextClass: nextClass),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _MetricCard(
                icon: Icons.today_outlined,
                label: 'Today',
                value: '${todayItems.length}',
                helper: todayItems.length == 1 ? 'class' : 'classes',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _MetricCard(
                icon: Icons.menu_book_outlined,
                label: 'Week',
                value: '$weeklyClassCount',
                helper: 'classes',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _MetricCard(
                icon: Icons.schedule_outlined,
                label: 'Hours',
                value: (weeklyMinutes / minutesPerHour).toStringAsFixed(1),
                helper: 'planned',
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _TodayList(items: todayItems, conflictingIds: conflictingIds),
      ],
    );
  }

  String get _headlineText {
    if (todayItems.isEmpty) {
      return 'No classes today. Use the open space to plan, review, or rest.';
    }
    return 'Your day is lined up. Check the next class, room, and teacher at a glance.';
  }
}

class _NextClassCard extends StatelessWidget {
  const _NextClassCard({required this.nextClass});

  final ScheduleItem? nextClass;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final item = nextClass;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(appCardRadius),
        border: Border.all(color: colors.onSurface.withValues(alpha: 0.18)),
      ),
      child: item == null
          ? Row(
              children: [
                Icon(Icons.check_circle_outline, color: colors.onSurface),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'All done for today',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: colors.onSurface,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Next class',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: colors.onSurface,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  item.title,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: colors.onSurface,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    InfoPill(icon: Icons.access_time, label: item.timeRange),
                    InfoPill(icon: Icons.place_outlined, label: item.room),
                    if (item.reminderMinutesBefore > 0)
                      InfoPill(
                        icon: Icons.notifications_active_outlined,
                        label: item.reminderLabel,
                      ),
                  ],
                ),
              ],
            ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.helper,
  });

  final IconData icon;
  final String label;
  final String value;
  final String helper;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Container(
      constraints: const BoxConstraints(minHeight: 112),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(appCardRadius),
        border: Border.all(color: colors.onSurface.withValues(alpha: 0.18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(icon, color: colors.onSurface),
          Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: colors.onSurface.withValues(alpha: 0.72),
              fontWeight: FontWeight.w700,
            ),
          ),
          FittedBox(
            alignment: Alignment.centerLeft,
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: theme.textTheme.headlineSmall?.copyWith(
                color: colors.onSurface,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          Text(
            helper,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.onSurface.withValues(alpha: 0.66),
            ),
          ),
        ],
      ),
    );
  }
}

class _TodayList extends StatelessWidget {
  const _TodayList({required this.items, required this.conflictingIds});

  final List<ScheduleItem> items;
  final Set<String> conflictingIds;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final now = DateTime.now();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(appCardRadius),
        border: Border.all(color: colors.onSurface.withValues(alpha: 0.18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Today at a glance',
            style: theme.textTheme.titleMedium?.copyWith(
              color: colors.onSurface,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 12),
          if (items.isEmpty)
            Text(
              'No classes scheduled.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurface.withValues(alpha: 0.66),
              ),
            )
          else
            for (final item in items) ...[
              _MiniScheduleRow(
                item: item,
                hasConflict: conflictingIds.contains(item.id),
                isPast: isSchedulePast(item, now: now),
              ),
              if (item != items.last) const Divider(height: 18),
            ],
        ],
      ),
    );
  }
}

class _MiniScheduleRow extends StatelessWidget {
  const _MiniScheduleRow({
    required this.item,
    required this.hasConflict,
    required this.isPast,
  });

  final ScheduleItem item;
  final bool hasConflict;
  final bool isPast;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Opacity(
      opacity: isPast ? 0.42 : 1,
      child: Row(
        children: [
          Container(
            width: 5,
            height: 38,
            decoration: BoxDecoration(
              color: item.color,
              borderRadius: BorderRadius.circular(99),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.onSurface,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  hasConflict
                      ? '${item.timeRange} - ${item.room} - Conflict'
                      : '${item.timeRange} - ${item.room}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSurface.withValues(alpha: 0.66),
                  ),
                ),
              ],
            ),
          ),
          if (item.reminderMinutesBefore > 0)
            Tooltip(
              message: item.reminderLabel,
              child: Icon(
                Icons.notifications_active_outlined,
                size: 18,
                color: colors.onSurface.withValues(alpha: 0.66),
              ),
            ),
        ],
      ),
    );
  }
}
