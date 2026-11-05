import 'package:flutter/material.dart';

import '../constants.dart';
import '../models/schedule_item.dart';
import '../models/term_settings.dart';
import '../models/time_range.dart';
import '../utils/schedule_utils.dart';
import '../utils/time_formatting.dart';
import 'schedule_list_page.dart' show addClassButtonKey;

class ScheduleGridPage extends StatefulWidget {
  const ScheduleGridPage({
    super.key,
    required this.pagePadding,
    required this.items,
    this.term = TermSettings.empty,
    required this.conflictingIds,
    required this.onAddClass,
    required this.onAddClassAt,
    required this.onEdit,
    required this.onDelete,
  });

  final EdgeInsets pagePadding;
  final List<ScheduleItem> items;
  final TermSettings term;
  final Set<String> conflictingIds;
  final VoidCallback onAddClass;
  final void Function(int dayIndex, int startMinute) onAddClassAt;
  final ValueChanged<ScheduleItem> onEdit;
  final ValueChanged<ScheduleItem> onDelete;

  @override
  State<ScheduleGridPage> createState() => _ScheduleGridPageState();
}

class _ScheduleGridPageState extends State<ScheduleGridPage> {
  final ScrollController _verticalController = ScrollController();
  bool _scrolledToNow = false;

  @override
  void dispose() {
    _verticalController.dispose();
    super.dispose();
  }

  /// Opens the grid around the current hour instead of at the top.
  void _scrollToNow(int startHour) {
    if (_scrolledToNow || !_verticalController.hasClients) {
      return;
    }
    _scrolledToNow = true;
    final hoursFromTop = DateTime.now().hour - startHour - 1;
    if (hoursFromTop <= 0) {
      return;
    }
    final position = _verticalController.position;
    _verticalController.jumpTo(
      (hoursFromTop * gridRowHeight).clamp(0, position.maxScrollExtent),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final items = widget.items;
    final range = gridHourRange(items);
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _scrollToNow(range.startHour),
    );

    return Column(
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(
            widget.pagePadding.left,
            widget.pagePadding.top,
            widget.pagePadding.right,
            0,
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Week',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        color: colors.onSurface,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      items.isEmpty
                          ? 'Tap an empty slot to add a class'
                          : '${items.length} '
                                '${items.length == 1 ? 'class' : 'classes'} · '
                                '${formatDuration(items.fold(0, (total, item) => total + item.durationMinutes))}'
                                '',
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
                onPressed: widget.onAddClass,
                icon: const Icon(Icons.add),
                label: const Text('Add class'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: ListView(
            controller: _verticalController,
            padding: EdgeInsets.fromLTRB(
              widget.pagePadding.left,
              0,
              widget.pagePadding.right,
              widget.pagePadding.bottom,
            ),
            children: [
              _WeeklyGridTimetable(
                items: items,
                term: widget.term,
                startHour: range.startHour,
                endHour: range.endHour,
                conflictingIds: widget.conflictingIds,
                onAddClassAt: widget.onAddClassAt,
                onEdit: widget.onEdit,
                onDelete: widget.onDelete,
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
    this.term = TermSettings.empty,
    required this.startHour,
    required this.endHour,
    required this.conflictingIds,
    required this.onAddClassAt,
    required this.onEdit,
    required this.onDelete,
  });

  final List<ScheduleItem> items;
  final TermSettings term;
  final int startHour;
  final int endHour;
  final Set<String> conflictingIds;
  final void Function(int dayIndex, int startMinute) onAddClassAt;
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
    final nowMinute = minutes(now.hour, now.minute);
    final hours = [
      for (var hour = widget.startHour; hour <= widget.endHour; hour++) hour,
    ];
    final bodyHeight = hours.length * gridRowHeight;
    final daysGridWidth = gridDayColumnWidth * weekdayNames.length;
    final visibleStartMinute = minutes(widget.startHour, 0);
    final visibleEndMinute = minutes(widget.endHour + 1, 0);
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
                              GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTapUp: (details) {
                                  final dayIndex =
                                      (details.localPosition.dx /
                                              gridDayColumnWidth)
                                          .floor()
                                          .clamp(0, weekdayNames.length - 1);
                                  final minuteOffset =
                                      (details.localPosition.dy /
                                              gridRowHeight *
                                              minutesPerHour)
                                          .floor();
                                  // Snap to the half hour that was tapped.
                                  final startMinute =
                                      visibleStartMinute +
                                      (minuteOffset ~/ 30) * 30;
                                  widget.onAddClassAt(
                                    dayIndex,
                                    startMinute
                                        .clamp(
                                          visibleStartMinute,
                                          visibleEndMinute - minutesPerHour,
                                        )
                                        .toInt(),
                                  );
                                },
                                child: Column(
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
                                                    ? colors.onSurface
                                                          .withValues(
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
                                    isPast:
                                        occursOn(item, now, widget.term) &&
                                        isSchedulePast(item, now: now),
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
                              if (nowMinute >= visibleStartMinute &&
                                  nowMinute <= visibleEndMinute)
                                Positioned(
                                  key: const ValueKey('current-time-line'),
                                  left: todayIndex * gridDayColumnWidth - 5,
                                  width: gridDayColumnWidth + 5,
                                  top:
                                      (nowMinute - visibleStartMinute) /
                                          minutesPerHour *
                                          gridRowHeight -
                                      5,
                                  height: 10,
                                  child: IgnorePointer(
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 10,
                                          height: 10,
                                          decoration: BoxDecoration(
                                            color: colors.primary,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                        Expanded(
                                          child: Container(
                                            height: 2,
                                            color: colors.primary,
                                          ),
                                        ),
                                      ],
                                    ),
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

  Future<void> _showActions(BuildContext context) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      useSafeArea: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: CircleAvatar(backgroundColor: item.color, radius: 8),
              title: Text(
                item.title,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              subtitle: Text(
                '${weekdayNames[item.dayIndex]} · ${item.timeRange}',
              ),
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: const Text('Edit'),
              onTap: () => Navigator.of(context).pop('edit'),
            ),
            ListTile(
              leading: Icon(
                Icons.delete_outline,
                color: Theme.of(context).colorScheme.error,
              ),
              title: Text(
                'Delete',
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
              onTap: () => Navigator.of(context).pop('delete'),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (action == 'edit') {
      onEdit();
    } else if (action == 'delete') {
      onDelete();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final classForeground =
        ThemeData.estimateBrightnessForColor(item.color) == Brightness.dark
        ? Colors.white
        : Colors.black;

    return Semantics(
      button: true,
      label: [
        item.title,
        weekdayNames[item.dayIndex],
        item.timeRange,
        if (item.room.isNotEmpty) item.room,
        if (overlapSegments.isNotEmpty) 'clashes with another class',
        if (isPast) 'finished',
      ].join(', '),
      hint: 'Double tap to edit, long press for options',
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onEdit,
        onLongPress: () => _showActions(context),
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
                                          .clamp(
                                            blockStartMinute,
                                            blockEndMinute,
                                          )
                                          .toInt() -
                                      blockStartMinute) /
                                  blockDuration) *
                              height,
                          height:
                              ((segment.endMinute
                                          .clamp(
                                            blockStartMinute,
                                            blockEndMinute,
                                          )
                                          .toInt() -
                                      segment.startMinute
                                          .clamp(
                                            blockStartMinute,
                                            blockEndMinute,
                                          )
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
                    // Clip rather than overflow when the block is too short
                    // for its text (short classes or large text sizes).
                    SingleChildScrollView(
                      physics: const NeverScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Show only what fits so short blocks never overflow.
                          if (height >= 56) ...[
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
                          ],
                          Text(
                            item.title,
                            maxLines: height >= 96 ? 2 : 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: isPast
                                  ? colors.onSurface.withValues(alpha: 0.82)
                                  : classForeground,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          if (height >= 70 && item.room.isNotEmpty) ...[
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
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
