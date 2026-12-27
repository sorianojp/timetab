import 'package:flutter/material.dart';

import '../constants.dart';
import '../models/schedule_item.dart';
import '../models/term_settings.dart';
import '../utils/schedule_utils.dart';
import '../utils/time_formatting.dart';
import 'class_tile.dart';
import 'day_strip.dart';
import 'empty_message.dart';
import 'group.dart';
import 'line_icon.dart';
import 'page_padding.dart';
import 'section_title.dart';

/// The Classes tab: one day at a time.
class ScheduleListPage extends StatelessWidget {
  const ScheduleListPage({
    super.key,
    this.controller,
    required this.selectedDayIndex,
    required this.allItems,
    this.term = TermSettings.empty,
    this.highlightedItemId,
    required this.conflictingIds,
    required this.onDaySelected,
    required this.onAddClass,
    required this.onOpenItem,
    required this.onDelete,
  });

  final ScrollController? controller;
  final int selectedDayIndex;
  final List<ScheduleItem> allItems;
  final TermSettings term;
  final String? highlightedItemId;
  final Set<String> conflictingIds;
  final ValueChanged<int> onDaySelected;
  final VoidCallback onAddClass;
  final ValueChanged<ScheduleItem> onOpenItem;
  final ValueChanged<ScheduleItem> onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final now = DateTime.now();
    final today = currentSchoolDayIndex();
    final counts = List<int>.filled(weekdayNames.length, 0);
    for (final item in allItems) {
      counts[item.dayIndex]++;
    }
    final items =
        allItems.where((item) => item.dayIndex == selectedDayIndex).toList()
          ..sort((a, b) => a.startMinute.compareTo(b.startMinute));
    final total = items.fold(0, (sum, item) => sum + item.durationMinutes);
    final day = weekdayNames[selectedDayIndex];

    return ListView(
      controller: controller,
      padding: tabPadding(context),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: DayStrip(
              counts: counts,
              selected: selectedDayIndex,
              today: today,
              onSelected: onDaySelected,
            ),
          ),
        ),
        if (items.isEmpty)
          EmptyMessage(
            title: 'Free day',
            body: 'No classes on $day.',
            actionLabel: 'Add to $day',
            onAction: onAddClass,
          )
        else ...[
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: SectionTitle(
                  selectedDayIndex == today ? '$day (today)' : day,
                  top: 24,
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(formatDuration(total), style: muted),
              ),
            ],
          ),
          Group(
            children: [
              for (final item in items) _buildClass(context, item, now),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Swipe a class to the left to delete it.',
            textAlign: TextAlign.center,
            style: muted,
          ),
        ],
      ],
    );
  }

  Widget _buildClass(BuildContext context, ScheduleItem item, DateTime now) {
    final colors = Theme.of(context).colorScheme;
    final isToday = occursOn(item, now, term);
    return Dismissible(
      key: ValueKey('dismiss-${item.id}'),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => onDelete(item),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 24),
        color: colors.errorContainer,
        child: LineIcon(Glyph.trash, color: colors.onErrorContainer),
      ),
      child: ClassTile(
        item: item,
        showTeacher: true,
        hasConflict: conflictingIds.contains(item.id),
        isPast: isToday && isSchedulePast(item, now: now),
        inProgress: isToday && isScheduleInProgress(item, now: now),
        highlighted: item.id == highlightedItemId,
        onTap: () => onOpenItem(item),
      ),
    );
  }
}
