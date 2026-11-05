import 'package:flutter/material.dart';

import '../constants.dart';
import '../models/schedule_item.dart';
import '../models/term_settings.dart';
import '../utils/schedule_utils.dart';
import '../utils/time_formatting.dart';
import 'info_pill.dart';

class OverviewColumn extends StatelessWidget {
  const OverviewColumn({
    super.key,
    required this.studentName,
    required this.allItems,
    this.term = TermSettings.empty,
    required this.todayItems,
    required this.conflictingIds,
    required this.weeklyClassCount,
    required this.weeklyMinutes,
    required this.now,
    required this.onAddClass,
    required this.onOpenItem,
    this.onScanSchedule,
  });

  final String studentName;
  final List<ScheduleItem> allItems;
  final TermSettings term;
  final List<ScheduleItem> todayItems;
  final Set<String> conflictingIds;
  final int weeklyClassCount;
  final int weeklyMinutes;
  final DateTime now;
  final VoidCallback onAddClass;
  final ValueChanged<ScheduleItem> onOpenItem;
  final VoidCallback? onScanSchedule;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final upcoming = nextUpcomingClass(allItems, now: now, term: term);
    final todayMinutes = todayItems.fold<int>(
      0,
      (total, item) => total + item.durationMinutes,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          _dateLabel(now).toUpperCase(),
          style: theme.textTheme.labelMedium?.copyWith(
            color: colors.onSurface.withValues(alpha: 0.6),
            fontWeight: FontWeight.w800,
            letterSpacing: 1.1,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '${_greeting(now)}, $studentName',
          style: theme.textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.w800,
            color: colors.onSurface,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          _summaryText(todayMinutes),
          style: theme.textTheme.bodyLarge?.copyWith(
            color: colors.onSurface.withValues(alpha: 0.7),
          ),
        ),
        const SizedBox(height: 18),
        if (allItems.isEmpty)
          _GetStartedCard(
            onAddClass: onAddClass,
            onScanSchedule: onScanSchedule,
          )
        else ...[
          if (upcoming != null)
            _UpNextCard(
              upcoming: upcoming,
              now: now,
              onTap: () => onOpenItem(upcoming.item),
            ),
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
              const SizedBox(width: 10),
              Expanded(
                child: _MetricCard(
                  icon: Icons.menu_book_outlined,
                  label: 'Week',
                  value: '$weeklyClassCount',
                  helper: weeklyClassCount == 1 ? 'class' : 'classes',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MetricCard(
                  icon: Icons.schedule_outlined,
                  label: 'Hours',
                  value: _hoursLabel(weeklyMinutes),
                  helper: 'per week',
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _TodayList(
            items: todayItems,
            conflictingIds: conflictingIds,
            now: now,
            onOpenItem: onOpenItem,
          ),
        ],
      ],
    );
  }

  String _summaryText(int todayMinutes) {
    if (allItems.isEmpty) {
      return "Let's set up your weekly timetable.";
    }
    if (term.isHoliday(now)) {
      return 'Holiday today. No classes.';
    }
    final start = term.startDate;
    if (start != null && term.isBeforeTerm(now)) {
      return 'Term starts ${_shortDate(start)}.';
    }
    if (term.isAfterTerm(now)) {
      return 'The term has ended. Update it in Term & holidays.';
    }
    if (todayItems.isEmpty) {
      return 'No classes today. Enjoy the free time.';
    }
    final remaining = todayItems
        .where((item) => !isSchedulePast(item, now: now))
        .length;
    if (remaining == 0) {
      return "You're done with classes for today.";
    }
    final classesWord = todayItems.length == 1 ? 'class' : 'classes';
    return '${todayItems.length} $classesWord today · '
        '${formatDuration(todayMinutes)} total · $remaining to go';
  }

  static String _greeting(DateTime now) {
    if (now.hour < 12) {
      return 'Good morning';
    }
    if (now.hour < 18) {
      return 'Good afternoon';
    }
    return 'Good evening';
  }

  static String _shortDate(DateTime date) =>
      '${weekdayShortNames[date.weekday - 1]}, '
      '${monthShortNames[date.month - 1]} ${date.day}';

  static String _dateLabel(DateTime now) =>
      '${weekdayNames[now.weekday - 1]}, '
      '${monthShortNames[now.month - 1]} ${now.day}';

  static String _hoursLabel(int totalMinutes) {
    final hours = totalMinutes / minutesPerHour;
    return hours == hours.roundToDouble()
        ? hours.toStringAsFixed(0)
        : hours.toStringAsFixed(1);
  }
}

class _GetStartedCard extends StatelessWidget {
  const _GetStartedCard({required this.onAddClass, this.onScanSchedule});

  final VoidCallback onAddClass;
  final VoidCallback? onScanSchedule;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(appCardRadius),
        border: Border.all(color: colors.onSurface.withValues(alpha: 0.18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.auto_awesome_outlined, size: 32, color: colors.onSurface),
          const SizedBox(height: 12),
          Text(
            'Build your timetable',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            onScanSchedule == null
                ? 'Add your classes once and they repeat every week.'
                : 'Add your classes once and they repeat every week, or '
                      'scan your printed schedule to import them in one go.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colors.onSurface.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              FilledButton.icon(
                onPressed: onAddClass,
                icon: const Icon(Icons.add),
                label: const Text('Add a class'),
              ),
              if (onScanSchedule != null)
                OutlinedButton.icon(
                  onPressed: onScanSchedule,
                  icon: const Icon(Icons.document_scanner_outlined),
                  label: const Text('Scan schedule'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _UpNextCard extends StatelessWidget {
  const _UpNextCard({
    required this.upcoming,
    required this.now,
    required this.onTap,
  });

  final UpcomingClass upcoming;
  final DateTime now;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final item = upcoming.item;
    final nowMinute = minutes(now.hour, now.minute);
    final inProgress =
        upcoming.daysAhead == 0 && isScheduleInProgress(item, now: now);
    final foreground = colors.onPrimary;
    final muted = foreground.withValues(alpha: 0.72);

    final String badge;
    final String status;
    if (inProgress) {
      badge = 'NOW';
      status = 'Ends in ${formatDuration(item.endMinute - nowMinute)}';
    } else if (upcoming.daysAhead == 0) {
      badge = 'UP NEXT';
      status = 'Starts in ${formatDuration(item.startMinute - nowMinute)}';
    } else if (upcoming.daysAhead == 1) {
      badge = 'TOMORROW';
      status = 'Tomorrow at ${formatMinute(item.startMinute)}';
    } else if (upcoming.daysAhead >= 7) {
      final date = upcoming.date;
      badge = '${monthShortNames[date.month - 1]} ${date.day}'.toUpperCase();
      status =
          '${weekdayNames[item.dayIndex]}, '
          '${monthShortNames[date.month - 1]} ${date.day} at '
          '${formatMinute(item.startMinute)}';
    } else {
      badge = weekdayNames[item.dayIndex].toUpperCase();
      status =
          '${weekdayNames[item.dayIndex]} at '
          '${formatMinute(item.startMinute)}';
    }

    return Material(
      color: colors.primary,
      borderRadius: BorderRadius.circular(appCardRadius),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: inProgress
                          ? item.color
                          : foreground.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      badge,
                      style: TextStyle(
                        color: inProgress
                            ? (ThemeData.estimateBrightnessForColor(
                                        item.color,
                                      ) ==
                                      Brightness.dark
                                  ? Colors.white
                                  : Colors.black)
                            : foreground,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      status,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: muted,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Icon(Icons.chevron_right, color: muted),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Container(
                    width: 6,
                    height: 30,
                    decoration: BoxDecoration(
                      color: item.color,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      item.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        color: foreground,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 16,
                runSpacing: 6,
                children: [
                  _InlineDetail(
                    icon: Icons.access_time,
                    label: item.timeRange,
                    color: muted,
                  ),
                  if (item.room.isNotEmpty)
                    _InlineDetail(
                      icon: Icons.place_outlined,
                      label: item.room,
                      color: muted,
                    ),
                  if (item.instructor.isNotEmpty)
                    _InlineDetail(
                      icon: Icons.person_outline,
                      label: item.instructor,
                      color: muted,
                    ),
                ],
              ),
              if (inProgress) ...[
                const SizedBox(height: 14),
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value:
                        (nowMinute - item.startMinute) / item.durationMinutes,
                    minHeight: 6,
                    color: item.color,
                    backgroundColor: foreground.withValues(alpha: 0.16),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _InlineDetail extends StatelessWidget {
  const _InlineDetail({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 5),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 220),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: color, fontWeight: FontWeight.w700),
          ),
        ),
      ],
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

    return Semantics(
      label: '$label: $value $helper',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(appCardRadius),
          border: Border.all(color: colors.onSurface.withValues(alpha: 0.18)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  icon,
                  size: 16,
                  color: colors.onSurface.withValues(alpha: 0.6),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: colors.onSurface.withValues(alpha: 0.6),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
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
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onSurface.withValues(alpha: 0.6),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TodayList extends StatelessWidget {
  const _TodayList({
    required this.items,
    required this.conflictingIds,
    required this.now,
    required this.onOpenItem,
  });

  final List<ScheduleItem> items;
  final Set<String> conflictingIds;
  final DateTime now;
  final ValueChanged<ScheduleItem> onOpenItem;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.fromLTRB(8, 16, 8, 8),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(appCardRadius),
        border: Border.all(color: colors.onSurface.withValues(alpha: 0.18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Text(
              'Today at a glance',
              style: theme.textTheme.titleMedium?.copyWith(
                color: colors.onSurface,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: 8),
          if (items.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
              child: Text(
                'No classes scheduled.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.onSurface.withValues(alpha: 0.66),
                ),
              ),
            )
          else
            for (final item in items)
              _MiniScheduleRow(
                item: item,
                hasConflict: conflictingIds.contains(item.id),
                isPast: isSchedulePast(item, now: now),
                inProgress: isScheduleInProgress(item, now: now),
                onTap: () => onOpenItem(item),
              ),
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
    required this.inProgress,
    required this.onTap,
  });

  final ScheduleItem item;
  final bool hasConflict;
  final bool isPast;
  final bool inProgress;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final details = [
      item.timeRange,
      if (item.room.isNotEmpty) item.room,
      if (hasConflict) 'Conflict',
    ].join(' · ');

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        child: Opacity(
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
              const SizedBox(width: 12),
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
                      details,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: hasConflict
                            ? colors.error
                            : colors.onSurface.withValues(alpha: 0.66),
                      ),
                    ),
                  ],
                ),
              ),
              if (inProgress)
                const InfoPill(icon: Icons.play_arrow_rounded, label: 'Now')
              else if (isPast)
                Icon(
                  Icons.check_circle_outline,
                  size: 18,
                  color: colors.onSurface.withValues(alpha: 0.66),
                )
              else if (item.reminderMinutesBefore > 0)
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
        ),
      ),
    );
  }
}
