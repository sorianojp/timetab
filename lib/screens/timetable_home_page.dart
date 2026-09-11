import 'dart:convert';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../constants.dart';
import '../models/schedule_item.dart';
import '../services/class_reminder_service.dart';
import '../utils/schedule_utils.dart';
import '../utils/time_formatting.dart';
import '../widgets/overview_column.dart';
import '../widgets/schedule_editor_sheet.dart';
import '../widgets/schedule_grid_page.dart';
import '../widgets/schedule_list_page.dart';

class TimetableHomePage extends StatefulWidget {
  const TimetableHomePage({
    super.key,
    required this.studentName,
    required this.darkMode,
    required this.onDarkModeChanged,
  });

  final String studentName;
  final bool darkMode;
  final ValueChanged<bool> onDarkModeChanged;

  @override
  State<TimetableHomePage> createState() => _TimetableHomePageState();
}

class _TimetableHomePageState extends State<TimetableHomePage> {
  final List<ScheduleItem> _items = [];

  late int _selectedDayIndex = _defaultDayIndex();
  int _selectedPageIndex = 0;
  int _localChangeVersion = 0;

  @override
  void initState() {
    super.initState();
    _loadStoredItems();
  }

  static int _defaultDayIndex() {
    return currentSchoolDayIndex();
  }

  List<ScheduleItem> get _selectedDayItems {
    final selectedItems =
        _items.where((item) => item.dayIndex == _selectedDayIndex).toList()
          ..sort((a, b) => a.startMinute.compareTo(b.startMinute));
    return selectedItems;
  }

  int get _todayIndex => _defaultDayIndex();

  List<ScheduleItem> get _todayItems {
    final items = _items.where((item) => item.dayIndex == _todayIndex).toList()
      ..sort((a, b) => a.startMinute.compareTo(b.startMinute));
    return items;
  }

  ScheduleItem? get _nextClass {
    final now = DateTime.now();
    final nowMinutes = minutes(now.hour, now.minute);
    for (final item in _todayItems) {
      if (item.endMinute > nowMinutes) {
        return item;
      }
    }
    return null;
  }

  int get _weeklyClassCount => _items.length;

  int get _weeklyMinutes =>
      _items.fold(0, (total, item) => total + item.durationMinutes);

  Set<String> get _conflictingIds => {};

  Future<void> _loadStoredItems() async {
    final changeVersionAtLoadStart = _localChangeVersion;
    final preferences = await SharedPreferences.getInstance();
    await preferences.reload();
    final storedItems = preferences.getString(scheduleStorageKey);

    if (!mounted) {
      return;
    }

    if (storedItems == null) {
      return;
    }

    try {
      final decoded = jsonDecode(storedItems) as List<dynamic>;
      final decodedItems = decoded
          .whereType<Map<String, dynamic>>()
          .map(ScheduleItem.fromJson)
          .toList();
      final restoredItems = decodedItems
          .where((item) => !removedDemoScheduleIds.contains(item.id))
          .toList();

      if (changeVersionAtLoadStart != _localChangeVersion) {
        return;
      }

      setState(() {
        _items
          ..clear()
          ..addAll(restoredItems);
      });
      if (restoredItems.length != decodedItems.length) {
        await _saveItems();
      }
    } on FormatException {
      _showSaveError();
    } on TypeError {
      _showSaveError();
    }
  }

  Future<bool> _saveItems() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final encodedItems = jsonEncode(
        _items.map((item) => item.toJson()).toList(),
      );
      return preferences.setString(scheduleStorageKey, encodedItems);
    } catch (_) {
      return false;
    }
  }

  void _showSaveError() {
    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Could not save your timetable on this device.'),
      ),
    );
  }

  Future<void> _openEditor({ScheduleItem? item}) async {
    final saved = await showModalBottomSheet<ScheduleItem>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (context) =>
          ScheduleEditorSheet(initialDayIndex: _selectedDayIndex, item: item),
    );

    if (saved == null) {
      return;
    }

    setState(() {
      final existingIndex = _items.indexWhere(
        (current) => current.id == saved.id,
      );
      if (existingIndex == -1) {
        _items.add(saved);
      } else {
        _items[existingIndex] = saved;
      }
      _selectedDayIndex = saved.dayIndex;
      _localChangeVersion++;
    });
    final savedLocally = await _saveItems();
    if (!savedLocally) {
      _showSaveError();
      return;
    }
    if (saved.reminderMinutesBefore > 0 ||
        (item?.reminderMinutesBefore ?? 0) > 0) {
      await _syncReminder(saved);
    }
  }

  Future<void> _syncReminder(ScheduleItem item) async {
    final result = await ClassReminderService.instance.syncItem(item);
    if (!mounted) {
      return;
    }
    final message = switch (result) {
      ReminderSyncResult.permissionDenied =>
        'Allow notifications in device settings to receive class reminders.',
      ReminderSyncResult.unsupported =>
        'Class reminders are not supported on this platform.',
      ReminderSyncResult.failed => 'Could not schedule this class reminder.',
      _ => null,
    };
    if (message != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  void _deleteItem(ScheduleItem item) {
    setState(() {
      _items.removeWhere((current) => current.id == item.id);
      _localChangeVersion++;
    });
    _saveItems().then((savedLocally) {
      if (!savedLocally) {
        _showSaveError();
      }
    });
    if (item.reminderMinutesBefore > 0) {
      ClassReminderService.instance.cancelItem(item.id);
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${item.title} removed'),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () {
            setState(() {
              _items.add(item);
              _localChangeVersion++;
            });
            _saveItems().then((savedLocally) {
              if (!savedLocally) {
                _showSaveError();
              }
            });
            if (item.reminderMinutesBefore > 0) {
              _syncReminder(item);
            }
          },
        ),
      ),
    );
  }

  Widget _buildDashboardPage(EdgeInsets pagePadding, bool wide) {
    return ListView(
      padding: EdgeInsets.fromLTRB(
        pagePadding.left,
        pagePadding.top,
        pagePadding.right,
        pagePadding.bottom,
      ),
      children: [
        Align(
          alignment: Alignment.topLeft,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: wide ? dashboardMaxWidth : double.infinity,
            ),
            child: OverviewColumn(
              studentName: widget.studentName,
              todayItems: _todayItems,
              nextClass: _nextClass,
              conflictingIds: _conflictingIds,
              weeklyClassCount: _weeklyClassCount,
              weeklyMinutes: _weeklyMinutes,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildListPage(EdgeInsets pagePadding) {
    return ScheduleListPage(
      pagePadding: pagePadding,
      selectedDayIndex: _selectedDayIndex,
      items: _selectedDayItems,
      conflictingIds: _conflictingIds,
      onDaySelected: (day) => setState(() => _selectedDayIndex = day),
      onAddClass: () => _openEditor(),
      onEdit: (item) => _openEditor(item: item),
      onDelete: _deleteItem,
    );
  }

  Widget _buildGridPage(EdgeInsets pagePadding) {
    return ScheduleGridPage(
      pagePadding: pagePadding,
      items: _items,
      conflictingIds: _conflictingIds,
      onAddClass: () => _openEditor(),
      onEdit: (item) => _openEditor(item: item),
      onDelete: _deleteItem,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      appBar: AppBar(
        title: const Text(appTitle),
        actions: [
          IconButton(
            onPressed: () => widget.onDarkModeChanged(!widget.darkMode),
            tooltip: widget.darkMode ? 'Use light mode' : 'Use dark mode',
            icon: Icon(
              widget.darkMode
                  ? Icons.light_mode_outlined
                  : Icons.dark_mode_outlined,
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      bottomNavigationBar: _TimetabBottomNavigationBar(
        selectedIndex: _selectedPageIndex,
        onDestinationSelected: (index) =>
            setState(() => _selectedPageIndex = index),
      ),
      body: SafeArea(
        top: false,
        bottom: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= wideLayoutBreakpoint;
            final pagePadding = EdgeInsets.fromLTRB(
              wide ? desktopPageHorizontalPadding : mobilePageHorizontalPadding,
              pageTopPadding,
              wide ? desktopPageHorizontalPadding : mobilePageHorizontalPadding,
              pageBottomPadding,
            );

            if (_selectedPageIndex == 0) {
              return _buildDashboardPage(pagePadding, wide);
            }
            if (_selectedPageIndex == 1) {
              return _buildListPage(pagePadding);
            }
            return _buildGridPage(pagePadding);
          },
        ),
      ),
    );
  }
}

class _TimetabBottomNavigationBar extends StatelessWidget {
  const _TimetabBottomNavigationBar({
    required this.selectedIndex,
    required this.onDestinationSelected,
  });

  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;

  static const _destinations = [
    _BottomNavDestination(
      label: 'Dashboard',
      icon: Icons.dashboard_outlined,
      selectedIcon: Icons.dashboard,
    ),
    _BottomNavDestination(
      label: 'List',
      icon: Icons.view_agenda_outlined,
      selectedIcon: Icons.view_agenda,
    ),
    _BottomNavDestination(
      label: 'Grid',
      icon: Icons.calendar_view_week_outlined,
      selectedIcon: Icons.calendar_view_week,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: colors.surface.withValues(alpha: 0.76),
                    border: Border.all(
                      color: colors.onSurface.withValues(alpha: 0.12),
                    ),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: SizedBox(
                    height: 72,
                    child: Padding(
                      padding: const EdgeInsets.all(5),
                      child: Row(
                        children: [
                          for (
                            var index = 0;
                            index < _destinations.length;
                            index++
                          ) ...[
                            Expanded(
                              child: _BottomNavItem(
                                destination: _destinations[index],
                                selected: index == selectedIndex,
                                onTap: () => onDestinationSelected(index),
                              ),
                            ),
                            if (index < _destinations.length - 1)
                              const SizedBox(width: 4),
                          ],
                        ],
                      ),
                    ),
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

class _BottomNavItem extends StatelessWidget {
  const _BottomNavItem({
    required this.destination,
    required this.selected,
    required this.onTap,
  });

  final _BottomNavDestination destination;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final foregroundColor = selected ? colors.onPrimary : colors.onSurface;

    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? colors.primary : Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(24),
          child: SizedBox(
            height: 58,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  selected ? destination.selectedIcon : destination.icon,
                  color: foregroundColor,
                  size: 22,
                ),
                const SizedBox(height: 3),
                Text(
                  destination.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: foregroundColor,
                    fontSize: 12,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w700,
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

class _BottomNavDestination {
  const _BottomNavDestination({
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}
