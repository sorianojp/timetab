import 'package:flutter/material.dart';

import '../constants.dart';
import '../models/schedule_item.dart';
import '../models/time_range.dart';
import '../utils/schedule_utils.dart';
import '../utils/time_formatting.dart';

class ScheduleGridPage extends StatelessWidget {
  const ScheduleGridPage({
    super.key,
    required this.pagePadding,
    required this.items,
    required this.conflictingIds,
    required this.onAddClass,
    required this.onEdit,
    required this.onDelete,
  });

  final EdgeInsets pagePadding;
  final List<ScheduleItem> items;
  final Set<String> conflictingIds;
  final VoidCallback onAddClass;
  final ValueChanged<ScheduleItem> onEdit;
  final ValueChanged<ScheduleItem> onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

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
              _WeeklyGridTimetable(
                items: items,
                conflictingIds: conflictingIds,
                onEdit: onEdit,
                onDelete: onDelete,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _WeeklyGridTimetable extends StatefulWidget {
  const _WeeklyGridTimetable({
    required this.items,
    required this.conflictingIds,
    required this.onEdit,
    required this.onDelete,
  });

  final List<ScheduleItem> items;
  final Set<String> conflictingIds;
  final ValueChanged<ScheduleItem> onEdit;
  final ValueChanged<ScheduleItem> onDelete;

  @override
  State<_WeeklyGridTimetable> createState() => _WeeklyGridTimetableState();
}

class _WeeklyGridTimetableState extends State<_WeeklyGridTimetable> {
  final ScrollController _horizontalController = ScrollController();
  bool _scrolledToToday = false;

  @override
  void dispose() {
    _horizontalController.dispose();
    super.dispose();
  }

  void _scrollToToday(double viewportWidth, double gridWidth) {
    if (_scrolledToToday || !_horizontalController.hasClients) {
      return;
    }

    final todayIndex = currentSchoolDayIndex();
    final targetOffset = (todayIndex * gridDayColumnWidth) - 16;
    final maxOffset = (gridWidth - viewportWidth).clamp(0, double.infinity);

    _horizontalController.jumpTo(targetOffset.clamp(0, maxOffset).toDouble());
    _scrolledToToday = true;
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final todayIndex = currentSchoolDayIndex();
    final now = DateTime.now();
    final hours = [
      for (var hour = gridStartHour; hour <= gridEndHour; hour++) hour,
    ];
    final bodyHeight = hours.length * gridRowHeight;
    final daysGridWidth = gridDayColumnWidth * weekdayNames.length;
    final visibleStartMinute = minutes(gridStartHour, 0);
    final visibleEndMinute = minutes(gridEndHour + 1, 0);
    final visibleItems = widget.items.where(
      (item) =>
          item.endMinute > visibleStartMinute &&
          item.startMinute < visibleEndMinute,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final daysViewportWidth = constraints.maxWidth - gridTimeColumnWidth;

        WidgetsBinding.instance.addPostFrameCallback(
          (_) => _scrollToToday(daysViewportWidth, daysGridWidth),
        );

        return Container(
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(appCardRadius),
            border: Border.all(color: colors.onSurface.withValues(alpha: 0.18)),
          ),
          clipBehavior: Clip.antiAlias,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: gridTimeColumnWidth,
                child: Column(
                  children: [
                    _GridCell(
                      width: gridTimeColumnWidth,
                      height: gridHeaderHeight,
                      rightBorder: true,
                      child: Center(
                        child: Text(
                          'Time',
                          style: TextStyle(
                            color: colors.onSurface.withValues(alpha: 0.58),
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(
                      height: bodyHeight,
                      child: Column(
                        children: [
                          for (final hour in hours)
                            _GridCell(
                              width: gridTimeColumnWidth,
                              height: gridRowHeight,
                              topBorder: true,
                              rightBorder: true,
                              child: Padding(
                                padding: const EdgeInsets.only(top: 10),
                                child: Text(
                                  formatHour(hour),
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: colors.onSurface.withValues(
                                      alpha: 0.58,
                                    ),
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  controller: _horizontalController,
                  scrollDirection: Axis.horizontal,
                  child: SizedBox(
                    width: daysGridWidth,
                    child: Column(
                      children: [
                        SizedBox(
                          height: gridHeaderHeight,
                          child: Row(
                            children: [
                              for (
                                var dayIndex = 0;
                                dayIndex < weekdayShortNames.length;
                                dayIndex++
                              )
                                _GridCell(
                                  width: gridDayColumnWidth,
                                  height: gridHeaderHeight,
                                  leftBorder: dayIndex > 0,
                                  backgroundColor: dayIndex == todayIndex
                                      ? colors.primary
                                      : colors.surface,
                                  child: Center(
                                    child: Text(
                                      weekdayShortNames[dayIndex],
                                      style: TextStyle(
                                        color: dayIndex == todayIndex
                                            ? colors.onPrimary
                                            : colors.onSurface,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        SizedBox(
                          height: bodyHeight,
                          child: Stack(
                            children: [
                              Positioned(
                                left: todayIndex * gridDayColumnWidth,
                                top: 0,
                                width: gridDayColumnWidth,
                                height: bodyHeight,
                                child: ColoredBox(
                                  color: colors.onSurface.withValues(
                                    alpha: 0.04,
                                  ),
                                ),
                              ),
                              Column(
                                children: [
                                  for (var i = 0; i < hours.length; i++)
                                    SizedBox(
                                      height: gridRowHeight,
                                      child: Row(
                                        children: [
                                          for (
                                            var dayIndex = 0;
                                            dayIndex < weekdayNames.length;
                                            dayIndex++
                                          )
                                            _GridCell(
                                              width: gridDayColumnWidth,
                                              height: gridRowHeight,
                                              leftBorder: dayIndex > 0,
                                              topBorder: true,
                                              backgroundColor:
                                                  dayIndex == todayIndex
                                                  ? colors.onSurface.withValues(
                                                      alpha: 0.04,
                                                    )
                                                  : null,
                                              child: const SizedBox.shrink(),
                                            ),
                                        ],
                                      ),
                                    ),
                                ],
                              ),
                              for (final item in visibleItems)
                                Positioned(
                                  left:
                                      (item.dayIndex * gridDayColumnWidth) + 6,
                                  top:
                                      (((item.startMinute.clamp(
                                                    visibleStartMinute,
                                                    visibleEndMinute,
                                                  ) -
                                                  visibleStartMinute) /
                                              minutesPerHour) *
                                          gridRowHeight) +
                                      6,
                                  width: gridDayColumnWidth - 12,
                                  height:
                                      (((item.endMinute.clamp(
                                                            visibleStartMinute,
                                                            visibleEndMinute,
                                                          ) -
                                                          item.startMinute.clamp(
                                                            visibleStartMinute,
                                                            visibleEndMinute,
                                                          )) /
                                                      minutesPerHour) *
                                                  gridRowHeight -
                                              12)
                                          .clamp(42, double.infinity),
                                  child: _GridClassBlock(
                                    item: item,
                                    isPast: isSchedulePast(item, now: now),
                                    overlapSegments: overlapSegmentsForItem(
                                      item,
                                      widget.items,
                                    ),
                                    visibleStartMinute: visibleStartMinute,
                                    visibleEndMinute: visibleEndMinute,
                                    onEdit: () => widget.onEdit(item),
                                    onDelete: () => widget.onDelete(item),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _GridCell extends StatelessWidget {
  const _GridCell({
    required this.width,
    required this.height,
    required this.child,
    this.leftBorder = false,
    this.rightBorder = false,
    this.topBorder = false,
    this.backgroundColor,
  });

  final double width;
  final double height;
  final Widget child;
  final bool leftBorder;
  final bool rightBorder;
  final bool topBorder;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: backgroundColor,
        border: Border(
          left: leftBorder
              ? BorderSide(color: colors.onSurface.withValues(alpha: 0.12))
              : BorderSide.none,
          right: rightBorder
              ? BorderSide(color: colors.onSurface.withValues(alpha: 0.12))
              : BorderSide.none,
          top: topBorder
              ? BorderSide(color: colors.onSurface.withValues(alpha: 0.12))
              : BorderSide.none,
        ),
      ),
      child: child,
    );
  }
}

class _GridClassBlock extends StatelessWidget {
  const _GridClassBlock({
    required this.item,
    required this.isPast,
    required this.overlapSegments,
    required this.visibleStartMinute,
    required this.visibleEndMinute,
    required this.onEdit,
    required this.onDelete,
  });

  final ScheduleItem item;
  final bool isPast;
  final List<TimeRange> overlapSegments;
  final int visibleStartMinute;
  final int visibleEndMinute;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final classForeground =
        ThemeData.estimateBrightnessForColor(item.color) == Brightness.dark
        ? Colors.white
        : Colors.black;

    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onEdit,
      onLongPress: onDelete,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: isPast ? const Color(0xFFBDBDBD) : item.color,
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final height = constraints.maxHeight;
              final blockStartMinute = item.startMinute
                  .clamp(visibleStartMinute, visibleEndMinute)
                  .toInt();
              final blockEndMinute = item.endMinute
                  .clamp(visibleStartMinute, visibleEndMinute)
                  .toInt();
              final blockDuration = (blockEndMinute - blockStartMinute).clamp(
                1,
                minutesPerDay,
              );
              return Stack(
                children: [
                  for (final segment in overlapSegments)
                    if (segment.overlaps(blockStartMinute, blockEndMinute))
                      Positioned(
                        left: 0,
                        right: 0,
                        top:
                            ((segment.startMinute
                                        .clamp(blockStartMinute, blockEndMinute)
                                        .toInt() -
                                    blockStartMinute) /
                                blockDuration) *
                            height,
                        height:
                            ((segment.endMinute
                                        .clamp(blockStartMinute, blockEndMinute)
                                        .toInt() -
                                    segment.startMinute
                                        .clamp(blockStartMinute, blockEndMinute)
                                        .toInt()) /
                                blockDuration) *
                            height,
                        child: const ColoredBox(
                          key: ValueKey('overlap-segment'),
                          color: appConflictColor,
                        ),
                      ),
                  if (isPast)
                    const Positioned.fill(
                      child: ColoredBox(color: Color(0xFFBDBDBD)),
                    ),
                  Padding(
                    padding: const EdgeInsets.all(8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.timeRange,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: isPast
                                ? colors.onSurface.withValues(alpha: 0.62)
                                : classForeground.withValues(alpha: 0.76),
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          item.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: isPast
                                ? colors.onSurface.withValues(alpha: 0.82)
                                : classForeground,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          item.room,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: isPast
                                ? colors.onSurface.withValues(alpha: 0.62)
                                : classForeground.withValues(alpha: 0.76),
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
