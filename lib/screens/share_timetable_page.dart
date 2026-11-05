import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:share_plus/share_plus.dart';

import '../constants.dart';
import '../models/schedule_item.dart';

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
    return Scaffold(
      appBar: AppBar(title: const Text('Share timetable')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(appCardRadius),
                boxShadow: const [
                  BoxShadow(color: Color(0x22000000), blurRadius: 16),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(appCardRadius),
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
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: FilledButton.icon(
          onPressed: _sharing ? null : _share,
          icon: const Icon(Icons.ios_share_outlined),
          label: Text(_sharing ? 'Preparing...' : 'Share image'),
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
    const ink = Color(0xFF111111);
    const muted = Color(0xFF6B6B6B);
    const line = Color(0xFFE6E6E6);
    final days = [
      for (var day = 0; day < weekdayNames.length; day++)
        if (items.any((item) => item.dayIndex == day)) day,
    ];

    return Material(
      color: Colors.white,
      child: DefaultTextStyle(
        style: const TextStyle(fontFamily: appFontFamily, color: ink),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                "$studentName's timetable",
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${items.length} ${items.length == 1 ? 'class' : 'classes'} '
                'a week',
                style: const TextStyle(color: muted, fontSize: 13),
              ),
              const SizedBox(height: 16),
              if (days.isEmpty)
                const Text('No classes yet.', style: TextStyle(color: muted)),
              for (final day in days) ...[
                Container(
                  padding: const EdgeInsets.only(top: 12, bottom: 6),
                  decoration: const BoxDecoration(
                    border: Border(top: BorderSide(color: line)),
                  ),
                  child: Text(
                    weekdayNames[day].toUpperCase(),
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.1,
                      color: muted,
                    ),
                  ),
                ),
                for (final item
                    in items.where((item) => item.dayIndex == day).toList()
                      ..sort((a, b) => a.startMinute.compareTo(b.startMinute)))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 4,
                          height: 34,
                          margin: const EdgeInsets.only(top: 2, right: 10),
                          decoration: BoxDecoration(
                            color: item.color,
                            borderRadius: BorderRadius.circular(99),
                          ),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.title,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                [
                                  item.timeRange,
                                  if (item.room.isNotEmpty) item.room,
                                  if (item.weekPattern != WeekPattern.everyWeek)
                                    item.weekPattern.label,
                                ].join(' · '),
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: muted,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
              const SizedBox(height: 8),
              const Text(
                'Made with TimeTab',
                textAlign: TextAlign.right,
                style: TextStyle(fontSize: 11, color: muted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
