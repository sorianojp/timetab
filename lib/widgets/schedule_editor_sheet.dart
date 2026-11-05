import 'package:flutter/material.dart';

import '../constants.dart';
import '../models/schedule_item.dart';
import '../utils/schedule_utils.dart';
import '../utils/time_formatting.dart';

/// What the editor sheet returns: saved classes (one per selected day) or a
/// request to delete the class being edited.
class ScheduleEditorResult {
  const ScheduleEditorResult.saved(this.items) : deleted = false;
  const ScheduleEditorResult.deleted() : items = const [], deleted = true;

  final List<ScheduleItem> items;
  final bool deleted;
}

Future<ScheduleEditorResult?> showScheduleEditor(
  BuildContext context, {
  required int initialDayIndex,
  ScheduleItem? item,
  int? initialStartMinute,
  bool allowDelete = true,
  List<ScheduleItem> otherItems = const [],
}) {
  return showModalBottomSheet<ScheduleEditorResult>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (context) => ScheduleEditorSheet(
      initialDayIndex: initialDayIndex,
      item: item,
      initialStartMinute: initialStartMinute,
      allowDelete: allowDelete,
      otherItems: otherItems,
    ),
  );
}

class ScheduleEditorSheet extends StatefulWidget {
  const ScheduleEditorSheet({
    super.key,
    required this.initialDayIndex,
    this.item,
    this.initialStartMinute,
    this.allowDelete = true,
    this.otherItems = const [],
  });

  final int initialDayIndex;
  final ScheduleItem? item;
  final int? initialStartMinute;
  final bool allowDelete;

  /// Existing classes, used to warn about time clashes.
  final List<ScheduleItem> otherItems;

  @override
  State<ScheduleEditorSheet> createState() => _ScheduleEditorSheetState();
}

class _ScheduleEditorSheetState extends State<ScheduleEditorSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _roomController;
  late final TextEditingController _instructorController;
  late Set<int> _days;
  late int _startMinute;
  late int _endMinute;
  late Color _color;
  late int _reminderMinutesBefore;
  late WeekPattern _weekPattern;
  String? _daysError;

  bool get _isEditing => widget.item != null;
  bool get _timeInvalid => _endMinute <= _startMinute;

  List<ScheduleItem> get _clashes {
    if (_timeInvalid) {
      return const [];
    }
    return [
      for (final day in _days.toList()..sort())
        ...clashingItems(
          others: widget.otherItems,
          dayIndex: day,
          startMinute: _startMinute,
          endMinute: _endMinute,
          ignoreId: widget.item?.id,
          weekPattern: _weekPattern,
        ),
    ];
  }

  @override
  void initState() {
    super.initState();
    final item = widget.item;
    _titleController = TextEditingController(text: item?.title ?? '');
    _roomController = TextEditingController(text: item?.room ?? '');
    _instructorController = TextEditingController(text: item?.instructor ?? '');
    _days = {item?.dayIndex ?? widget.initialDayIndex};
    _startMinute =
        item?.startMinute ??
        widget.initialStartMinute ??
        minutes(defaultClassStartHour, 0);
    _endMinute =
        item?.endMinute ??
        (_startMinute + (defaultClassEndHour - defaultClassStartHour) * 60)
            .clamp(0, minutesPerDay)
            .toInt();
    _color = item?.color ?? defaultClassColor;
    _reminderMinutesBefore = item?.reminderMinutesBefore ?? 0;
    _weekPattern = item?.weekPattern ?? WeekPattern.everyWeek;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _roomController.dispose();
    _instructorController.dispose();
    super.dispose();
  }

  Future<void> _pickTime({required bool start}) async {
    final currentMinute = start ? _startMinute : _endMinute;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: currentMinute ~/ minutesPerHour,
        minute: currentMinute % minutesPerHour,
      ),
    );

    if (picked == null) {
      return;
    }

    setState(() {
      final minute = minutes(picked.hour, picked.minute);
      if (start) {
        // Keep the class length when moving the start time.
        final duration = _timeInvalid
            ? minutesPerHour
            : _endMinute - _startMinute;
        _startMinute = minute;
        _endMinute = (_startMinute + duration).clamp(0, minutesPerDay).toInt();
      } else {
        _endMinute = minute;
      }
    });
  }

  void _toggleDay(int dayIndex) {
    setState(() {
      _daysError = null;
      if (_isEditing) {
        _days = {dayIndex};
      } else if (_days.contains(dayIndex)) {
        _days.remove(dayIndex);
      } else {
        _days.add(dayIndex);
      }
    });
  }

  void _save() {
    final formValid = _formKey.currentState!.validate();
    if (_days.isEmpty) {
      setState(() => _daysError = 'Pick at least one day');
    }
    if (!formValid || _days.isEmpty || _timeInvalid) {
      return;
    }

    final existing = widget.item;
    final idBase = DateTime.now().microsecondsSinceEpoch;
    final days = _days.toList()..sort();
    final items = [
      for (final day in days)
        ScheduleItem(
          id: existing?.id ?? (days.length == 1 ? '$idBase' : '$idBase-$day'),
          title: _titleController.text.trim(),
          room: _roomController.text.trim(),
          instructor: _instructorController.text.trim(),
          dayIndex: day,
          startMinute: _startMinute,
          endMinute: _endMinute,
          color: _color,
          reminderMinutesBefore: _reminderMinutesBefore,
          weekPattern: _weekPattern,
        ),
    ];

    Navigator.of(context).pop(ScheduleEditorResult.saved(items));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final saveLabel = _isEditing
        ? 'Save'
        : _days.length > 1
        ? 'Add ${_days.length} classes'
        : 'Add';

    return AnimatedPadding(
      duration: editorSheetAnimationDuration,
      curve: Curves.easeOut,
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(editorSheetRadius),
          ),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: colors.onSurface.withValues(alpha: 0.24),
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        _isEditing ? 'Edit class' : 'Add a class',
                        style: theme.textTheme.headlineSmall?.copyWith(
                          color: colors.onSurface,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    if (_isEditing && widget.allowDelete)
                      IconButton(
                        tooltip: 'Delete class',
                        color: colors.error,
                        onPressed: () => Navigator.of(
                          context,
                        ).pop(const ScheduleEditorResult.deleted()),
                        icon: const Icon(Icons.delete_outline),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _titleController,
                  autofocus: !_isEditing,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Subject',
                    hintText: 'e.g. General Mathematics',
                    prefixIcon: Icon(Icons.menu_book_outlined),
                  ),
                  validator: _requiredValidator,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _roomController,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Room',
                          hintText: 'Optional',
                          prefixIcon: Icon(Icons.place_outlined),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _instructorController,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.done,
                        decoration: const InputDecoration(
                          labelText: 'Teacher',
                          hintText: 'Optional',
                          prefixIcon: Icon(Icons.person_outline),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                _SectionLabel(
                  _isEditing ? 'Day' : 'Days',
                  helper: _isEditing ? null : 'Select every day it meets',
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    for (
                      var day = 0;
                      day < weekdayShortNames.length;
                      day++
                    ) ...[
                      Expanded(
                        child: _DayToggle(
                          label: weekdayShortNames[day],
                          selected: _days.contains(day),
                          onTap: () => _toggleDay(day),
                        ),
                      ),
                      if (day < weekdayShortNames.length - 1)
                        const SizedBox(width: 6),
                    ],
                  ],
                ),
                if (_daysError != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    _daysError!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.error,
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: _TimeButton(
                        label: 'Start',
                        value: formatMinute(_startMinute),
                        onPressed: () => _pickTime(start: true),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _TimeButton(
                        label: 'End',
                        value: formatMinute(_endMinute),
                        error: _timeInvalid,
                        onPressed: () => _pickTime(start: false),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  _timeInvalid
                      ? 'End time must be after start time'
                      : 'Duration: ${formatDuration(_endMinute - _startMinute)}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: _timeInvalid
                        ? colors.error
                        : colors.onSurface.withValues(alpha: 0.6),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (_clashes.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  _ClashWarning(clashes: _clashes),
                ],
                const SizedBox(height: 18),
                const _SectionLabel(
                  'Repeats',
                  helper: 'Week A/B alternate from the term start',
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<WeekPattern>(
                    showSelectedIcon: false,
                    segments: [
                      for (final pattern in WeekPattern.values)
                        ButtonSegment(
                          value: pattern,
                          label: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(pattern.label),
                          ),
                        ),
                    ],
                    selected: {_weekPattern},
                    onSelectionChanged: (selection) =>
                        setState(() => _weekPattern = selection.first),
                  ),
                ),
                const SizedBox(height: 18),
                const _SectionLabel('Subject color'),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (
                      var index = 0;
                      index < classColorOptions.length;
                      index++
                    )
                      _SubjectColorChip(
                        color: classColorOptions[index],
                        label: classColorNames[index],
                        selected: _color == classColorOptions[index],
                        onSelected: () =>
                            setState(() => _color = classColorOptions[index]),
                      ),
                  ],
                ),
                const SizedBox(height: 18),
                DropdownButtonFormField<int>(
                  isExpanded: true,
                  initialValue: _reminderMinutesBefore,
                  decoration: const InputDecoration(
                    labelText: 'Reminder',
                    prefixIcon: Icon(Icons.notifications_outlined),
                  ),
                  items: [
                    // Include a value restored from a backup even if it is
                    // not one of the standard choices.
                    for (final minutesBefore in {
                      ...reminderMinuteOptions,
                      _reminderMinutesBefore,
                    }.toList()..sort())
                      DropdownMenuItem(
                        value: minutesBefore,
                        child: Text(reminderOptionLabel(minutesBefore)),
                      ),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _reminderMinutesBefore = value);
                    }
                  },
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(context).pop(),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(50),
                        ),
                        child: const Text('Cancel'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _save,
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(50),
                        ),
                        icon: Icon(
                          _isEditing ? Icons.save_outlined : Icons.add,
                        ),
                        label: Text(saveLabel),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String? _requiredValidator(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Required';
    }
    return null;
  }
}

class _ClashWarning extends StatelessWidget {
  const _ClashWarning({required this.clashes});

  final List<ScheduleItem> clashes;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final first = clashes.first;
    final more = clashes.length - 1;

    return Container(
      key: const ValueKey('clash-warning'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.error.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(appControlRadius),
        border: Border.all(color: colors.error.withValues(alpha: 0.5)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.warning_amber_rounded, color: colors.error, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Clashes with ${first.title} '
              '(${weekdayShortNames[first.dayIndex]} ${first.timeRange})'
              '${more > 0 ? ' and $more more' : ''}. '
              'You can still save it.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onSurface,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.label, {this.helper});

  final String label;
  final String? helper;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Text(
          label,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        if (helper != null) ...[
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              helper!,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _DayToggle extends StatelessWidget {
  const _DayToggle({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? colors.primary : colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: selected
                ? colors.primary
                : colors.onSurface.withValues(alpha: 0.18),
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: SizedBox(
            height: 44,
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  style: TextStyle(
                    color: selected ? colors.onPrimary : colors.onSurface,
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SubjectColorChip extends StatelessWidget {
  const _SubjectColorChip({
    required this.color,
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final Color color;
  final String label;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final selectedForeground =
        ThemeData.estimateBrightnessForColor(color) == Brightness.dark
        ? Colors.white
        : Colors.black;

    return ChoiceChip(
      key: ValueKey('subject-color-$label'),
      selected: selected,
      onSelected: (_) => onSelected(),
      selectedColor: color,
      backgroundColor: colors.surface,
      avatar: CircleAvatar(
        backgroundColor: selected
            ? selectedForeground.withValues(alpha: 0.18)
            : color,
        radius: 9,
        child: selected
            ? Icon(Icons.check, size: 14, color: selectedForeground)
            : null,
      ),
      label: Text(label),
      labelStyle: TextStyle(
        color: selected ? selectedForeground : colors.onSurface,
        fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
      ),
      side: BorderSide(
        color: selected ? color : colors.onSurface.withValues(alpha: 0.18),
        width: selected ? 2 : 1,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(appControlRadius),
      ),
      showCheckmark: false,
    );
  }
}

class _TimeButton extends StatelessWidget {
  const _TimeButton({
    required this.label,
    required this.value,
    required this.onPressed,
    this.error = false,
  });

  final String label;
  final String value;
  final VoidCallback onPressed;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        backgroundColor: colors.surface,
        side: error ? BorderSide(color: colors.error, width: 1.5) : null,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(appControlRadius),
        ),
      ),
      child: Row(
        children: [
          const Icon(Icons.access_time, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                FittedBox(
                  alignment: Alignment.centerLeft,
                  fit: BoxFit.scaleDown,
                  child: Text(
                    value,
                    style: TextStyle(
                      color: colors.onSurface,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
