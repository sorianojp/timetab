import 'package:flutter/material.dart';

import '../constants.dart';
import '../models/schedule_item.dart';
import '../models/term_settings.dart';
import '../utils/schedule_utils.dart';
import '../utils/time_formatting.dart';
import 'amount_bar.dart';
import 'class_sheet.dart';
import 'class_tile.dart';
import 'group.dart';
import 'line_icon.dart';
import 'quick_actions.dart';
import 'row_icon.dart';
import 'section_title.dart';
import 'subject_picture.dart';
import 'tip_card.dart';

/// The Today tab: what the buddy says, the class now or next, and today's list.
class OverviewColumn extends StatelessWidget {
  const OverviewColumn({
    super.key,
    required this.allItems,
    this.term = TermSettings.empty,
    required this.todayItems,
    required this.conflictingIds,
    required this.now,
    required this.onAddClass,
    required this.onOpenItem,
    required this.onOpenWeek,
    required this.onShare,
    this.onScanSchedule,
  });

  final List<ScheduleItem> allItems;
  final TermSettings term;
  final List<ScheduleItem> todayItems;
  final Set<String> conflictingIds;
  final DateTime now;
  final VoidCallback onAddClass;
  final ValueChanged<ScheduleItem> onOpenItem;
  final VoidCallback onOpenWeek;
  final VoidCallback onShare;

  /// Null where the phone cannot read text from a photo.
  final VoidCallback? onScanSchedule;

  @override
  Widget build(BuildContext context) {
    final tip = _tip();
    final upcoming = nextUpcomingClass(allItems, now: now, term: term);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TipCard(title: tip.title, body: tip.body, happy: tip.happy),
        const SizedBox(height: 12),
        if (allItems.isEmpty)
          ..._buildStart()
        else ...[
          if (upcoming != null) ...[
            _CurrentCard(
              upcoming: upcoming,
              now: now,
              onTap: () => onOpenItem(upcoming.item),
            ),
            const SizedBox(height: 12),
          ],
          QuickActions([
            (icon: Glyph.plus, label: 'New class', onTap: onAddClass),
            if (onScanSchedule case final onScan?)
              (icon: Glyph.scan, label: 'Scan schedule', onTap: onScan)
            else
              (icon: Glyph.share, label: 'Share as image', onTap: onShare),
          ]),
          if (todayItems.isNotEmpty) ...[
            const SectionTitle('Today at a glance', top: 24),
            Group(
              children: [
                for (final item in todayItems)
                  ClassTile(
                    item: item,
                    hasConflict: conflictingIds.contains(item.id),
                    isPast: isSchedulePast(item, now: now),
                    inProgress: isScheduleInProgress(item, now: now),
                    onTap: () => onOpenItem(item),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          _buildWeek(),
        ],
      ],
    );
  }

  List<Widget> _buildStart() => [
    FilledButton.icon(
      onPressed: onAddClass,
      icon: const LineIcon(Glyph.plus, size: 20),
      label: const Text('Add a class'),
    ),
    if (onScanSchedule != null) ...[
      const SizedBox(height: 8),
      OutlinedButton.icon(
        onPressed: onScanSchedule,
        icon: const LineIcon(Glyph.scan, size: 20),
        label: const Text('Scan schedule'),
      ),
    ],
  ];

  Widget _buildWeek() {
    final total = allItems.fold(0, (sum, item) => sum + item.durationMinutes);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        onTap: onOpenWeek,
        leading: const SoftIcon(Glyph.week, size: 44),
        title: Text('${classCount(allItems.length)} a week'),
        subtitle: Text('${formatDuration(total)} in all'),
        trailing: const LineIcon(Glyph.chevronRight, size: 20),
      ),
    );
  }

  ({String title, String body, bool happy}) _tip() {
    if (allItems.isEmpty) {
      return (
        title: 'Build your timetable',
        body: onScanSchedule == null
            ? 'Add your classes once. They repeat every week.'
            : 'Add your classes once, or scan your printed schedule.',
        happy: false,
      );
    }
    if (term.isHoliday(now)) {
      return (
        title: 'No classes today',
        body: "It's a holiday. Enjoy your day!",
        happy: true,
      );
    }
    final start = term.startDate;
    if (start != null && term.isBeforeTerm(now)) {
      return (
        title: 'The term starts soon',
        body:
            'Your first day is ${weekdayShortNames[start.weekday - 1]}, '
            '${monthShortNames[start.month - 1]} ${start.day}.',
        happy: false,
      );
    }
    if (term.isAfterTerm(now)) {
      return (
        title: 'The term has ended',
        body: 'Set your new dates in Settings.',
        happy: true,
      );
    }
    if (todayItems.isEmpty) {
      return (
        title: 'No classes today',
        body: 'Enjoy your free time!',
        happy: true,
      );
    }
    final left = todayItems
        .where((item) => !isSchedulePast(item, now: now))
        .length;
    if (left == 0) {
      return (
        title: 'All done for today!',
        body: 'No more classes. Rest well.',
        happy: true,
      );
    }
    final total = todayItems.fold(0, (sum, item) => sum + item.durationMinutes);
    return (
      title: '${classCount(todayItems.length)} today',
      body: '${formatDuration(total)} in all, $left to go.',
      happy: false,
    );
  }
}

/// The class happening now, or the next one.
class _CurrentCard extends StatelessWidget {
  const _CurrentCard({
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
    final isNow =
        upcoming.daysAhead == 0 && isScheduleInProgress(item, now: now);
    final (label, time) = switch (upcoming.daysAhead) {
      0 when isNow => (
        'Now',
        'Ends in ${formatDuration(item.endMinute - nowMinute)}',
      ),
      0 => ('Up next', 'In ${formatDuration(item.startMinute - nowMinute)}'),
      1 => ('Tomorrow', formatMinute(item.startMinute)),
      < 7 => (weekdayNames[item.dayIndex], formatMinute(item.startMinute)),
      _ => (
        '${weekdayShortNames[item.dayIndex]}, '
            '${monthShortNames[upcoming.date.month - 1]} ${upcoming.date.day}',
        formatMinute(item.startMinute),
      ),
    };
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                spacing: 8,
                children: [
                  LineIcon(Glyph.clock, size: 20, color: colors.primary),
                  Expanded(
                    child: Text(
                      label,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: colors.primary,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      time,
                      textAlign: TextAlign.end,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                spacing: 14,
                children: [
                  SubjectPicture(
                    title: item.title,
                    color: item.color,
                    size: 56,
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 2,
                      children: [
                        Text(
                          item.title,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.headlineSmall,
                        ),
                        Text(
                          item.timeRange,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (isNow) ...[
                const SizedBox(height: 16),
                AmountBar(
                  (nowMinute - item.startMinute) / item.durationMinutes,
                  height: 6,
                ),
              ],
              if (item.room.isNotEmpty || item.instructor.isNotEmpty) ...[
                const SizedBox(height: 10),
                if (item.room.isNotEmpty) InfoLine(Glyph.pin, item.room),
                if (item.instructor.isNotEmpty)
                  InfoLine(Glyph.person, item.instructor),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
