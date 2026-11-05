import 'dart:io';

import 'package:flutter/material.dart';

import '../constants.dart';
import '../models/schedule_item.dart';
import '../services/schedule_ocr_service.dart';
import '../utils/schedule_text_parser.dart';
import '../utils/schedule_utils.dart';
import '../widgets/schedule_editor_sheet.dart';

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

  @override
  Widget build(BuildContext context) {
    final selectedCount = _selectedIds.length;

    return Scaffold(
      appBar: AppBar(title: const Text('Scan schedule')),
      body: _buildBody(context),
      bottomNavigationBar: _loading || _items.isEmpty
          ? null
          : SafeArea(
              minimum: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: FilledButton.icon(
                onPressed: selectedCount == 0 ? null : _import,
                icon: const Icon(Icons.download_done_outlined),
                label: Text(
                  selectedCount == 1
                      ? 'Import 1 class'
                      : 'Import $selectedCount classes',
                ),
              ),
            ),
    );
  }

  Widget _buildBody(BuildContext context) {
    final theme = Theme.of(context);

    if (_loading) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Reading your schedule...'),
          ],
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        if (_error != null)
          _MessageCard(icon: Icons.error_outline, message: _error!)
        else if (_items.isEmpty)
          const _MessageCard(
            icon: Icons.search_off_outlined,
            message:
                'No classes were found. Make sure each class shows a day '
                '(e.g. Mon or MWF) and a time range (e.g. 8:00-9:30 AM), '
                'and that the photo is sharp and well lit.',
          )
        else ...[
          Text(
            'Review the classes found in your photo. Tap a class to fix '
            'anything that was read incorrectly.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<int>(
            isExpanded: true,
            initialValue: _reminderMinutesBefore,
            decoration: const InputDecoration(
              labelText: 'Reminder for imported classes',
              prefixIcon: Icon(Icons.notifications_outlined),
            ),
            items: [
              for (final minutesBefore in reminderMinuteOptions)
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
          const SizedBox(height: 12),
          for (var i = 0; i < _items.length; i++)
            _ScannedClassTile(
              item: _items[i],
              selected: _selectedIds.contains(_items[i].id),
              duplicate: _duplicateIds.contains(_items[i].id),
              clashes: _duplicateIds.contains(_items[i].id)
                  ? const []
                  : clashingItems(
                      others: widget.existingItems,
                      dayIndex: _items[i].dayIndex,
                      startMinute: _items[i].startMinute,
                      endMinute: _items[i].endMinute,
                    ),
              onSelectedChanged: (selected) => setState(() {
                if (selected) {
                  _selectedIds.add(_items[i].id);
                } else {
                  _selectedIds.remove(_items[i].id);
                }
              }),
              onTap: () => _editItem(i),
            ),
        ],
        if (_rows.isNotEmpty) ...[
          const SizedBox(height: 12),
          Card(
            margin: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: ExpansionTile(
              leading: const Icon(Icons.text_snippet_outlined),
              title: const Text('Recognized text'),
              childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              expandedCrossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SelectableText(
                  _rows.join('\n'),
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ],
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
    final details = [
      '${weekdayShortNames[item.dayIndex]} · ${item.timeRange}',
      if (item.room.isNotEmpty) item.room,
      if (item.instructor.isNotEmpty) item.instructor,
    ].join('\n');

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.fromLTRB(4, 4, 12, 4),
        leading: Checkbox(
          value: selected,
          onChanged: (value) => onSelectedChanged(value ?? false),
        ),
        title: Row(
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: item.color,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                item.title,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
        subtitle: Text.rich(
          TextSpan(
            text: details,
            children: [
              if (duplicate)
                const TextSpan(text: '\nAlready in your timetable')
              else if (clashes.isNotEmpty)
                TextSpan(
                  text: '\nClashes with ${clashes.first.title}',
                  style: TextStyle(
                    color: colors.error,
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ],
          ),
        ),
        trailing: Icon(Icons.edit_outlined, color: colors.onSurfaceVariant),
      ),
    );
  }
}

class _MessageCard extends StatelessWidget {
  const _MessageCard({required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon),
            const SizedBox(width: 12),
            Expanded(child: Text(message)),
          ],
        ),
      ),
    );
  }
}
