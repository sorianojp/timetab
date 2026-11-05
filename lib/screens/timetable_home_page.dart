import 'dart:async';
import 'dart:convert';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../constants.dart';
import '../models/schedule_item.dart';
import '../models/term_settings.dart';
import '../services/class_reminder_service.dart';
import '../services/home_widget_service.dart';
import '../services/schedule_ocr_service.dart';
import '../services/timetable_backup.dart';
import '../utils/schedule_utils.dart';
import '../widgets/overview_column.dart';
import '../widgets/schedule_editor_sheet.dart';
import '../widgets/schedule_grid_page.dart';
import '../widgets/schedule_list_page.dart';
import 'scan_schedule_page.dart';
import 'share_timetable_page.dart';
import 'term_settings_page.dart';

class TimetableHomePage extends StatefulWidget {
  const TimetableHomePage({
    super.key,
    required this.studentName,
    required this.darkMode,
    required this.onDarkModeChanged,
    required this.onStudentNameChanged,
  });

  final String studentName;
  final bool darkMode;
  final ValueChanged<bool> onDarkModeChanged;
  final Future<bool> Function(String name) onStudentNameChanged;

  @override
  State<TimetableHomePage> createState() => _TimetableHomePageState();
}

class _TimetableHomePageState extends State<TimetableHomePage> {
  final List<ScheduleItem> _items = [];
  TermSettings _term = TermSettings.empty;

  late int _selectedDayIndex = _defaultDayIndex();
  int _selectedPageIndex = 0;
  int _localChangeVersion = 0;
  DateTime _now = DateTime.now();
  Timer? _clockTimer;
  bool _itemsLoaded = false;
  String? _pendingReminderItemId;
  String? _highlightedItemId;
  Timer? _highlightTimer;
  StreamSubscription<String>? _reminderTapSubscription;
  bool _canPinWidget = false;

  @override
  void initState() {
    super.initState();
    _loadStoredItems();
    NextClassWidgetService.canPin().then((canPin) {
      if (mounted && canPin) {
        setState(() => _canPinWidget = true);
      }
    });
    _reminderTapSubscription = ClassReminderService.instance.openedItemIds
        .listen(_openClassFromReminder);
    ClassReminderService.instance.start().then((itemId) {
      if (itemId != null) {
        _openClassFromReminder(itemId);
      }
    });
    // Keep "now", "up next" and past-class states fresh.
    _clockTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      final now = DateTime.now();
      if (now.minute != _now.minute && mounted) {
        setState(() => _now = now);
      }
    });
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    _highlightTimer?.cancel();
    _reminderTapSubscription?.cancel();
    super.dispose();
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

  /// Classes actually happening today (skips holidays, days outside the
  /// term, and the other week of alternating classes).
  List<ScheduleItem> get _todayItems {
    final items = _items.where((item) => occursOn(item, _now, _term)).toList()
      ..sort((a, b) => a.startMinute.compareTo(b.startMinute));
    return items;
  }

  int get _weeklyClassCount => _items.length;

  int get _weeklyMinutes =>
      _items.fold(0, (total, item) => total + item.durationMinutes);

  Set<String> get _conflictingIds => conflictingItemIds(_items);

  /// Shows the class whose reminder was tapped: the List tab on its day,
  /// with the card briefly highlighted.
  void _openClassFromReminder(String itemId) {
    if (!mounted) {
      return;
    }
    if (!_itemsLoaded) {
      _pendingReminderItemId = itemId;
      return;
    }
    final index = _items.indexWhere((item) => item.id == itemId);
    if (index == -1) {
      return;
    }
    Navigator.of(context).popUntil((route) => route.isFirst);
    _highlightTimer?.cancel();
    setState(() {
      _selectedPageIndex = 1;
      _selectedDayIndex = _items[index].dayIndex;
      _highlightedItemId = itemId;
    });
    _highlightTimer = Timer(const Duration(seconds: 4), () {
      if (mounted) {
        setState(() => _highlightedItemId = null);
      }
    });
  }

  void _finishLoading() {
    _itemsLoaded = true;
    final pending = _pendingReminderItemId;
    _pendingReminderItemId = null;
    if (pending != null) {
      _openClassFromReminder(pending);
    }
  }

  Future<void> _loadStoredItems() async {
    try {
      await _readStoredItems();
    } finally {
      _finishLoading();
    }
  }

  Future<void> _readStoredItems() async {
    final changeVersionAtLoadStart = _localChangeVersion;
    final preferences = await SharedPreferences.getInstance();
    await preferences.reload();
    final storedItems = preferences.getString(scheduleStorageKey);
    final storedTerm = preferences.getString(termStorageKey);

    if (!mounted) {
      return;
    }

    if (storedTerm != null) {
      try {
        final term = TermSettings.fromJson(
          jsonDecode(storedTerm) as Map<String, dynamic>,
        );
        setState(() => _term = term);
      } catch (_) {
        // Ignore damaged term settings; classes still work without them.
      }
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
      // Rebuild scheduled reminders quietly (time zone changes, reinstalls,
      // restored data). Never prompts for permission.
      unawaited(
        ClassReminderService.instance.syncAll(restoredItems, term: _term),
      );
      unawaited(NextClassWidgetService.update(restoredItems, term: _term));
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

  Future<bool> _saveTerm() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      return preferences.setString(termStorageKey, jsonEncode(_term.toJson()));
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

  Future<void> _openEditor({
    ScheduleItem? item,
    int? dayIndex,
    int? startMinute,
  }) async {
    final result = await showScheduleEditor(
      context,
      initialDayIndex: dayIndex ?? _selectedDayIndex,
      item: item,
      initialStartMinute: startMinute,
      otherItems: List.unmodifiable(_items),
    );

    if (result == null || !mounted) {
      return;
    }
    if (result.deleted) {
      if (item != null) {
        _deleteItem(item);
      }
      return;
    }

    final savedItems = result.items;
    if (savedItems.isEmpty) {
      return;
    }
    setState(() {
      for (final saved in savedItems) {
        final existingIndex = _items.indexWhere(
          (current) => current.id == saved.id,
        );
        if (existingIndex == -1) {
          _items.add(saved);
        } else {
          _items[existingIndex] = saved;
        }
      }
      _selectedDayIndex = savedItems.first.dayIndex;
      _localChangeVersion++;
    });
    final savedLocally = await _saveItems();
    if (!savedLocally) {
      _showSaveError();
      return;
    }
    await _syncAllReminders(
      prompt: savedItems.any((saved) => saved.reminderMinutesBefore > 0),
    );
    if (item == null && savedItems.length > 1 && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Added ${savedItems.length} classes')),
      );
    }
  }

  Future<void> _changeName() async {
    final controller = TextEditingController(text: widget.studentName);
    final formKey = GlobalKey<FormState>();
    final name = await showDialog<String>(
      context: context,
      builder: (context) {
        void submit() {
          if (formKey.currentState!.validate()) {
            Navigator.of(context).pop(controller.text.trim());
          }
        }

        return AlertDialog(
          title: const Text('Your name'),
          content: Form(
            key: formKey,
            child: TextFormField(
              controller: controller,
              autofocus: true,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Name'),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Please enter your name'
                  : null,
              onFieldSubmitted: (_) => submit(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(onPressed: submit, child: const Text('Save')),
          ],
        );
      },
    );
    controller.dispose();
    if (name == null || name == widget.studentName) {
      return;
    }
    final saved = await widget.onStudentNameChanged(name);
    if (!saved) {
      _showSaveError();
    }
  }

  Future<void> _scanSchedule() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      useSafeArea: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ListTile(
              title: Text(
                'Scan a schedule',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
              subtitle: Text(
                'Take or choose a photo of your class schedule or '
                'registration form.',
              ),
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Take a photo'),
              onTap: () => Navigator.of(context).pop(ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose from gallery'),
              onTap: () => Navigator.of(context).pop(ImageSource.gallery),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (source == null || !mounted) {
      return;
    }

    final XFile? image;
    try {
      image = await ImagePicker().pickImage(source: source);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not open the camera or photo library.'),
          ),
        );
      }
      return;
    }
    if (image == null || !mounted) {
      return;
    }

    final imported = await Navigator.of(context).push<List<ScheduleItem>>(
      MaterialPageRoute(
        builder: (context) => ScanSchedulePage(
          imagePath: image!.path,
          existingItems: List.unmodifiable(_items),
        ),
      ),
    );
    if (imported == null || imported.isEmpty || !mounted) {
      return;
    }

    setState(() {
      _items.addAll(imported);
      _selectedDayIndex = imported.first.dayIndex;
      _localChangeVersion++;
    });
    final savedLocally = await _saveItems();
    if (!savedLocally) {
      _showSaveError();
      return;
    }
    await _syncAllReminders(
      prompt: imported.any((item) => item.reminderMinutesBefore > 0),
    );
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          imported.length == 1
              ? 'Imported 1 class'
              : 'Imported ${imported.length} classes',
        ),
      ),
    );
  }

  /// Rebuilds every reminder from the timetable and reports problems with a
  /// single message. Set [prompt] when the user just turned a reminder on, so
  /// notification permission is requested; otherwise this never prompts.
  /// Returns true when nothing went wrong.
  Future<bool> _syncAllReminders({bool prompt = false}) async {
    // Every timetable change comes through here, so keep the home screen
    // widget in step too.
    unawaited(NextClassWidgetService.update(List.of(_items), term: _term));
    final result = await ClassReminderService.instance.syncAll(
      List.of(_items),
      term: _term,
      requestPermission: prompt,
    );
    if (!mounted || !prompt) {
      return result != ReminderSyncResult.failed;
    }

    final message = switch (result) {
      ReminderSyncResult.permissionDenied =>
        'Allow notifications in device settings to receive class reminders.',
      ReminderSyncResult.unsupported =>
        'Class reminders are not supported on this platform.',
      ReminderSyncResult.failed => 'Could not schedule class reminders.',
      _ => null,
    };
    if (message != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
      return false;
    }
    if (result == ReminderSyncResult.scheduledInexact) {
      await _maybeAskForExactAlarms();
    }
    return true;
  }

  /// Android may delay reminders unless "Alarms & reminders" is allowed.
  /// Explain why and offer to open the setting, but only ask once.
  Future<void> _maybeAskForExactAlarms() async {
    final preferences = await SharedPreferences.getInstance();
    if (preferences.getBool(exactAlarmPromptedStorageKey) ?? false) {
      return;
    }
    await preferences.setBool(exactAlarmPromptedStorageKey, true);
    if (!mounted) {
      return;
    }

    final allow = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.alarm_on_outlined),
        title: const Text('Get reminders on time'),
        content: const Text(
          'To save battery, Android can deliver class reminders up to an '
          'hour late. Allow "Alarms & reminders" for TimeTab so they '
          'arrive exactly when you set them.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Not now'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Allow'),
          ),
        ],
      ),
    );
    if (allow != true) {
      return;
    }
    final granted = await ClassReminderService.instance.requestExactAlarms();
    if (granted) {
      await _syncAllReminders();
    }
  }

  Future<void> _backUpTimetable() async {
    if (_items.isEmpty) {
      return;
    }
    final box = context.findRenderObject() as RenderBox?;
    try {
      await shareBackup(
        _items,
        term: _term,
        sharePositionOrigin: box == null
            ? null
            : box.localToGlobal(Offset.zero) & box.size,
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not create the backup file.')),
        );
      }
    }
  }

  Future<void> _restoreTimetable() async {
    final String? text;
    try {
      text = await pickBackupText();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open that file.')),
        );
      }
      return;
    }
    if (text == null || !mounted) {
      return;
    }

    final List<ScheduleItem> restored;
    final TermSettings? restoredTerm;
    try {
      final contents = decodeBackup(text);
      restored = contents.items;
      restoredTerm = contents.term;
    } on FormatException catch (error) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
      return;
    }
    if (restored.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('That backup has no classes in it.')),
      );
      return;
    }

    final count = restored.length == 1
        ? '1 class'
        : '${restored.length} classes';
    final mode = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.restore_outlined),
        title: Text('Restore $count?'),
        content: Text(
          _items.isEmpty
              ? 'The classes from this backup will be added to your timetable.'
              : 'Replace your current ${_items.length} classes with the '
                    'backup, or add the backup to what you have.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          if (_items.isNotEmpty)
            OutlinedButton(
              onPressed: () => Navigator.of(context).pop('add'),
              child: const Text('Add'),
            ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop('replace'),
            child: Text(_items.isEmpty ? 'Restore' : 'Replace'),
          ),
        ],
      ),
    );
    if (mode == null || !mounted) {
      return;
    }

    final previous = List<ScheduleItem>.of(_items);
    final previousTerm = _term;
    // Take the backup's term dates when replacing, or when none are set yet.
    final backupTerm = restoredTerm;
    if (backupTerm != null && (mode == 'replace' || _term.isEmpty)) {
      setState(() => _term = backupTerm);
      await _saveTerm();
    }
    final List<ScheduleItem> next;
    if (mode == 'replace') {
      next = restored;
    } else {
      bool isSameClass(ScheduleItem a, ScheduleItem b) =>
          a.id == b.id ||
          (a.dayIndex == b.dayIndex &&
              a.startMinute == b.startMinute &&
              a.endMinute == b.endMinute &&
              a.title.toLowerCase() == b.title.toLowerCase());
      next = [
        ...previous,
        for (final item in restored)
          if (!previous.any((existing) => isSameClass(existing, item))) item,
      ];
    }
    final added = next.length - (mode == 'replace' ? 0 : previous.length);

    await _replaceAllItems(next);
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          mode == 'replace'
              ? 'Restored $count'
              : added == 0
              ? 'Everything in the backup is already in your timetable'
              : 'Added ${added == 1 ? '1 class' : '$added classes'} from backup',
        ),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () async {
            if (_term != previousTerm) {
              setState(() => _term = previousTerm);
              await _saveTerm();
            }
            await _replaceAllItems(previous);
          },
        ),
      ),
    );
  }

  /// Swaps the whole timetable, saves it, and rebuilds every reminder.
  Future<void> _replaceAllItems(List<ScheduleItem> items) async {
    setState(() {
      _items
        ..clear()
        ..addAll(items);
      _localChangeVersion++;
    });
    if (!await _saveItems()) {
      _showSaveError();
      return;
    }
    await _syncAllReminders(
      prompt: items.any((item) => item.reminderMinutesBefore > 0),
    );
  }

  Future<void> _editTerm() async {
    final updated = await Navigator.of(context).push<TermSettings>(
      MaterialPageRoute(builder: (context) => TermSettingsPage(initial: _term)),
    );
    if (updated == null || !mounted) {
      return;
    }
    setState(() => _term = updated);
    if (!await _saveTerm()) {
      _showSaveError();
      return;
    }
    await _syncAllReminders();
    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Term settings saved')));
    }
  }

  void _shareAsImage() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => ShareTimetablePage(
          items: List.unmodifiable(_items),
          studentName: widget.studentName,
        ),
      ),
    );
  }

  Future<void> _setReminderForAllClasses() async {
    if (_items.isEmpty) {
      return;
    }
    final current = _items.first.reminderMinutesBefore;
    final allSame = _items.every(
      (item) => item.reminderMinutesBefore == current,
    );
    final choice = await showDialog<int>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Reminders for all classes'),
        children: [
          for (final minutesBefore in reminderMinuteOptions)
            SimpleDialogOption(
              onPressed: () => Navigator.of(context).pop(minutesBefore),
              child: Row(
                children: [
                  Expanded(child: Text(reminderOptionLabel(minutesBefore))),
                  if (allSame && minutesBefore == current)
                    const Icon(Icons.check, size: 20),
                ],
              ),
            ),
        ],
      ),
    );
    if (choice == null || !mounted) {
      return;
    }

    setState(() {
      for (var i = 0; i < _items.length; i++) {
        _items[i] = _items[i].copyWith(reminderMinutesBefore: choice);
      }
      _localChangeVersion++;
    });
    if (!await _saveItems()) {
      _showSaveError();
      return;
    }
    final ok = await _syncAllReminders(prompt: choice > 0);
    if (!ok || !mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          choice == 0
              ? 'Reminders turned off for all classes'
              : 'Reminders set to ${reminderOptionLabel(choice)} for all classes',
        ),
      ),
    );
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
    _syncAllReminders();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${item.title} deleted'),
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
            _syncAllReminders();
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
              allItems: _items,
              term: _term,
              todayItems: _todayItems,
              conflictingIds: _conflictingIds,
              weeklyClassCount: _weeklyClassCount,
              weeklyMinutes: _weeklyMinutes,
              now: _now,
              onAddClass: () => _openEditor(dayIndex: _todayIndex),
              onOpenItem: (item) => _openEditor(item: item),
              onScanSchedule: ScheduleOcrService.isSupported
                  ? _scanSchedule
                  : null,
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
      allItems: _items,
      term: _term,
      highlightedItemId: _highlightedItemId,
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
      term: _term,
      conflictingIds: _conflictingIds,
      onAddClass: () => _openEditor(),
      onAddClassAt: (dayIndex, startMinute) =>
          _openEditor(dayIndex: dayIndex, startMinute: startMinute),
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
          if (ScheduleOcrService.isSupported)
            IconButton(
              onPressed: _scanSchedule,
              tooltip: 'Scan schedule',
              icon: const Icon(Icons.document_scanner_outlined),
            ),
          IconButton(
            onPressed: () => widget.onDarkModeChanged(!widget.darkMode),
            tooltip: widget.darkMode ? 'Use light mode' : 'Use dark mode',
            icon: Icon(
              widget.darkMode
                  ? Icons.light_mode_outlined
                  : Icons.dark_mode_outlined,
            ),
          ),
          PopupMenuButton<String>(
            tooltip: 'More options',
            onSelected: (value) {
              if (value == 'name') {
                _changeName();
              } else if (value == 'reminders') {
                _setReminderForAllClasses();
              } else if (value == 'term') {
                _editTerm();
              } else if (value == 'widget') {
                NextClassWidgetService.pin();
              } else if (value == 'image') {
                _shareAsImage();
              } else if (value == 'backup') {
                _backUpTimetable();
              } else if (value == 'restore') {
                _restoreTimetable();
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'reminders',
                enabled: _items.isNotEmpty,
                child: const ListTile(
                  leading: Icon(Icons.notifications_outlined),
                  title: Text('Reminders for all classes'),
                ),
              ),
              const PopupMenuItem(
                value: 'term',
                child: ListTile(
                  leading: Icon(Icons.date_range_outlined),
                  title: Text('Term & holidays'),
                ),
              ),
              if (_canPinWidget)
                const PopupMenuItem(
                  value: 'widget',
                  child: ListTile(
                    leading: Icon(Icons.widgets_outlined),
                    title: Text('Add home screen widget'),
                  ),
                ),
              PopupMenuItem(
                value: 'image',
                enabled: _items.isNotEmpty,
                child: const ListTile(
                  leading: Icon(Icons.image_outlined),
                  title: Text('Share as image'),
                ),
              ),
              const PopupMenuDivider(),
              PopupMenuItem(
                value: 'backup',
                enabled: _items.isNotEmpty,
                child: const ListTile(
                  leading: Icon(Icons.ios_share_outlined),
                  title: Text('Back up timetable'),
                ),
              ),
              const PopupMenuItem(
                value: 'restore',
                child: ListTile(
                  leading: Icon(Icons.restore_outlined),
                  title: Text('Restore from backup'),
                ),
              ),
              const PopupMenuDivider(),
              const PopupMenuItem(
                value: 'name',
                child: ListTile(
                  leading: Icon(Icons.badge_outlined),
                  title: Text('Change name'),
                ),
              ),
            ],
          ),
          const SizedBox(width: 4),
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
            // The body extends behind the floating navigation bar, so leave
            // room for it to keep the last item reachable.
            final navigationInset = MediaQuery.paddingOf(context).bottom;
            final pagePadding = EdgeInsets.fromLTRB(
              wide ? desktopPageHorizontalPadding : mobilePageHorizontalPadding,
              pageTopPadding,
              wide ? desktopPageHorizontalPadding : mobilePageHorizontalPadding,
              pageBottomPadding + navigationInset,
            );

            final Widget page;
            if (_selectedPageIndex == 0) {
              page = _buildDashboardPage(pagePadding, wide);
            } else if (_selectedPageIndex == 1) {
              page = _buildListPage(pagePadding);
            } else {
              page = _buildGridPage(pagePadding);
            }
            return AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              switchInCurve: Curves.easeOut,
              switchOutCurve: Curves.easeIn,
              child: KeyedSubtree(
                key: ValueKey(_selectedPageIndex),
                child: page,
              ),
            );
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
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(24)),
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
