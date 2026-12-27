import 'package:flutter/material.dart';

import '../constants.dart';
import '../models/schedule_item.dart';
import '../models/term_settings.dart';
import '../models/time_range.dart';
import '../utils/schedule_utils.dart';
import '../utils/time_formatting.dart';
import 'page_padding.dart';
import 'subject_picture.dart';

/// The Week tab: all classes on a grid of days and hours.
class ScheduleGridPage extends StatefulWidget {
  const ScheduleGridPage({
    super.key,
    required this.items,
    this.term = TermSettings.empty,
    required this.onAddClassAt,
    required this.onOpenItem,
  });

  final List<ScheduleItem> items;
  final TermSettings term;
  final void Function(int dayIndex, int startMinute) onAddClassAt;
  final ValueChanged<ScheduleItem> onOpenItem;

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
    final range = gridHourRange(widget.items);
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _scrollToNow(range.startHour),
    );
    // The grid may be as wide as the screen.
    final padding = tabPadding(context).copyWith(left: 16, right: 16);
    return ListView(
      controller: _verticalController,
      padding: padding,
      children: [
        if (widget.items.isEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              'Tap an empty space to add a class there.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        _WeeklyGridTimetable(
          scroll: _verticalController,
          items: widget.items,
          term: widget.term,
          startHour: range.startHour,
          endHour: range.endHour,
          onAddClassAt: widget.onAddClassAt,
          onOpenItem: widget.onOpenItem,
        ),
      ],
    );
  }
}

class _WeeklyGridTimetable extends StatefulWidget {
  const _WeeklyGridTimetable({
    required this.scroll,
    required this.items,
    this.term = TermSettings.empty,
    required this.startHour,
    required this.endHour,
    required this.onAddClassAt,
    required this.onOpenItem,
  });

  /// Scrolls the hours. The names of the days stay in view.
  final ScrollController scroll;
  final List<ScheduleItem> items;
  final TermSettings term;
  final int startHour;
  final int endHour;
  final void Function(int dayIndex, int startMinute) onAddClassAt;
  final ValueChanged<ScheduleItem> onOpenItem;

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
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final hourStyle = theme.textTheme.labelMedium?.copyWith(
      letterSpacing: 0,
      color: colors.onSurfaceVariant,
    );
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

        return Card(
          clipBehavior: Clip.antiAlias,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: gridTimeColumnWidth,
                child: _WithHeader(
                  scroll: widget.scroll,
                  header: const _GridCell(
                    width: gridTimeColumnWidth,
                    height: gridHeaderHeight,
                    rightBorder: true,
                    child: SizedBox.shrink(),
                  ),
                  body: SizedBox(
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
                                style: hourStyle,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  controller: _horizontalController,
                  scrollDirection: Axis.horizontal,
                  child: SizedBox(
                    width: daysGridWidth,
                    child: _WithHeader(
                      scroll: widget.scroll,
                      header: SizedBox(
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
                                    ? colors.primaryContainer
                                    : null,
                                child: Center(
                                  child: Text(
                                    weekdayShortNames[dayIndex],
                                    style: theme.textTheme.labelLarge?.copyWith(
                                      fontWeight: FontWeight.w600,
                                      color: dayIndex == todayIndex
                                          ? colors.primary
                                          : colors.onSurface,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      body: SizedBox(
                        height: bodyHeight,
                        child: Stack(
                          children: [
                            Positioned(
                              left: todayIndex * gridDayColumnWidth,
                              top: 0,
                              width: gridDayColumnWidth,
                              height: bodyHeight,
                              child: ColoredBox(
                                color: colors.primaryContainer.withValues(
                                  alpha: 0.35,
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
                                left: (item.dayIndex * gridDayColumnWidth) + 6,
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
                                  onTap: () => widget.onOpenItem(item),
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

/// Keeps [header] at the top of the screen while [scroll] moves [body] below it.
class _WithHeader extends StatelessWidget {
  const _WithHeader({
    required this.scroll,
    required this.header,
    required this.body,
  });

  final ScrollController scroll;
  final Widget header;
  final Widget body;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Padding(
        padding: const EdgeInsets.only(top: gridHeaderHeight),
        child: body,
      ),
      AnimatedBuilder(
        animation: scroll,
        builder: (context, header) {
          // Before the first layout there is no position yet.
          final offset = scroll.hasClients
              ? scroll.position.pixels - tabPadding(context).top
              : 0.0;
          return Transform.translate(
            offset: Offset(0, offset < 0 ? 0 : offset),
            child: header,
          );
        },
        child: ColoredBox(
          color: Theme.of(context).colorScheme.surfaceContainerLow,
          child: header,
        ),
      ),
    ],
  );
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
              ? BorderSide(color: colors.outlineVariant)
              : BorderSide.none,
          right: rightBorder
              ? BorderSide(color: colors.outlineVariant)
              : BorderSide.none,
          top: topBorder
              ? BorderSide(color: colors.outlineVariant)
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
    required this.onTap,
  });

  final ScheduleItem item;
  final bool isPast;
  final List<TimeRange> overlapSegments;
  final int visibleStartMinute;
  final int visibleEndMinute;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    // A class that is over is grey.
    final (:behind, :icon) = isPast
        ? (
            behind: colors.surfaceContainerHighest,
            icon: colors.onSurfaceVariant,
          )
        : subjectColors(item.color, colors.brightness);
    final small = theme.textTheme.labelSmall?.copyWith(
      letterSpacing: 0,
      color: icon,
    );
    final corners = BorderRadius.circular(12);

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
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: behind,
        borderRadius: corners,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final height = constraints.maxHeight;
              return Stack(
                children: [
                  if (!isPast) ..._buildClashes(height, colors),
                  // Clip rather than overflow when the block is too short
                  // for its text (short classes or large text sizes).
                  SingleChildScrollView(
                    physics: const NeverScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 2,
                      children: [
                        Text(
                          item.title,
                          maxLines: height >= 96 ? 2 : 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelLarge?.copyWith(
                            letterSpacing: 0,
                            fontWeight: FontWeight.w600,
                            color: icon,
                          ),
                        ),
                        // Show only what fits.
                        if (height >= 56)
                          Text(
                            item.timeRange,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: small,
                          ),
                        if (height >= 70 && item.room.isNotEmpty)
                          Text(
                            item.room,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: small,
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

  /// Soft red with a red edge, only for the time shared with another class.
  Iterable<Widget> _buildClashes(double height, ColorScheme colors) sync* {
    int visible(int minute) =>
        minute.clamp(visibleStartMinute, visibleEndMinute).toInt();
    final start = visible(item.startMinute);
    final end = visible(item.endMinute);
    final duration = (end - start).clamp(1, minutesPerDay);
    for (final segment in overlapSegments) {
      if (!segment.overlaps(start, end)) continue;
      final from = segment.startMinute.clamp(start, end);
      final to = segment.endMinute.clamp(start, end);
      yield Positioned(
        left: 0,
        right: 0,
        top: (from - start) / duration * height,
        height: (to - from) / duration * height,
        child: DecoratedBox(
          key: const ValueKey('overlap-segment'),
          decoration: BoxDecoration(
            color: colors.errorContainer,
            border: Border(left: BorderSide(color: colors.error, width: 4)),
          ),
        ),
      );
    }
  }
}
