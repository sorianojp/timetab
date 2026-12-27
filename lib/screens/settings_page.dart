import 'package:flutter/material.dart';

import '../constants.dart';
import '../models/term_settings.dart';
import '../widgets/bar_title.dart';
import '../widgets/group.dart';
import '../widgets/line_icon.dart';
import '../widgets/page_padding.dart';
import '../widgets/row_icon.dart';
import '../widgets/section_title.dart';
import 'privacy_page.dart';
import 'term_settings_page.dart' show formatDate;

/// Everything that is not about a single class.
class SettingsPage extends StatelessWidget {
  const SettingsPage({
    super.key,
    required this.studentName,
    required this.classes,
    required this.reminders,
    required this.term,
    required this.onDarkMode,
    required this.onName,
    required this.onReminders,
    required this.onTerm,
    required this.onAddWidget,
    required this.onShare,
    required this.onBackup,
    required this.onRestore,
  });

  final String studentName;

  /// How many classes there are.
  final int classes;

  /// What the reminders are set to, in words.
  final String reminders;
  final TermSettings term;
  final ValueChanged<bool> onDarkMode;
  final VoidCallback onName;
  final VoidCallback onReminders;
  final VoidCallback onTerm;

  /// Null where the phone cannot add a widget from the app.
  final VoidCallback? onAddWidget;
  final VoidCallback onShare;
  final VoidCallback onBackup;
  final VoidCallback onRestore;

  @override
  Widget build(BuildContext context) {
    final hasClasses = classes > 0;
    return Scaffold(
      appBar: AppBar(title: const BarTitle('Settings')),
      body: SafeArea(
        child: ListView(
          padding: pagePadding(context),
          children: [
            const SectionTitle('You', top: 8),
            Group(
              children: [
                _buildRow(
                  Glyph.person,
                  'Your name',
                  studentName,
                  onName,
                  opens: true,
                ),
                SwitchListTile(
                  secondary: const RowIcon(Glyph.moon),
                  title: const Text('Dark mode'),
                  subtitle: const Text('Dark colors'),
                  value: Theme.of(context).brightness == Brightness.dark,
                  onChanged: onDarkMode,
                ),
              ],
            ),
            const SectionTitle('Classes'),
            Group(
              children: [
                _buildRow(
                  Glyph.bell,
                  'Reminders for all classes',
                  hasClasses ? reminders : 'Add a class first',
                  hasClasses ? onReminders : null,
                  opens: true,
                ),
                _buildRow(
                  Glyph.calendar,
                  'Term & holidays',
                  _termInWords(),
                  onTerm,
                  opens: true,
                ),
                if (onAddWidget != null)
                  _buildRow(
                    Glyph.widget,
                    'Add home screen widget',
                    'See your next class without opening the app',
                    onAddWidget,
                  ),
                _buildRow(
                  Glyph.image,
                  'Share as image',
                  hasClasses
                      ? 'Send your timetable to a friend'
                      : 'Add a class first',
                  hasClasses ? onShare : null,
                  opens: true,
                ),
              ],
            ),
            const SectionTitle('Backup'),
            Group(
              children: [
                _buildRow(
                  Glyph.save,
                  'Back up timetable',
                  hasClasses
                      ? 'Keep ${classCount(classes)} safe in a file'
                      : 'Add a class first',
                  hasClasses ? onBackup : null,
                ),
                _buildRow(
                  Glyph.folder,
                  'Restore from backup',
                  'Open a file you saved before',
                  onRestore,
                ),
              ],
            ),
            const SectionTitle('About the app'),
            Group(
              children: [
                _buildRow(
                  Glyph.lock,
                  'Privacy policy',
                  'Your classes stay on your phone',
                  () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (context) => const PrivacyPage(),
                    ),
                  ),
                  opens: true,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _termInWords() {
    final (start, end) = (term.startDate, term.endDate);
    if (start != null && end != null) {
      return '${formatDate(start)} to ${formatDate(end)}';
    }
    if (start != null) return 'Starts ${formatDate(start)}';
    if (end != null) return 'Ends ${formatDate(end)}';
    return 'Set your dates and days off';
  }

  /// A row that [opens] more choices has an arrow. Without [onTap] it is grey.
  Widget _buildRow(
    Glyph icon,
    String title,
    String about,
    VoidCallback? onTap, {
    bool opens = false,
  }) => ListTile(
    enabled: onTap != null,
    leading: RowIcon(icon),
    title: Text(title),
    subtitle: Text(about),
    trailing: opens ? const LineIcon(Glyph.chevronRight, size: 20) : null,
    onTap: onTap,
  );
}
