import 'package:flutter/material.dart';

import '../constants.dart';
import '../models/schedule_item.dart';
import '../utils/schedule_utils.dart';
import 'info_pill.dart';

class ScheduleListPage extends StatelessWidget {
  const ScheduleListPage({
    super.key,
    required this.pagePadding,
    required this.selectedDayIndex,
    required this.items,
    required this.conflictingIds,
    required this.onDaySelected,
    required this.onAddClass,
    required this.onEdit,
    required this.onDelete,
  });

  final EdgeInsets pagePadding;
  final int selectedDayIndex;
  final List<ScheduleItem> items;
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

    return Column(
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(
            pagePadding.left,
            pagePadding.top,
            pagePadding.right,
            0,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Schedule',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: colors.onSurface,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              FilledButton.icon(
                onPressed: onAddClass,
                icon: const Icon(Icons.add),
                label: const Text('Class'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: ListView(
            padding: EdgeInsets.fromLTRB(
              pagePadding.left,
              0,
              pagePadding.right,
              pagePadding.bottom,
            ),
            children: [
              _DaySelector(
                selectedDayIndex: selectedDayIndex,
                onSelected: onDaySelected,
              ),
              const SizedBox(height: 16),
              if (items.isEmpty)
                _EmptyDayCard(onAddClass: onAddClass)
              else
                for (final item in items) ...[
                  _ClassCard(
                    item: item,
                    hasConflict: conflictingIds.contains(item.id),
                    isPast: isSchedulePast(item, now: now),
                    onEdit: () => onEdit(item),
                    onDelete: () => onDelete(item),
                  ),
                  const SizedBox(height: 12),
                ],
            ],
          ),
        ),
      ],
    );
  }
}

class _DaySelector extends StatelessWidget {
  const _DaySelector({
    required this.selectedDayIndex,
    required this.onSelected,
  });

  final int selectedDayIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final dayIndexes = weekdayIndexesStartingAt(currentSchoolDayIndex());
    final colors = Theme.of(context).colorScheme;

    return SizedBox(
      height: 46,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: dayIndexes.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final dayIndex = dayIndexes[index];
          final selected = dayIndex == selectedDayIndex;
          return ChoiceChip(
            selected: selected,
            label: Text(weekdayShortNames[dayIndex]),
            avatar: selected
                ? Icon(Icons.check, size: 16, color: colors.onPrimary)
                : null,
            onSelected: (_) => onSelected(dayIndex),
            showCheckmark: false,
            labelStyle: TextStyle(
              fontWeight: FontWeight.w700,
              color: selected ? colors.onPrimary : colors.onSurface,
            ),
            selectedColor: colors.primary,
            backgroundColor: colors.surface,
            side: BorderSide(
              color: selected
                  ? colors.primary
                  : colors.onSurface.withValues(alpha: 0.18),
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(appControlRadius),
            ),
          );
        },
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
            color: colors.onSurface,
          ),
          const SizedBox(height: 12),
          Text(
            'Open day',
            style: theme.textTheme.titleLarge?.copyWith(
              color: colors.onSurface,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Add a class, study block, or club activity here.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colors.onSurface.withValues(alpha: 0.66),
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: onAddClass,
            icon: const Icon(Icons.add),
            label: const Text('Add class'),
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
    required this.onEdit,
    required this.onDelete,
  });

  final ScheduleItem item;
  final bool hasConflict;
  final bool isPast;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(appCardRadius),
        border: Border.all(
          color: isPast
              ? colors.onSurface.withValues(alpha: 0.12)
              : hasConflict
              ? colors.error
              : colors.onSurface.withValues(alpha: 0.18),
        ),
      ),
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
                          InfoPill(
                            icon: Icons.place_outlined,
                            label: item.room,
                          ),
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
    );
  }
}
