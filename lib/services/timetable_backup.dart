import 'dart:convert';
import 'dart:ui';

import 'package:file_picker/file_picker.dart';
import 'package:share_plus/share_plus.dart';

import '../constants.dart';
import '../models/schedule_item.dart';
import '../models/term_settings.dart';

const backupFormatName = 'timetab-backup';
const backupFormatVersion = 1;

/// What a backup file contains.
class BackupContents {
  const BackupContents({required this.items, this.term});

  final List<ScheduleItem> items;

  /// Term dates and holidays, if the backup included any.
  final TermSettings? term;
}

/// Serializes the timetable to a self-describing JSON backup.
String encodeBackup(
  List<ScheduleItem> items, {
  TermSettings term = TermSettings.empty,
  DateTime? exportedAt,
}) {
  return const JsonEncoder.withIndent('  ').convert({
    'format': backupFormatName,
    'version': backupFormatVersion,
    'exportedAt': (exportedAt ?? DateTime.now()).toIso8601String(),
    'items': [for (final item in items) item.toJson()],
    if (!term.isEmpty) 'term': term.toJson(),
  });
}

/// Parses a backup file. Also accepts a bare list of classes (the format used
/// in on-device storage). Throws [FormatException] for anything else.
BackupContents decodeBackup(String text) {
  final Object? decoded;
  try {
    decoded = jsonDecode(text);
  } on FormatException {
    throw const FormatException('Not a TimeTab backup file.');
  }

  final Object? rawItems;
  TermSettings? term;
  if (decoded is Map<String, dynamic>) {
    if (decoded['format'] != backupFormatName) {
      throw const FormatException('Not a TimeTab backup file.');
    }
    final version = decoded['version'];
    if (version is! num || version > backupFormatVersion) {
      throw const FormatException(
        'This backup was made by a newer version of TimeTab.',
      );
    }
    rawItems = decoded['items'];
    final rawTerm = decoded['term'];
    if (rawTerm is Map<String, dynamic>) {
      term = TermSettings.fromJson(rawTerm);
    }
  } else {
    rawItems = decoded;
  }
  if (rawItems is! List) {
    throw const FormatException('Not a TimeTab backup file.');
  }

  final items = <ScheduleItem>[];
  for (final raw in rawItems) {
    if (raw is! Map<String, dynamic>) {
      throw const FormatException('The backup file is damaged.');
    }
    final ScheduleItem item;
    try {
      item = ScheduleItem.fromJson(raw);
    } on TypeError {
      throw const FormatException('The backup file is damaged.');
    }
    final valid =
        item.title.trim().isNotEmpty &&
        item.dayIndex >= 0 &&
        item.dayIndex < weekdayNames.length &&
        item.startMinute >= 0 &&
        item.endMinute <= minutesPerDay &&
        item.startMinute < item.endMinute;
    if (!valid) {
      throw const FormatException('The backup file is damaged.');
    }
    items.add(item);
  }
  return BackupContents(items: items, term: term);
}

String backupFileName(DateTime date) {
  String two(int value) => value.toString().padLeft(2, '0');
  return 'timetab-backup-${date.year}-${two(date.month)}-${two(date.day)}.json';
}

/// Opens the system share sheet with the backup file, so it can be saved to
/// Files/Drive or sent to another device.
Future<bool> shareBackup(
  List<ScheduleItem> items, {
  TermSettings term = TermSettings.empty,
  Rect? sharePositionOrigin,
}) async {
  final now = DateTime.now();
  final name = backupFileName(now);
  final result = await SharePlus.instance.share(
    ShareParams(
      files: [
        XFile.fromData(
          utf8.encode(encodeBackup(items, term: term, exportedAt: now)),
          mimeType: 'application/json',
          name: name,
        ),
      ],
      fileNameOverrides: [name],
      subject: 'TimeTab backup',
      sharePositionOrigin: sharePositionOrigin,
    ),
  );
  return result.status != ShareResultStatus.unavailable;
}

/// Lets the user choose a backup file and returns its contents, or null if
/// they cancelled.
Future<String?> pickBackupText() async {
  final files = await FilePicker.pickFiles(type: FileType.any);
  if (files.isEmpty) {
    return null;
  }
  return files.first.xFile.readAsString();
}
