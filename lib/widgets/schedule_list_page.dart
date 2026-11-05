import 'package:flutter/material.dart';

import '../constants.dart';
import '../models/schedule_item.dart';
import '../models/term_settings.dart';
import '../utils/schedule_utils.dart';
import '../utils/time_formatting.dart';
import 'info_pill.dart';

const addClassButtonKey = ValueKey('add-class-button');

class ScheduleListPage extends StatelessWidget {
  const ScheduleListPage({
    super.key,
    required this.pagePadding,
    required this.selectedDayIndex,
    required this.items,
    required this.allItems,
    this.term = TermSettings.empty,
    this.highlightedItemId,
    required this.conflictingIds,
    required this.onDaySelected,
    required this.onAddClass,
    required this.onEdit,
    required this.onDelete,
  });

  final EdgeInsets pagePadding;
  final int selectedDayIndex;
  final List<ScheduleItem> items;
  final List<ScheduleItem> allItems;
  final TermSettings term;
  final String? highlightedItemId;
  final Set<String> conflictingIds;
  final ValueChanged<int> onDaySelected;
  final VoidCallback onAddClass;
  final ValueChanged<ScheduleItem> onEdit;
  final ValueChanged<ScheduleItem> onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final now = DateTime.now();
    final isToday = selectedDayIndex == currentSchoolDayIndex();
    final totalMinutes = items.fold<int>(
      0,
      (total, item) => total + item.durationMinutes,
    );
    final summary = items.isEmpty
        ? 'No classes'
        : '${items.length} ${items.length == 1 ? 'class' : 'classes'} · '
              '${formatDuration(totalMinutes)}';
    final classCounts = List<int>.filled(weekdayNames.length, 0);
    for (final item in allItems) {
      classCounts[item.dayIndex]++;
    }

    // A single scroll view so the header and day strip never squeeze the
    // list off-screen on small phones or with large text.
    return ListView(
      padding: pagePadding,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    weekdayNames[selectedDayIndex],
                    style: theme.textTheme.headlineSmall?.copyWith(
                      color: colors.onSurface,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    isToday ? 'Today · $summary' : summary,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.onSurface.withValues(alpha: 0.62),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            FilledButton.icon(
              key: addClassButtonKey,
              onPressed: onAddClass,
              icon: const Icon(Icons.add),
              label: const Text('Add class'),
            ),
          ],
        ),
        const SizedBox(height: 14),
        _DaySelector(
          selectedDayIndex: selectedDayIndex,
          classCounts: classCounts,
          onSelected: onDaySelected,
        ),
        const SizedBox(height: 14),
        if (items.isEmpty)
          _EmptyDayCard(onAddClass: onAddClass)
        else ...[
          for (final item in items) ...[
            Dismissible(
              key: ValueKey('dismiss-${item.id}'),
              direction: DismissDirection.endToStart,
              onDismissed: (_) => onDelete(item),
              background: Container(
                alignment: Alignment.centerRight,
                padding: const EdgeInsets.symmetric(horizontal: 24),
                decoration: BoxDecoration(
                  color: colors.error,
                  borderRadius: BorderRadius.circular(appCardRadius),
                ),
                child: Icon(Icons.delete_outline, color: colors.onError),
              ),
              child: _ClassCard(
                item: item,
                hasConflict: conflictingIds.contains(item.id),
                isPast:
                    occursOn(item, now, term) && isSchedulePast(item, now: now),
                inProgress:
                    occursOn(item, now, term) &&
                    isScheduleInProgress(item, now: now),
                highlighted: item.id == highlightedItemId,
                onEdit: () => onEdit(item),
                onDelete: () => onDelete(item),
              ),
            ),
            const SizedBox(height: 12),
          ],
          Text(
            'Tap a class to edit · swipe left to delete',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.onSurface.withValues(alpha: 0.5),
            ),
          ),
        ],
      ],
    );
  }
}

class _DaySelector extends StatelessWidget {
  const _DaySelector({
    required this.selectedDayIndex,
    required this.classCounts,
    required this.onSelected,
  });

  final int selectedDayIndex;
  final List<int> classCounts;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final todayIndex = currentSchoolDayIndex();

    return Row(
      children: [
        for (var day = 0; day < weekdayShortNames.length; day++) ...[
          Expanded(
            child: _DayChip(
              label: weekdayShortNames[day],
              count: classCounts[day],
              selected: day == selectedDayIndex,
              isToday: day == todayIndex,
              colors: colors,
              onTap: () => onSelected(day),
            ),
          ),
          if (day < weekdayShortNames.length - 1) const SizedBox(width: 6),
        ],
      ],
    );
  }
}

class _DayChip extends StatelessWidget {
  const _DayChip({
    required this.label,
    required this.count,
    required this.selected,
    required this.isToday,
    required this.colors,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool selected;
  final bool isToday;
  final ColorScheme colors;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final foreground = selected ? colors.onPrimary : colors.onSurface;
    final dots = count.clamp(0, 3);

    return Semantics(
      button: true,
      selected: selected,
      label:
          '$label, $count ${count == 1 ? 'class' : 'classes'}'
          '${isToday ? ', today' : ''}',
      excludeSemantics: true,
      child: Material(
        color: selected ? colors.primary : colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(appControlRadius),
          side: BorderSide(
            color: selected
                ? colors.primary
                : isToday
                ? colors.onSurface
                : colors.onSurface.withValues(alpha: 0.16),
            width: isToday && !selected ? 1.5 : 1,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(appControlRadius),
          child: SizedBox(
            height: 56,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    style: TextStyle(
                      color: foreground,
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                SizedBox(
                  height: 5,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 0; i < dots; i++) ...[
                        Container(
                          width: 5,
                          height: 5,
                          decoration: BoxDecoration(
                            color: foreground.withValues(alpha: 0.7),
                            shape: BoxShape.circle,
                          ),
                        ),
                        if (i < dots - 1) const SizedBox(width: 3),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyDayCard extends StatelessWidget {
  const _EmptyDayCard({required this.onAddClass});

  final VoidCallback onAddClass;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Container(
      constraints: const BoxConstraints(minHeight: 220),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(appCardRadius),
        border: Border.all(color: colors.onSurface.withValues(alpha: 0.18)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.event_available_outlined,
            size: 44,
            color: colors.onSurface.withValues(alpha: 0.7),
          ),
          const SizedBox(height: 12),
          Text(
            'Free day',
            style: theme.textTheme.titleLarge?.copyWith(
              color: colors.onSurface,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Nothing scheduled yet. Add a class, study block, or club activity.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colors.onSurface.withValues(alpha: 0.66),
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: onAddClass,
            icon: const Icon(Icons.add),
            label: const Text('Add to this day'),
          ),
        ],
      ),
    );
  }
}

class _ClassCard extends StatelessWidget {
  const _ClassCard({
    required this.item,
    required this.hasConflict,
    required this.isPast,
    required this.inProgress,
    this.highlighted = false,
    required this.onEdit,
    required this.onDelete,
  });

  final ScheduleItem item;
  final bool hasConflict;
  final bool isPast;
  final bool inProgress;
  final bool highlighted;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Material(
      color: colors.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(appCardRadius),
        side: BorderSide(
          color: highlighted
              ? colors.primary
              : isPast
              ? colors.onSurface.withValues(alpha: 0.12)
              : hasConflict
              ? colors.error
              : inProgress
              ? colors.onSurface
              : colors.onSurface.withValues(alpha: 0.18),
          width: highlighted
              ? 3
              : inProgress
              ? 1.5
              : 1,
        ),
      ),
      child: InkWell(
        onTap: onEdit,
        child: Opacity(
          opacity: isPast ? 0.42 : 1,
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(width: 6, child: ColoredBox(color: item.color)),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 10, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.timeRange,
                                    style: theme.textTheme.labelLarge?.copyWith(
                                      color: hasConflict
                                          ? colors.error
                                          : colors.onSurface,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    item.title,
                                    style: theme.textTheme.titleLarge?.copyWith(
                                      color: colors.onSurface,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            PopupMenuButton<String>(
                              tooltip: 'Class options',
                              onSelected: (value) {
                                if (value == 'edit') {
                                  onEdit();
                                } else if (value == 'delete') {
                                  onDelete();
                                }
                              },
                              itemBuilder: (context) => const [
                                PopupMenuItem(
                                  value: 'edit',
                                  child: ListTile(
                                    leading: Icon(Icons.edit_outlined),
                                    title: Text('Edit'),
                                  ),
                                ),
                                PopupMenuItem(
                                  value: 'delete',
                                  child: ListTile(
                                    leading: Icon(Icons.delete_outline),
                                    title: Text('Delete'),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            if (inProgress)
                              const InfoPill(
                                icon: Icons.play_arrow_rounded,
                                label: 'Now',
                              ),
                            if (item.weekPattern != WeekPattern.everyWeek)
                              InfoPill(
                                icon: Icons.repeat,
                                label: item.weekPattern.label,
                              ),
                            if (item.room.isNotEmpty)
                              InfoPill(
                                icon: Icons.place_outlined,
                                label: item.room,
                              ),
                            if (item.instructor.isNotEmpty)
                              InfoPill(
                                icon: Icons.person_outline,
                                label: item.instructor,
                              ),
                            InfoPill(
                              icon: Icons.timer_outlined,
                              label: item.durationLabel,
                            ),
                            if (item.reminderMinutesBefore > 0)
                              InfoPill(
                                icon: Icons.notifications_active_outlined,
                                label: item.reminderLabel,
                              ),
                            if (hasConflict)
                              const InfoPill(
                                icon: Icons.warning_amber_outlined,
                                label: 'Conflict',
                                danger: true,
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
