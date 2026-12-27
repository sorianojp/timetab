import 'package:flutter/material.dart';

import '../constants.dart';
import '../models/schedule_item.dart';
import '../services/class_alarm_service.dart';
import '../utils/schedule_utils.dart';
import '../utils/time_formatting.dart';
import '../widgets/bar_title.dart';
import '../widgets/group.dart';
import '../widgets/leave_guard.dart';
import '../widgets/line_icon.dart';
import '../widgets/page_padding.dart';
import '../widgets/reminder_sheet.dart';
import '../widgets/row_icon.dart';
import '../widgets/section_title.dart';
import '../widgets/subject_picture.dart';

/// What the editor returns: saved classes (one per selected day) or a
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
  List<ScheduleItem> otherItems = const [],
}) {
  return Navigator.of(context).push<ScheduleEditorResult>(
    MaterialPageRoute(
      builder: (context) => ScheduleEditorPage(
        initialDayIndex: initialDayIndex,
        item: item,
        initialStartMinute: initialStartMinute,
        otherItems: otherItems,
      ),
    ),
  );
}

class ScheduleEditorPage extends StatefulWidget {
  const ScheduleEditorPage({
    super.key,
    required this.initialDayIndex,
    this.item,
    this.initialStartMinute,
    this.otherItems = const [],
  });

  final int initialDayIndex;
  final ScheduleItem? item;
  final int? initialStartMinute;

  /// Existing classes, used to warn about time clashes.
  final List<ScheduleItem> otherItems;

  @override
  State<ScheduleEditorPage> createState() => _ScheduleEditorPageState();
}

class _ScheduleEditorPageState extends State<ScheduleEditorPage> {
  final _formKey = GlobalKey<FormState>();
  final _alarmChoiceKey = GlobalKey();
  late final TextEditingController _titleController;
  late final TextEditingController _roomController;
  late final TextEditingController _instructorController;
  late Set<int> _days;
  late int _startMinute;
  late int _endMinute;
  late Color _color;
  late int _reminderMinutesBefore;
  late bool _alarm;
  late WeekPattern _weekPattern;
  String? _daysError;

  /// Something is different from when the page opened.
  bool _changed = false;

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
    _alarm = item?.alarm ?? false;
    _weekPattern = item?.weekPattern ?? WeekPattern.everyWeek;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _roomController.dispose();
    _instructorController.dispose();
    super.dispose();
  }

  void _change(VoidCallback change) => setState(() {
    change();
    _changed = true;
  });

  /// Otherwise the keyboard comes back after choosing, and hides the choice.
  void _leaveTextField() => FocusManager.instance.primaryFocus?.unfocus();

  Future<void> _pickReminder() async {
    _leaveTextField();
    final picked = await showReminderSheet(
      context,
      title: 'Remind me',
      chosen: _reminderMinutesBefore,
    );
    if (picked != null) {
      _change(() => _reminderMinutesBefore = picked);
      WidgetsBinding.instance.addPostFrameCallback((_) => _showAlarmChoice());
    }
  }

  /// The choice appears at the end of the form, often below the screen.
  void _showAlarmChoice() {
    final choice = _alarmChoiceKey.currentContext;
    if (choice != null) {
      Scrollable.ensureVisible(
        choice,
        duration: const Duration(milliseconds: 200),
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
      );
    }
  }

  Future<void> _pickTime({required bool start}) async {
    _leaveTextField();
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

    _change(() {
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
    _change(() {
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
          alarm: _alarm,
          weekPattern: _weekPattern,
        ),
    ];

    Navigator.of(context).pop(ScheduleEditorResult.saved(items));
  }

  @override
  Widget build(BuildContext context) {
    final padding = pagePadding(context, top: 8);
    return LeaveGuard(
      changed: _changed,
      child: Scaffold(
        appBar: AppBar(
          title: BarTitle(_isEditing ? 'Edit class' : 'Add a class'),
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: padding,
                  child: Form(key: _formKey, child: _buildFields()),
                ),
              ),
              Padding(
                padding: padding.copyWith(bottom: 12),
                child: FilledButton(
                  onPressed: _save,
                  child: Text(
                    _isEditing
                        ? 'Save'
                        : _days.length > 1
                        ? 'Add ${_days.length} classes'
                        : 'Add',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFields() {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final clashes = _clashes;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextFormField(
          controller: _titleController,
          autofocus: !_isEditing,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.next,
          onChanged: (_) => _change(() {}),
          decoration: const InputDecoration(
            labelText: 'Subject',
            hintText: 'e.g. General Mathematics',
          ),
          validator: (value) => value == null || value.trim().isEmpty
              ? 'Please enter the subject'
              : null,
        ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            Expanded(child: _buildOptional(_roomController, 'Room')),
            Expanded(
              child: _buildOptional(
                _instructorController,
                'Teacher',
                action: TextInputAction.done,
              ),
            ),
          ],
        ),
        SectionTitle(_isEditing ? 'Day' : 'Days', top: 24),
        if (_daysError != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(_daysError!, style: TextStyle(color: colors.error)),
          ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(8),
            // Seven days have to fit next to each other.
            child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: 1.2,
              child: Row(
                spacing: 4,
                children: [
                  for (var day = 0; day < weekdayShortNames.length; day++)
                    Expanded(
                      child: _DayToggle(
                        label: weekdayShortNames[day],
                        selected: _days.contains(day),
                        onTap: () => _toggleDay(day),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        const SectionTitle('Time', top: 24),
        Group(
          children: [
            _buildTime('Start', _startMinute, () => _pickTime(start: true)),
            _buildTime(
              'End',
              _endMinute,
              () => _pickTime(start: false),
              about: _timeInvalid
                  ? null
                  : 'Lasts ${formatDuration(_endMinute - _startMinute)}',
            ),
          ],
        ),
        if (_timeInvalid)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(
              'The class must end after it starts.',
              style: TextStyle(color: colors.error),
            ),
          ),
        if (clashes.isNotEmpty) ...[
          const SizedBox(height: 12),
          _ClashWarning(clashes: clashes),
        ],
        const SectionTitle('Repeats', top: 24),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final pattern in WeekPattern.values)
              ChoiceChip(
                label: Text(pattern.label),
                selected: _weekPattern == pattern,
                onSelected: (_) => _change(() => _weekPattern = pattern),
              ),
          ],
        ),
        if (_weekPattern != WeekPattern.everyWeek)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              'Week A is the first week of your term. Week B is the next one.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ),
        const SectionTitle('Subject color', top: 24),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: _buildColors(),
          ),
        ),
        const SizedBox(height: 16),
        Group(
          children: [
            ListTile(
              leading: const RowIcon(Glyph.bell),
              title: const Text('Reminder'),
              subtitle: Text(reminderOptionLabel(_reminderMinutesBefore)),
              trailing: const LineIcon(Glyph.chevronRight, size: 20),
              onTap: _pickReminder,
            ),
          ],
        ),
        if (_reminderMinutesBefore > 0 && ClassAlarmService.isSupported)
          Column(
            key: _alarmChoiceKey,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final alarm in [false, true])
                    ChoiceChip(
                      label: Text(alarm ? 'Alarm' : 'Notification'),
                      selected: _alarm == alarm,
                      onSelected: (_) => _change(() => _alarm = alarm),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                _alarm
                    ? 'Rings like an alarm clock until you stop it, usually even '
                          'when the phone is on silent.'
                    : 'Shows a message with one short sound.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        if (_isEditing) ...[
          const SizedBox(height: 16),
          TextButton(
            style: TextButton.styleFrom(
              backgroundColor: colors.errorContainer,
              foregroundColor: colors.onErrorContainer,
            ),
            onPressed: () =>
                Navigator.of(context).pop(const ScheduleEditorResult.deleted()),
            child: const Text('Delete class'),
          ),
        ],
      ],
    );
  }

  Widget _buildOptional(
    TextEditingController controller,
    String label, {
    TextInputAction action = TextInputAction.next,
  }) => TextFormField(
    controller: controller,
    textCapitalization: TextCapitalization.words,
    textInputAction: action,
    onChanged: (_) => _change(() {}),
    decoration: InputDecoration(labelText: label, hintText: 'Optional'),
  );

  Widget _buildTime(
    String label,
    int minute,
    VoidCallback onTap, {
    String? about,
  }) => ListTile(
    leading: RowIcon(label == 'Start' ? Glyph.clock : Glyph.flag),
    title: Text(label),
    subtitle: about == null ? null : Text(about),
    trailing: Text(
      formatMinute(minute),
      style: Theme.of(context).textTheme.titleMedium?.copyWith(
        color: Theme.of(context).colorScheme.primary,
      ),
    ),
    onTap: onTap,
  );

  /// Each color shows how the subject will look in the lists.
  Widget _buildColors() => MediaQuery.withClampedTextScaling(
    maxScaleFactor: 1.4,
    child: LayoutBuilder(
      builder: (context, box) => Wrap(
        children: [
          for (final (i, color) in classColorOptions.indexed)
            SizedBox(
              width: box.maxWidth / 4,
              child: PictureChoice(
                key: ValueKey('subject-color-${classColorNames[i]}'),
                picture: SubjectPicture(
                  title: _titleController.text,
                  color: color,
                ),
                label: classColorNames[i],
                isChosen: _color == color,
                onTap: () => _change(() => _color = color),
              ),
            ),
        ],
      ),
    ),
  );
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
    return Card(
      key: const ValueKey('clash-warning'),
      color: colors.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            LineIcon(Glyph.alert, size: 20, color: colors.onErrorContainer),
            Expanded(
              child: Text(
                'Clashes with ${first.title} '
                '(${weekdayShortNames[first.dayIndex]} ${first.timeRange})'
                '${more > 0 ? ' and $more more' : ''}. '
                'You can still save it.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.onErrorContainer,
                ),
              ),
            ),
          ],
        ),
      ),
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
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? colors.primary : colors.surface,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            height: 48,
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  style: theme.textTheme.labelLarge?.copyWith(
                    letterSpacing: 0,
                    color: selected ? colors.onPrimary : colors.onSurface,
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
