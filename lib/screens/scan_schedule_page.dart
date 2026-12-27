import 'dart:io';

import 'package:flutter/material.dart';

import '../constants.dart';
import '../models/schedule_item.dart';
import '../services/schedule_ocr_service.dart';
import '../utils/schedule_text_parser.dart';
import '../utils/schedule_utils.dart';
import '../widgets/bar_title.dart';
import '../widgets/buddy.dart';
import '../widgets/empty_message.dart';
import '../widgets/group.dart';
import '../widgets/line_icon.dart';
import '../widgets/page_padding.dart';
import '../widgets/reminder_sheet.dart';
import '../widgets/row_icon.dart';
import '../widgets/section_title.dart';
import '../widgets/subject_picture.dart';
import '../widgets/tip_card.dart';
import 'schedule_editor_page.dart';

/// Runs OCR on a schedule photo and lets the user review the detected classes
/// before importing them. Pops with the list of [ScheduleItem]s to add.
class ScanSchedulePage extends StatefulWidget {
  const ScanSchedulePage({
    super.key,
    required this.imagePath,
    required this.existingItems,
    this.ocrService = const ScheduleOcrService(),
  });

  final String imagePath;
  final List<ScheduleItem> existingItems;
  final ScheduleOcrService ocrService;

  @override
  State<ScanSchedulePage> createState() => _ScanSchedulePageState();
}

class _ScanSchedulePageState extends State<ScanSchedulePage> {
  bool _loading = true;
  String? _error;
  List<String> _rows = const [];
  final List<ScheduleItem> _items = [];
  final Set<String> _selectedIds = {};
  final Set<String> _duplicateIds = {};
  int _reminderMinutesBefore = 0;

  @override
  void initState() {
    super.initState();
    _scan();
  }

  Future<void> _scan() async {
    try {
      final rows = await widget.ocrService.recognizeRows(widget.imagePath);
      final parsed = parseScheduleText(rows);
      if (!mounted) {
        return;
      }

      final idBase = DateTime.now().microsecondsSinceEpoch;
      final titleColors = <String, Color>{};
      final items = <ScheduleItem>[];
      for (var i = 0; i < parsed.length; i++) {
        final entry = parsed[i];
        final color = titleColors.putIfAbsent(
          entry.title.toLowerCase(),
          () =>
              classColorOptions[titleColors.length % classColorOptions.length],
        );
        items.add(
          ScheduleItem(
            id: 'ocr-$idBase-$i',
            title: entry.title,
            room: entry.room,
            instructor: entry.instructor,
            dayIndex: entry.dayIndex,
            startMinute: entry.startMinute,
            endMinute: entry.endMinute,
            color: color,
          ),
        );
      }

      setState(() {
        _rows = rows;
        _items.addAll(items);
        for (final item in items) {
          if (_isDuplicate(item)) {
            _duplicateIds.add(item.id);
          } else {
            _selectedIds.add(item.id);
          }
        }
        _loading = false;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _error = 'Could not read text from this image.';
        _loading = false;
      });
    } finally {
      // The picker hands us a private copy in the app's cache; don't keep
      // the user's photo around after reading it.
      _deleteImageCopy();
    }
  }

  void _deleteImageCopy() {
    try {
      final file = File(widget.imagePath);
      // Only ever remove the picker's temporary copy, never an original.
      final isTemporaryCopy =
          widget.imagePath.contains('/cache/') ||
          widget.imagePath.contains('/tmp/');
      if (isTemporaryCopy && file.existsSync()) {
        file.deleteSync();
      }
    } catch (_) {
      // Best effort: the OS clears the cache eventually anyway.
    }
  }

  bool _isDuplicate(ScheduleItem item) {
    return widget.existingItems.any(
      (existing) =>
          existing.dayIndex == item.dayIndex &&
          existing.startMinute == item.startMinute &&
          existing.endMinute == item.endMinute &&
          existing.title.toLowerCase() == item.title.toLowerCase(),
    );
  }

  Future<void> _editItem(int index) async {
    final item = _items[index];
    final result = await showScheduleEditor(
      context,
      initialDayIndex: item.dayIndex,
      item: item,
      otherItems: widget.existingItems,
    );
    if (result == null || !mounted) {
      return;
    }
    if (result.deleted) {
      setState(() {
        _items.removeAt(index);
        _selectedIds.remove(item.id);
        _duplicateIds.remove(item.id);
      });
      return;
    }
    final edited = result.items.first;
    setState(() {
      _items[index] = edited;
      _selectedIds.add(edited.id);
      if (_isDuplicate(edited)) {
        _duplicateIds.add(edited.id);
      } else {
        _duplicateIds.remove(edited.id);
      }
    });
  }

  void _import() {
    Navigator.of(context).pop([
      for (final item in _items)
        if (_selectedIds.contains(item.id))
          // Classes edited individually keep their own reminder.
          item.reminderMinutesBefore > 0
              ? item
              : item.copyWith(reminderMinutesBefore: _reminderMinutesBefore),
    ]);
  }

  Future<void> _pickReminder() async {
    final picked = await showReminderSheet(
      context,
      title: 'Remind me',
      chosen: _reminderMinutesBefore,
    );
    if (picked != null) {
      setState(() => _reminderMinutesBefore = picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final padding = pagePadding(context);
    return Scaffold(
      appBar: AppBar(title: const BarTitle('Scan schedule')),
      body: SafeArea(
        child: _loading
            ? const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Buddy(),
                    SizedBox(height: 20),
                    CircularProgressIndicator(),
                    SizedBox(height: 16),
                    Text('Reading your schedule...'),
                  ],
                ),
              )
            : Column(
                children: [
                  Expanded(
                    child: ListView(
                      padding: padding,
                      children: [
                        ..._buildResult(),
                        if (_rows.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          _buildText(),
                        ],
                      ],
                    ),
                  ),
                  if (_items.isNotEmpty)
                    Padding(
                      padding: padding.copyWith(top: 8, bottom: 12),
                      child: FilledButton(
                        onPressed: _selectedIds.isEmpty ? null : _import,
                        child: Text(
                          _selectedIds.isEmpty
                              ? 'Choose a class to add'
                              : 'Add ${classCount(_selectedIds.length)}',
                        ),
                      ),
                    ),
                ],
              ),
      ),
    );
  }

  List<Widget> _buildResult() {
    if (_error case final error?) {
      return [
        EmptyMessage(title: error, body: 'Try again with another photo.'),
      ];
    }
    if (_items.isEmpty) {
      return const [
        EmptyMessage(
          title: 'No classes found',
          body:
              'Each class needs a day (like Mon or MWF) and a time (like '
              '8:00-9:30 AM). Use a sharp photo with good light.',
        ),
      ];
    }
    return [
      TipCard(
        title: 'I found ${classCount(_items.length)}!',
        body: 'Tap one to fix what I read wrong.',
      ),
      const SizedBox(height: 12),
      Group(
        children: [
          for (final (i, item) in _items.indexed)
            _ScannedClassTile(
              item: item,
              selected: _selectedIds.contains(item.id),
              duplicate: _duplicateIds.contains(item.id),
              clashes: _duplicateIds.contains(item.id)
                  ? const []
                  : clashingItems(
                      others: widget.existingItems,
                      dayIndex: item.dayIndex,
                      startMinute: item.startMinute,
                      endMinute: item.endMinute,
                    ),
              onSelectedChanged: (selected) => setState(() {
                if (selected) {
                  _selectedIds.add(item.id);
                } else {
                  _selectedIds.remove(item.id);
                }
              }),
              onTap: () => _editItem(i),
            ),
        ],
      ),
      const SectionTitle('For all of them', top: 24),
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
    ];
  }

  /// What was read from the photo, to check when a class is missing.
  Widget _buildText() {
    final theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        shape: const Border(),
        iconColor: theme.colorScheme.onSurfaceVariant,
        textColor: theme.colorScheme.onSurface,
        leading: const RowIcon(Glyph.scan),
        title: const Text('Text in the photo'),
        trailing: const LineIcon(Glyph.chevronDown, size: 20),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SelectableText(_rows.join('\n'), style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}

class _ScannedClassTile extends StatelessWidget {
  const _ScannedClassTile({
    required this.item,
    required this.selected,
    required this.duplicate,
    required this.clashes,
    required this.onSelectedChanged,
    required this.onTap,
  });

  final ScheduleItem item;
  final bool selected;
  final bool duplicate;
  final List<ScheduleItem> clashes;
  final ValueChanged<bool> onSelectedChanged;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final where = [
      if (item.room.isNotEmpty) item.room,
      if (item.instructor.isNotEmpty) item.instructor,
    ].join(' · ');
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
      leading: SubjectPicture(title: item.title, color: item.color),
      title: Text(item.title),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${weekdayShortNames[item.dayIndex]}, ${item.timeRange}'),
          if (where.isNotEmpty) Text(where),
          if (duplicate)
            const Text('Already in your timetable')
          else if (clashes.isNotEmpty)
            Text(
              'Clashes with ${clashes.first.title}',
              style: TextStyle(color: colors.error),
            ),
        ],
      ),
      trailing: Semantics(
        label: 'Add ${item.title}',
        child: Checkbox(
          value: selected,
          onChanged: (value) => onSelectedChanged(value ?? false),
        ),
      ),
    );
  }
}
