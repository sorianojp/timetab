import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../constants.dart';
import '../models/schedule_item.dart';
import '../models/term_settings.dart';
import '../services/class_alarm_service.dart';
import '../services/class_reminder_service.dart';
import '../services/home_widget_service.dart';
import '../services/schedule_ocr_service.dart';
import '../services/timetable_backup.dart';
import '../utils/schedule_utils.dart';
import '../widgets/ask_sheet.dart';
import '../widgets/bar_title.dart';
import '../widgets/bottom_bar.dart';
import '../widgets/class_sheet.dart';
import '../widgets/line_icon.dart';
import '../widgets/name_sheet.dart';
import '../widgets/new_button.dart';
import '../widgets/overview_column.dart';
import '../widgets/page_padding.dart';
import '../widgets/photo_sheet.dart';
import '../widgets/reminder_sheet.dart';
import '../widgets/schedule_grid_page.dart';
import '../widgets/schedule_list_page.dart';
import 'schedule_editor_page.dart';
import 'scan_schedule_page.dart';
import 'settings_page.dart';
import 'share_timetable_page.dart';
import 'term_settings_page.dart';

const addClassButtonKey = ValueKey('add-class-button');

class TimetableHomePage extends StatefulWidget {
  const TimetableHomePage({
    super.key,
    required this.studentName,
    required this.onDarkModeChanged,
    required this.onStudentNameChanged,
  });

  final String studentName;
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
  late String _studentName = widget.studentName;

  /// The tabs that were opened. The others are not built yet.
  final Set<int> _openedPages = {0};
  final _scrolls = [ScrollController(), ScrollController()];

  /// Tells the settings, which are a page of their own, that something changed.
  final _changes = ValueNotifier(0);

  @override
  void setState(VoidCallback fn) {
    super.setState(fn);
    _changes.value++;
  }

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
    _changes.dispose();
    for (final scroll in _scrolls) {
      scroll.dispose();
    }
    super.dispose();
  }

  static int _defaultDayIndex() {
    return currentSchoolDayIndex();
  }

  int get _todayIndex => _defaultDayIndex();

  /// Classes actually happening today (skips holidays, days outside the
  /// term, and the other week of alternating classes).
  List<ScheduleItem> get _todayItems {
    final items = _items.where((item) => occursOn(item, _now, _term)).toList()
      ..sort((a, b) => a.startMinute.compareTo(b.startMinute));
    return items;
  }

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
      _openedPages.add(1);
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
      return await preferences.setString(scheduleStorageKey, encodedItems);
    } catch (_) {
      return false;
    }
  }

  Future<bool> _saveTerm() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      return await preferences.setString(
        termStorageKey,
        jsonEncode(_term.toJson()),
      );
    } catch (_) {
      return false;
    }
  }

  void _showSaveError() =>
      _say('Could not save your timetable on this device.');

  /// Shows a short message above the bottom bar.
  void _say(String text, {VoidCallback? undo}) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        persist: false,
        action: undo == null
            ? null
            : SnackBarAction(label: 'Undo', onPressed: undo),
      ),
    );
  }

  /// Shows everything about a class, with buttons to edit or delete it.
  Future<void> _openItem(ScheduleItem item) async {
    final action = await showClassSheet(context, item);
    if (!mounted) {
      return;
    }
    switch (action) {
      case ClassAction.edit:
        await _openEditor(item: item);
      case ClassAction.delete:
        _deleteItem(item);
      case null:
    }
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
      newAlarm:
          savedItems.any(ClassAlarmService.ringsFor) &&
          (item == null || !ClassAlarmService.ringsFor(item)),
    );
    if (item == null && savedItems.length > 1 && mounted) {
      _say('Added ${savedItems.length} classes');
    }
  }

  Future<void> _changeName() async {
    final name = await showNameSheet(context, _studentName);
    if (name == null || name == _studentName) {
      return;
    }
    if (!await widget.onStudentNameChanged(name)) {
      _showSaveError();
    } else if (mounted) {
      setState(() => _studentName = name);
    }
  }

  Future<void> _scanSchedule() async {
    final source = await showPhotoSheet(context);
    if (source == null || !mounted) {
      return;
    }

    final XFile? image;
    try {
      image = await ImagePicker().pickImage(source: source);
    } catch (_) {
      _say('Could not open the camera or photo library.');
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
    _say('Added ${classCount(imported.length)}');
  }

  /// Rebuilds every reminder from the timetable and reports problems with a
  /// single message. Set [prompt] when the user just turned a reminder on, so
  /// notification permission is requested; otherwise this never prompts.
  /// Set [newAlarm] when a class was just given an alarm, so what an alarm
  /// needs is asked for as well.
  /// Returns true when nothing went wrong.
  Future<bool> _syncAllReminders({
    bool prompt = false,
    bool newAlarm = false,
  }) async {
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
      _say(message);
      return false;
    }
    final onTime = result != ReminderSyncResult.scheduledInexact;
    if (newAlarm && !(onTime && await ClassAlarmService.canFillScreen())) {
      await _askForAlarm();
    } else if (!onTime) {
      await _maybeAskForExactAlarms();
    }
    return true;
  }

  /// An alarm needs more from the phone than a notification does.
  Future<void> _askForAlarm() async {
    if (!mounted) {
      return;
    }
    final allow = await askSheet(
      context,
      title: 'Let the alarm ring on time',
      body:
          'Your phone will ask to allow alarms for TimeTab. Without that, the '
          'alarm may ring late, or not fill the screen when the phone is '
          'locked.',
      answer: ('Allow', true),
      others: [('Not now', false)],
    );
    if (allow != true) {
      return;
    }
    await ClassReminderService.instance.requestAlarm();
    await _syncAllReminders();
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

    final allow = await askSheet(
      context,
      title: 'Get reminders on time',
      body:
          'To save battery, Android can deliver class reminders up to an '
          'hour late. Allow "Alarms & reminders" for TimeTab so they '
          'arrive exactly when you set them.',
      answer: ('Allow', true),
      others: [('Not now', false)],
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
      _say('Could not create the backup file.');
    }
  }

  Future<void> _restoreTimetable() async {
    final String? text;
    try {
      text = await pickBackupText();
    } catch (_) {
      _say('Could not open that file.');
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
      _say(error.message);
      return;
    }
    if (restored.isEmpty) {
      _say('That backup has no classes in it.');
      return;
    }

    final count = classCount(restored.length);
    final mode = _items.isEmpty
        ? await askSheet(
            context,
            title: 'Restore $count?',
            body: 'They will be added to your timetable.',
            answer: ('Restore', 'replace'),
            others: [('Cancel', 'cancel')],
          )
        : await askSheet(
            context,
            title: 'Restore $count?',
            body:
                'Add them to what you have, or replace your '
                '${classCount(_items.length)} with the backup.',
            answer: ('Add', 'add'),
            others: [('Replace', 'replace'), ('Cancel', 'cancel')],
            danger: 'replace',
          );
    if (mode == null || mode == 'cancel' || !mounted) {
      return;
    }

    final previous = List<ScheduleItem>.of(_items);
    final previousTerm = _term;
    // Take the backup's term dates when replacing, or when none are set yet.
    final nextTerm = mode == 'replace' || _term.isEmpty
        ? restoredTerm ?? _term
        : _term;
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

    if (!await _replaceTimetable(next, nextTerm) || !mounted) {
      return;
    }
    _say(
      mode == 'replace'
          ? 'Restored $count'
          : added == 0
          ? 'Everything in the backup is already in your timetable'
          : 'Added ${classCount(added)} from backup',
      undo: () => _replaceTimetable(previous, previousTerm),
    );
  }

  /// Swaps the whole timetable and term, saves them, and rebuilds every
  /// reminder. If either cannot be saved, puts the old timetable back, shows
  /// an error, and returns false.
  Future<bool> _replaceTimetable(
    List<ScheduleItem> items,
    TermSettings term,
  ) async {
    final previousItems = List<ScheduleItem>.of(_items);
    final previousTerm = _term;
    void apply(List<ScheduleItem> items, TermSettings term) {
      _items
        ..clear()
        ..addAll(items);
      _term = term;
      _localChangeVersion++;
    }

    setState(() => apply(items, term));
    final termChanged = term != previousTerm;
    final saved = (!termChanged || await _saveTerm()) && await _saveItems();
    if (!saved) {
      apply(previousItems, previousTerm);
      if (mounted) {
        setState(() {});
      }
      if (termChanged) {
        // The new term may have been saved before the classes failed.
        await _saveTerm();
      }
      _showSaveError();
      return false;
    }
    await _syncAllReminders(
      prompt: items.any((item) => item.reminderMinutesBefore > 0),
      newAlarm:
          items.any(ClassAlarmService.ringsFor) &&
          !previousItems.any(ClassAlarmService.ringsFor),
    );
    return true;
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
      _say('Term settings saved');
    }
  }

  void _shareAsImage() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => ShareTimetablePage(
          items: List.unmodifiable(_items),
          studentName: _studentName,
        ),
      ),
    );
  }

  /// The reminder that all classes have, or null when they are different.
  int? get _sharedReminder {
    final reminders = {for (final item in _items) item.reminderMinutesBefore};
    return reminders.length == 1 ? reminders.single : null;
  }

  Future<void> _setReminderForAllClasses() async {
    if (_items.isEmpty) {
      return;
    }
    final choice = await showReminderSheet(
      context,
      title: 'Reminders for all classes',
      chosen: _sharedReminder,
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
    _say(
      choice == 0
          ? 'Reminders turned off for all classes'
          : 'Reminders set to ${reminderOptionLabel(choice)} for all classes',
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

    _say(
      '${item.title} deleted',
      undo: () {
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
    );
  }

  void _openSettings() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => ListenableBuilder(
          listenable: _changes,
          builder: (context, _) => SettingsPage(
            studentName: _studentName,
            classes: _items.length,
            reminders: switch (_sharedReminder) {
              null => 'Not the same for every class',
              final minutes => reminderOptionLabel(minutes),
            },
            term: _term,
            onDarkMode: widget.onDarkModeChanged,
            onName: _changeName,
            onReminders: _setReminderForAllClasses,
            onTerm: _editTerm,
            onAddWidget: _canPinWidget ? NextClassWidgetService.pin : null,
            onShare: _shareAsImage,
            onBackup: _backUpTimetable,
            onRestore: _restoreTimetable,
          ),
        ),
      ),
    );
  }

  /// Opens a tab. The one that is already open goes back to its top.
  void _openPage(int index) {
    if (index == _selectedPageIndex) {
      if (index < _scrolls.length && _scrolls[index].hasClients) {
        _scrolls[index].animateTo(
          0,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
        );
      }
      return;
    }
    setState(() {
      _selectedPageIndex = index;
      _openedPages.add(index);
    });
  }

  static const _tabs = <BottomTab>[
    (icon: Glyph.sun, label: 'Today'),
    (icon: Glyph.listed, label: 'Classes'),
    (icon: Glyph.week, label: 'Week'),
  ];

  static String _greeting(int hour) => switch (hour) {
    < 12 => 'Good morning',
    < 18 => 'Good afternoon',
    _ => 'Good evening',
  };

  PreferredSizeWidget _buildAppBar() {
    if (_selectedPageIndex != 0) {
      return AppBar(
        title: BarTitle(_selectedPageIndex == 1 ? 'Your classes' : 'Your week'),
        actions: [
          NewClassButton(key: addClassButtonKey, onPressed: _openEditor),
        ],
      );
    }
    final theme = Theme.of(context);
    return AppBar(
      toolbarHeight: MediaQuery.textScalerOf(
        context,
      ).clamp(maxScaleFactor: 1.34).scale(68),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${weekdayNames[_now.weekday - 1]}, '
            '${monthShortNames[_now.month - 1]} ${_now.day}',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          BarTitle('${_greeting(_now.hour)}, $_studentName'),
        ],
      ),
      actions: [
        IconButton(
          tooltip: 'Settings',
          icon: const LineIcon(Glyph.gear),
          onPressed: _openSettings,
        ),
        const SizedBox(width: 4),
      ],
    );
  }

  Widget _buildPage(BuildContext context, int index) => switch (index) {
    0 => ListView(
      controller: _scrolls[0],
      padding: tabPadding(context),
      children: [
        OverviewColumn(
          allItems: _items,
          term: _term,
          todayItems: _todayItems,
          conflictingIds: _conflictingIds,
          now: _now,
          onAddClass: () => _openEditor(dayIndex: _todayIndex),
          onOpenItem: _openItem,
          onOpenWeek: () => _openPage(2),
          onShare: _shareAsImage,
          onScanSchedule: ScheduleOcrService.isSupported ? _scanSchedule : null,
        ),
      ],
    ),
    1 => ScheduleListPage(
      controller: _scrolls[1],
      selectedDayIndex: _selectedDayIndex,
      allItems: _items,
      term: _term,
      highlightedItemId: _highlightedItemId,
      conflictingIds: _conflictingIds,
      onDaySelected: (day) => setState(() => _selectedDayIndex = day),
      onAddClass: _openEditor,
      onOpenItem: _openItem,
      onDelete: _deleteItem,
    ),
    _ => ScheduleGridPage(
      items: _items,
      term: _term,
      onAddClassAt: (dayIndex, startMinute) =>
          _openEditor(dayIndex: dayIndex, startMinute: startMinute),
      onOpenItem: _openItem,
    ),
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // The page goes on behind the floating bar.
      extendBody: true,
      appBar: _buildAppBar(),
      bottomNavigationBar: BottomBar(
        tabs: _tabs,
        selected: _selectedPageIndex,
        onSelected: _openPage,
      ),
      body: SafeArea(
        top: false,
        bottom: false,
        child: Builder(
          builder: (context) => IndexedStack(
            index: _selectedPageIndex,
            children: [
              for (var index = 0; index < _tabs.length; index++)
                if (_openedPages.contains(index))
                  _buildPage(context, index)
                else
                  const SizedBox.shrink(),
            ],
          ),
        ),
      ),
    );
  }
}
