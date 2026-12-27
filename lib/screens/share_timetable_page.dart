import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:share_plus/share_plus.dart';

import '../constants.dart';
import '../models/schedule_item.dart';
import '../theme.dart';
import '../widgets/bar_title.dart';
import '../widgets/buddy.dart';
import '../widgets/group.dart';
import '../widgets/page_padding.dart';
import '../widgets/section_title.dart';
import '../widgets/subject_picture.dart';

/// Previews the weekly timetable as an image and shares it as a PNG.
class ShareTimetablePage extends StatefulWidget {
  const ShareTimetablePage({
    super.key,
    required this.items,
    required this.studentName,
  });

  final List<ScheduleItem> items;
  final String studentName;

  @override
  State<ShareTimetablePage> createState() => _ShareTimetablePageState();
}

class _ShareTimetablePageState extends State<ShareTimetablePage> {
  final _posterKey = GlobalKey();
  bool _sharing = false;

  Future<void> _share() async {
    setState(() => _sharing = true);
    try {
      final boundary =
          _posterKey.currentContext!.findRenderObject()!
              as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 3);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      if (bytes == null) {
        throw StateError('Could not encode image');
      }
      if (!mounted) {
        return;
      }
      final box = context.findRenderObject() as RenderBox?;
      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile.fromData(
              bytes.buffer.asUint8List(),
              mimeType: 'image/png',
              name: 'timetable.png',
            ),
          ],
          fileNameOverrides: ['timetable.png'],
          sharePositionOrigin: box == null
              ? null
              : box.localToGlobal(Offset.zero) & box.size,
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not create the image.')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _sharing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final padding = pagePadding(context);
    return Scaffold(
      appBar: AppBar(title: const BarTitle('Share timetable')),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: padding,
                child: Center(
                  child: Container(
                    constraints: const BoxConstraints(maxWidth: 420),
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    // The poster is as light as the page, so a line shows
                    // where the image ends.
                    foregroundDecoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: Theme.of(context).colorScheme.outlineVariant,
                      ),
                    ),
                    child: RepaintBoundary(
                      key: _posterKey,
                      child: TimetablePoster(
                        items: widget.items,
                        studentName: widget.studentName,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: padding.copyWith(top: 8, bottom: 12),
              child: FilledButton(
                onPressed: _sharing ? null : _share,
                child: Text(_sharing ? 'Preparing...' : 'Share image'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A self-contained, always-light weekly summary that reads well in chats.
class TimetablePoster extends StatelessWidget {
  const TimetablePoster({
    super.key,
    required this.items,
    required this.studentName,
  });

  final List<ScheduleItem> items;
  final String studentName;

  @override
  Widget build(BuildContext context) {
    final theme = buildTheme(Brightness.light);
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return Theme(
      data: theme,
      child: Material(
        color: theme.colorScheme.surface,
        textStyle: theme.textTheme.bodyMedium,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                spacing: 12,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "$studentName's timetable",
                          style: theme.textTheme.headlineSmall,
                        ),
                        Text(
                          '${classCount(items.length)} a week',
                          style: muted,
                        ),
                      ],
                    ),
                  ),
                  const Buddy(size: 60, happy: true),
                ],
              ),
              if (items.isEmpty) Text('No classes yet.', style: muted),
              for (final (day, name) in weekdayNames.indexed)
                if (items.any((item) => item.dayIndex == day)) ...[
                  SectionTitle(name, top: 18),
                  Group(
                    children: [
                      for (final item
                          in items
                              .where((item) => item.dayIndex == day)
                              .toList()
                            ..sort(
                              (a, b) => a.startMinute.compareTo(b.startMinute),
                            ))
                        _buildClass(item),
                    ],
                  ),
                ],
              const SizedBox(height: 14),
              Text(
                'Made with $appTitle',
                textAlign: TextAlign.center,
                style: muted?.copyWith(fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildClass(ScheduleItem item) => ListTile(
    dense: true,
    leading: SubjectPicture(title: item.title, color: item.color),
    title: Text(item.title),
    subtitle: Text(
      [
        item.timeRange,
        if (item.room.isNotEmpty) item.room,
        if (item.weekPattern != WeekPattern.everyWeek) item.weekPattern.label,
      ].join(' · '),
    ),
  );
}
