import 'package:flutter/material.dart';

import '../constants.dart';
import '../models/schedule_item.dart';
import '../utils/time_formatting.dart';

class ScheduleEditorSheet extends StatefulWidget {
  const ScheduleEditorSheet({
    super.key,
    required this.initialDayIndex,
    this.item,
  });

  final int initialDayIndex;
  final ScheduleItem? item;

  @override
  State<ScheduleEditorSheet> createState() => _ScheduleEditorSheetState();
}

class _ScheduleEditorSheetState extends State<ScheduleEditorSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _roomController;
  late final TextEditingController _instructorController;
  late int _dayIndex;
  late int _startMinute;
  late int _endMinute;
  late Color _color;
  late int _reminderMinutesBefore;

  bool get _isEditing => widget.item != null;

  @override
  void initState() {
    super.initState();
    final item = widget.item;
    _titleController = TextEditingController(text: item?.title ?? '');
    _roomController = TextEditingController(text: item?.room ?? '');
    _instructorController = TextEditingController(text: item?.instructor ?? '');
    _dayIndex = item?.dayIndex ?? widget.initialDayIndex;
    _startMinute = item?.startMinute ?? minutes(defaultClassStartHour, 0);
    _endMinute = item?.endMinute ?? minutes(defaultClassEndHour, 0);
    _color = item?.color ?? defaultClassColor;
    _reminderMinutesBefore = item?.reminderMinutesBefore ?? 0;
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
        _startMinute = minute;
        if (_endMinute <= _startMinute) {
          _endMinute = (_startMinute + minutesPerHour)
              .clamp(0, minutesPerDay)
              .toInt();
        }
      } else {
        _endMinute = minute;
      }
    });
  }

  void _save() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_endMinute <= _startMinute) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('End time must be after start time.')),
      );
      return;
    }

    final existing = widget.item;
    final item = ScheduleItem(
      id: existing?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
      title: _titleController.text.trim(),
      room: _roomController.text.trim(),
      instructor: _instructorController.text.trim(),
      dayIndex: _dayIndex,
      startMinute: _startMinute,
      endMinute: _endMinute,
      color: _color,
      reminderMinutesBefore: _reminderMinutesBefore,
    );

    Navigator.of(context).pop(item);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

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
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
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
                      color: colors.onSurface,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  _isEditing ? 'Edit class' : 'Add a class',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: colors.onSurface,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 18),
                TextFormField(
                  controller: _titleController,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Subject',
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
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Room',
                          prefixIcon: Icon(Icons.place_outlined),
                        ),
                        validator: _requiredValidator,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _instructorController,
                        textInputAction: TextInputAction.done,
                        decoration: const InputDecoration(
                          labelText: 'Teacher',
                          prefixIcon: Icon(Icons.person_outline),
                        ),
                        validator: _requiredValidator,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<int>(
                  initialValue: _dayIndex,
                  decoration: const InputDecoration(
                    labelText: 'Day',
                    prefixIcon: Icon(Icons.calendar_month_outlined),
                  ),
                  items: [
                    for (var i = 0; i < weekdayNames.length; i++)
                      DropdownMenuItem(value: i, child: Text(weekdayNames[i])),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _dayIndex = value);
                    }
                  },
                ),
                const SizedBox(height: 14),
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
                        onPressed: () => _pickTime(start: false),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Text(
                  'Subject color',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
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
                const SizedBox(height: 14),
                DropdownButtonFormField<int>(
                  initialValue: _reminderMinutesBefore,
                  decoration: const InputDecoration(
                    labelText: 'Reminder',
                    prefixIcon: Icon(Icons.notifications_outlined),
                  ),
                  items: [
                    for (final minutesBefore in reminderMinuteOptions)
                      DropdownMenuItem(
                        value: minutesBefore,
                        child: Text(_reminderOptionLabel(minutesBefore)),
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
                        child: const Text('Cancel'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _save,
                        icon: const Icon(Icons.save_outlined),
                        label: Text(_isEditing ? 'Save' : 'Add'),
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

  static String _reminderOptionLabel(int minutesBefore) {
    if (minutesBefore == 0) {
      return 'Off';
    }
    if (minutesBefore == 60) {
      return '1 hour before';
    }
    return '$minutesBefore minutes before';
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
  });

  final String label;
  final String value;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        backgroundColor: colors.surface,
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
