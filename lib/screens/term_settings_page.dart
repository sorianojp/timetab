import 'package:flutter/material.dart';

import '../constants.dart';
import '../models/term_settings.dart';
import '../widgets/bar_title.dart';
import '../widgets/clear_button.dart';
import '../widgets/group.dart';
import '../widgets/leave_guard.dart';
import '../widgets/line_icon.dart';
import '../widgets/page_padding.dart';
import '../widgets/row_icon.dart';
import '../widgets/section_title.dart';

String formatDate(DateTime date) =>
    '${weekdayShortNames[date.weekday - 1]}, '
    '${monthShortNames[date.month - 1]} ${date.day}, ${date.year}';

/// Edits the term dates and holidays. Pops with the new [TermSettings], or
/// null if nothing changed.
class TermSettingsPage extends StatefulWidget {
  const TermSettingsPage({super.key, required this.initial});

  final TermSettings initial;

  @override
  State<TermSettingsPage> createState() => _TermSettingsPageState();
}

class _TermSettingsPageState extends State<TermSettingsPage> {
  late TermSettings _term = widget.initial;

  bool get _datesInvalid {
    final start = _term.startDate;
    final end = _term.endDate;
    return start != null && end != null && end.isBefore(start);
  }

  Future<DateTime?> _pickDate({DateTime? initial, DateTime? first}) {
    final now = DateTime.now();
    return showDatePicker(
      context: context,
      initialDate: initial ?? first ?? now,
      firstDate: DateTime(now.year - 2),
      lastDate: DateTime(now.year + 3),
    );
  }

  Future<void> _pickStart() async {
    final picked = await _pickDate(initial: _term.startDate);
    if (picked != null) {
      setState(() => _term = _term.copyWith(startDate: dateOnly(picked)));
    }
  }

  Future<void> _pickEnd() async {
    final picked = await _pickDate(
      initial: _term.endDate,
      first: _term.startDate,
    );
    if (picked != null) {
      setState(() => _term = _term.copyWith(endDate: dateOnly(picked)));
    }
  }

  Future<void> _addHoliday() async {
    final picked = await _pickDate(first: _term.startDate);
    if (picked != null) {
      setState(
        () => _term = _term.copyWith(
          holidays: {..._term.holidays, dateOnly(picked)},
        ),
      );
    }
  }

  void _save() {
    if (_datesInvalid) {
      return;
    }
    Navigator.of(context).pop(_term);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: colors.onSurfaceVariant,
    );
    final holidays = _term.holidays.toList()..sort();
    final padding = pagePadding(context, top: 8);

    return LeaveGuard(
      changed: _term != widget.initial,
      child: Scaffold(
        appBar: AppBar(title: const BarTitle('Term & holidays')),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: padding,
                  children: [
                    Text(
                      'You only have classes and reminders between these '
                      'days. Leave them empty if your classes never end.',
                      style: muted,
                    ),
                    const SectionTitle('Term dates', top: 20),
                    Group(
                      children: [
                        _DateTile(
                          icon: Glyph.calendar,
                          label: 'First day',
                          value: _term.startDate,
                          onTap: _pickStart,
                          onClear: () => setState(
                            () => _term = _term.copyWith(clearStartDate: true),
                          ),
                        ),
                        _DateTile(
                          icon: Glyph.flag,
                          label: 'Last day',
                          value: _term.endDate,
                          onTap: _pickEnd,
                          onClear: () => setState(
                            () => _term = _term.copyWith(clearEndDate: true),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (_datesInvalid)
                      Text(
                        'The last day must be after the first day.',
                        style: TextStyle(color: colors.error),
                      )
                    else
                      Text('The first week is Week A.', style: muted),
                    const SectionTitle('Holidays'),
                    if (holidays.isEmpty)
                      Text(
                        'Add days with no classes, like breaks or school '
                        'events.',
                        style: muted,
                      )
                    else
                      Group(
                        children: [
                          for (final day in holidays)
                            ListTile(
                              contentPadding: const EdgeInsets.only(
                                left: 16,
                                right: 8,
                              ),
                              leading: const RowIcon(Glyph.sun),
                              title: Text(formatDate(day)),
                              trailing: ClearButton(
                                tooltip: 'Remove holiday',
                                onPressed: () => setState(
                                  () => _term = _term.copyWith(
                                    holidays: {..._term.holidays}..remove(day),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    const SizedBox(height: 12),
                    TextButton.icon(
                      onPressed: _addHoliday,
                      icon: const LineIcon(Glyph.plus, size: 18),
                      label: const Text('Add holiday'),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: padding.copyWith(bottom: 12),
                child: FilledButton(
                  onPressed: _datesInvalid ? null : _save,
                  child: const Text('Save'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DateTile extends StatelessWidget {
  const _DateTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
    required this.onClear,
  });

  final Glyph icon;
  final String label;
  final DateTime? value;
  final VoidCallback onTap;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final date = value;
    return ListTile(
      contentPadding: EdgeInsets.only(left: 16, right: date == null ? 16 : 8),
      leading: RowIcon(icon),
      title: Text(label),
      subtitle: Text(date == null ? 'Not set' : formatDate(date)),
      onTap: onTap,
      trailing: date == null
          ? const LineIcon(Glyph.chevronRight, size: 20)
          : ClearButton(
              tooltip: 'Clear ${label.toLowerCase()}',
              onPressed: onClear,
            ),
    );
  }
}
