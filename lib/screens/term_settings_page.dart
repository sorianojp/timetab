import 'package:flutter/material.dart';

import '../constants.dart';
import '../models/term_settings.dart';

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
    final holidays = _term.holidays.toList()..sort();
    final muted = colors.onSurface.withValues(alpha: 0.62);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Term & holidays'),
        actions: [
          TextButton(
            onPressed: _datesInvalid ? null : _save,
            child: const Text('Save'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Text(
            'Classes only happen between the term dates and skip holidays. '
            'Reminders follow the same rules. Leave the dates empty if your '
            'classes repeat every week with no end.',
            style: theme.textTheme.bodyMedium?.copyWith(color: muted),
          ),
          const SizedBox(height: 20),
          _SectionTitle('Term dates'),
          Card(
            margin: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                _DateTile(
                  icon: Icons.play_circle_outline,
                  label: 'First day',
                  value: _term.startDate,
                  onTap: _pickStart,
                  onClear: () => setState(
                    () => _term = _term.copyWith(clearStartDate: true),
                  ),
                ),
                const Divider(height: 1),
                _DateTile(
                  icon: Icons.flag_outlined,
                  label: 'Last day',
                  value: _term.endDate,
                  onTap: _pickEnd,
                  onClear: () => setState(
                    () => _term = _term.copyWith(clearEndDate: true),
                  ),
                ),
              ],
            ),
          ),
          if (_datesInvalid) ...[
            const SizedBox(height: 8),
            Text(
              'The last day must be after the first day.',
              style: theme.textTheme.bodySmall?.copyWith(color: colors.error),
            ),
          ],
          const SizedBox(height: 8),
          Text(
            'Week A / Week B classes alternate starting from the first day '
            '(the first week is Week A).',
            style: theme.textTheme.bodySmall?.copyWith(color: muted),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(child: _SectionTitle('Holidays')),
              TextButton.icon(
                onPressed: _addHoliday,
                icon: const Icon(Icons.add),
                label: const Text('Add holiday'),
              ),
            ],
          ),
          if (holidays.isEmpty)
            Text(
              'No holidays yet. Add days with no classes, like breaks or '
              'school events.',
              style: theme.textTheme.bodyMedium?.copyWith(color: muted),
            )
          else
            Card(
              margin: EdgeInsets.zero,
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  for (final day in holidays)
                    ListTile(
                      leading: const Icon(Icons.beach_access_outlined),
                      title: Text(formatDate(day)),
                      trailing: IconButton(
                        tooltip: 'Remove holiday',
                        icon: const Icon(Icons.close),
                        onPressed: () => setState(
                          () => _term = _term.copyWith(
                            holidays: {..._term.holidays}..remove(day),
                          ),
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

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: Theme.of(
          context,
        ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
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

  final IconData icon;
  final String label;
  final DateTime? value;
  final VoidCallback onTap;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final date = value;
    return ListTile(
      leading: Icon(icon),
      title: Text(label),
      subtitle: Text(date == null ? 'Not set' : formatDate(date)),
      onTap: onTap,
      trailing: date == null
          ? const Icon(Icons.edit_calendar_outlined)
          : IconButton(
              tooltip: 'Clear $label',
              icon: const Icon(Icons.close),
              onPressed: onClear,
            ),
    );
  }
}
