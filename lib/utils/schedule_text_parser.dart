import 'dart:ui';

import '../constants.dart';

/// A single line of text recognized by OCR along with where it was found.
class OcrLine {
  const OcrLine(this.text, this.boundingBox);

  final String text;
  final Rect boundingBox;
}

/// A class entry extracted from scanned schedule text.
class ParsedClass {
  const ParsedClass({
    required this.title,
    required this.room,
    required this.instructor,
    required this.dayIndex,
    required this.startMinute,
    required this.endMinute,
    required this.sourceLine,
  });

  final String title;
  final String room;
  final String instructor;
  final int dayIndex;
  final int startMinute;
  final int endMinute;
  final String sourceLine;
}

/// Separator used between cells that OCR found in different columns.
const ocrColumnSeparator = '   ';

/// OCR engines usually return table cells as separate lines. This regroups
/// them into visual rows (top to bottom, cells left to right) so that each
/// schedule row can be parsed as one string.
List<String> groupLinesIntoRows(List<OcrLine> lines) {
  final sorted = lines.where((line) => line.text.trim().isNotEmpty).toList()
    ..sort(
      (a, b) => a.boundingBox.center.dy.compareTo(b.boundingBox.center.dy),
    );

  final rows = <List<OcrLine>>[];
  for (final line in sorted) {
    if (rows.isNotEmpty) {
      final row = rows.last;
      final rowCenter =
          row.fold<double>(0, (sum, l) => sum + l.boundingBox.center.dy) /
          row.length;
      final rowHeight =
          row.fold<double>(0, (sum, l) => sum + l.boundingBox.height) /
          row.length;
      final tolerance =
          (rowHeight < line.boundingBox.height
              ? rowHeight
              : line.boundingBox.height) *
          0.5;
      if ((line.boundingBox.center.dy - rowCenter).abs() <= tolerance) {
        row.add(line);
        continue;
      }
    }
    rows.add([line]);
  }

  return [
    for (final row in rows)
      (row..sort((a, b) => a.boundingBox.left.compareTo(b.boundingBox.left)))
          .map((line) => line.text.trim())
          .join(ocrColumnSeparator),
  ];
}

/// Parses schedule rows such as
/// `IT 101   Intro to Computing   MWF   8:00-9:00 AM   Rm 301   Mr. Cruz`
/// into individual classes (one per day).
List<ParsedClass> parseScheduleText(Iterable<String> rows) {
  final results = <ParsedClass>[];
  final seen = <String>{};
  List<int>? headerDays;

  for (final rawRow in rows) {
    final row = _joinSplitRooms(rawRow.trim());
    if (row.isEmpty) {
      continue;
    }

    final times = _findTimeRanges(row);
    if (times.isEmpty) {
      // Rows like "MONDAY" act as headers for the rows that follow.
      final days = _parseDayHeader(row);
      if (days != null) {
        headerDays = days;
      }
      continue;
    }

    final tokens = RegExp(r'\S+').allMatches(row).toList();
    final consumed = <int>{};
    final daysPerTime = <List<int>?>[];

    for (var i = 0; i < times.length; i++) {
      final segmentStart = i == 0 ? 0 : times[i - 1].end;
      final segmentEnd = i == times.length - 1
          ? row.length
          : times[i + 1].start;
      final days = _findDaysNear(
        tokens,
        times[i],
        segmentStart,
        segmentEnd,
        times,
        consumed,
      );
      daysPerTime.add(days ?? headerDays);
    }

    final fields = _remainingFields(row, tokens, consumed, times);
    final details = _classifyFields(fields);
    if (details.title.isEmpty) {
      continue;
    }

    for (var i = 0; i < times.length; i++) {
      final days = daysPerTime[i];
      if (days == null) {
        continue;
      }
      for (final day in days) {
        final key =
            '${details.title.toLowerCase()}|$day|${times[i].startMinute}|${times[i].endMinute}';
        if (!seen.add(key)) {
          continue;
        }
        results.add(
          ParsedClass(
            title: details.title,
            room: details.room,
            instructor: details.instructor,
            dayIndex: day,
            startMinute: times[i].startMinute,
            endMinute: times[i].endMinute,
            sourceLine: row,
          ),
        );
      }
    }
  }

  return results;
}

// ---------------------------------------------------------------------------
// Times

class _TimeMatch {
  const _TimeMatch(this.start, this.end, this.startMinute, this.endMinute);

  final int start;
  final int end;
  final int startMinute;
  final int endMinute;
}

const _meridiem = r'(?:\s*([ap])\.?(?:m\.?)?(?![a-z]))?';
final _timeRangePattern = RegExp(
  r'(?<![\d:.])(\d{1,2})(?:[:.](\d{2}))?' +
      _meridiem +
      r'\s*(?:-|–|—|~|to)\s*' +
      r'(\d{1,2})(?:[:.](\d{2}))?' +
      _meridiem +
      r'(?![\d])',
  caseSensitive: false,
);

List<_TimeMatch> _findTimeRanges(String row) {
  final matches = <_TimeMatch>[];
  for (final match in _timeRangePattern.allMatches(row)) {
    final parsed = _parseTimeMatch(match);
    if (parsed != null) {
      matches.add(parsed);
    }
  }
  return matches;
}

_TimeMatch? _parseTimeMatch(RegExpMatch match) {
  final startHour = int.parse(match.group(1)!);
  final startMin = int.tryParse(match.group(2) ?? '') ?? 0;
  final startMer = match.group(3)?.toLowerCase();
  final endHour = int.parse(match.group(4)!);
  final endMin = int.tryParse(match.group(5) ?? '') ?? 0;
  final endMer = match.group(6)?.toLowerCase();

  // Require something that looks like a clock time so that ranges such as
  // "1-2" (e.g. units or sections) are not mistaken for class times.
  final looksLikeTime =
      match.group(2) != null ||
      match.group(5) != null ||
      startMer != null ||
      endMer != null;
  if (!looksLikeTime ||
      startHour > 23 ||
      endHour > 23 ||
      startMin > 59 ||
      endMin > 59) {
    return null;
  }

  int? start;
  int? end;

  if (startMer != null && endMer != null) {
    start = _to24(startHour, startMer);
    end = _to24(endHour, endMer);
  } else if (endMer != null) {
    end = _to24(endHour, endMer);
    final sameMeridiem = _to24(startHour, endMer);
    if (end != null && sameMeridiem != null) {
      start =
          sameMeridiem * minutesPerHour + startMin <
              end * minutesPerHour + endMin
          ? sameMeridiem
          : _to24(startHour, endMer == 'a' ? 'p' : 'a');
    }
  } else if (startMer != null) {
    start = _to24(startHour, startMer);
    end = _to24(endHour, startMer);
    if (start != null &&
        end != null &&
        end * minutesPerHour + endMin <= start * minutesPerHour + startMin) {
      end = _to24(endHour, startMer == 'a' ? 'p' : 'a');
    }
  } else if (startHour > 12 || endHour > 12 || startHour == 0) {
    // 24-hour clock.
    start = startHour;
    end = endHour;
  } else {
    // No AM/PM: assume a typical school day where 1-6 o'clock means PM.
    start = startHour >= 1 && startHour <= 6 ? startHour + 12 : startHour;
    end = endHour;
    if (end * minutesPerHour + endMin <= start * minutesPerHour + startMin &&
        end < 12) {
      end += 12;
    }
  }

  if (start == null || end == null) {
    return null;
  }

  final startMinute = start * minutesPerHour + startMin;
  final endMinute = end * minutesPerHour + endMin;
  if (endMinute <= startMinute || endMinute > minutesPerDay) {
    return null;
  }

  return _TimeMatch(match.start, match.end, startMinute, endMinute);
}

int? _to24(int hour, String meridiem) {
  if (hour < 1 || hour > 12) {
    return null;
  }
  return meridiem == 'a' ? hour % 12 : hour % 12 + 12;
}

// ---------------------------------------------------------------------------
// Days

const _dayWords = {
  'monday': 0,
  'mon': 0,
  'tuesday': 1,
  'tues': 1,
  'tue': 1,
  'wednesday': 2,
  'wed': 2,
  'thursday': 3,
  'thurs': 3,
  'thur': 3,
  'thu': 3,
  'friday': 4,
  'fri': 4,
  'saturday': 5,
  'sat': 5,
  'sunday': 6,
  'sun': 6,
};

final _compactDayPattern = RegExp(r'^(?:TH|Th|SU|Su|SA|Sa|M|T|W|R|F|S)+$');
final _compactDayPart = RegExp(r'TH|Th|SU|Su|SA|Sa|M|T|W|R|F|S');
const _compactDayIndexes = {
  'M': 0,
  'T': 1,
  'W': 2,
  'TH': 3,
  'R': 3,
  'F': 4,
  'S': 5,
  'SA': 5,
  'SU': 6,
};

String _stripPunctuation(String token) =>
    token.replaceAll(RegExp(r'^[\s.,;:()\[\]|]+|[\s,;:()\[\]|]+$'), '');

List<int>? _parseDayToken(String rawToken) {
  // A lone capital letter followed by a period is most likely a middle
  // initial ("Juan M. Cruz"), not a day.
  if (RegExp(r'^[A-Za-z]\.$').hasMatch(rawToken.trim())) {
    return null;
  }

  final token = _stripPunctuation(rawToken).replaceAll(RegExp(r'\.$'), '');
  if (token.isEmpty) {
    return null;
  }

  final word = _dayWords[token.toLowerCase()];
  if (word != null) {
    return [word];
  }

  final parts = token
      .split(RegExp(r'[/,&+\-–]'))
      .where((part) => part.isNotEmpty)
      .toList();
  if (parts.length > 1) {
    final isRange =
        RegExp(r'^[A-Za-z]+\s*[-–]\s*[A-Za-z]+$').hasMatch(token) &&
        parts.every((part) => part.length >= 3);
    if (isRange) {
      final first = _dayWords[parts[0].toLowerCase()];
      final last = _dayWords[parts[1].toLowerCase()];
      if (first != null && last != null && first <= last) {
        return [for (var day = first; day <= last; day++) day];
      }
    }

    final days = <int>[];
    for (final part in parts) {
      final parsed = _parseDayToken(part);
      if (parsed == null) {
        return null;
      }
      days.addAll(parsed);
    }
    return _uniqueSorted(days);
  }

  // Compact codes like MWF, TTh, TTH, MTWThF. Lowercase is accepted only for
  // multi-letter codes to avoid matching ordinary words.
  final candidate = token.length >= 2 ? token.toUpperCase() : token;
  final normalized = candidate.replaceAllMapped(
    RegExp(r'TH|SU|SA', caseSensitive: false),
    (m) => m[0]!.toUpperCase(),
  );
  if (_compactDayPattern.hasMatch(normalized)) {
    final days = [
      for (final part in _compactDayPart.allMatches(normalized))
        _compactDayIndexes[part[0]!.toUpperCase()]!,
    ];
    return _uniqueSorted(days);
  }

  return null;
}

List<int> _uniqueSorted(List<int> days) => days.toSet().toList()..sort();

List<int>? _parseDayHeader(String row) {
  final tokens = row.split(RegExp(r'\s+')).where((t) => t.isNotEmpty);
  final days = <int>[];
  for (final token in tokens) {
    final word = _dayWords[_stripPunctuation(token).toLowerCase()];
    if (word == null) {
      return null;
    }
    days.add(word);
  }
  return days.isEmpty ? null : _uniqueSorted(days);
}

List<int>? _findDaysNear(
  List<RegExpMatch> tokens,
  _TimeMatch time,
  int segmentStart,
  int segmentEnd,
  List<_TimeMatch> allTimes,
  Set<int> consumed,
) {
  bool insideTime(RegExpMatch token) =>
      allTimes.any((t) => token.start < t.end && t.start < token.end);

  int? closest;
  var closestDistance = 1 << 30;
  for (var i = 0; i < tokens.length; i++) {
    final token = tokens[i];
    if (consumed.contains(i) ||
        insideTime(token) ||
        token.start < segmentStart ||
        token.end > segmentEnd ||
        _parseDayToken(token[0]!) == null) {
      continue;
    }
    final distance = token.end <= time.start
        ? time.start - token.end
        : token.start - time.end;
    if (distance < closestDistance) {
      closest = i;
      closestDistance = distance;
    }
  }

  if (closest == null) {
    return null;
  }

  // Extend to neighbouring day tokens, e.g. "Mon, Wed".
  var first = closest;
  var last = closest;
  bool isDay(int i) =>
      i >= 0 &&
      i < tokens.length &&
      !consumed.contains(i) &&
      !insideTime(tokens[i]) &&
      tokens[i].start >= segmentStart &&
      tokens[i].end <= segmentEnd &&
      _parseDayToken(tokens[i][0]!) != null;
  while (isDay(first - 1)) {
    first--;
  }
  while (isDay(last + 1)) {
    last++;
  }

  final days = <int>[];
  for (var i = first; i <= last; i++) {
    consumed.add(i);
    days.addAll(_parseDayToken(tokens[i][0]!)!);
  }
  return _uniqueSorted(days);
}

// ---------------------------------------------------------------------------
// Title, room and teacher

List<String> _remainingFields(
  String row,
  List<RegExpMatch> tokens,
  Set<int> consumedTokens,
  List<_TimeMatch> times,
) {
  final removed = <(int, int)>[
    for (final time in times) (time.start, time.end),
    for (final index in consumedTokens)
      (tokens[index].start, tokens[index].end),
  ]..sort((a, b) => a.$1.compareTo(b.$1));

  final buffer = StringBuffer();
  var cursor = 0;
  for (final (start, end) in removed) {
    if (start > cursor) {
      buffer.write(row.substring(cursor, start));
    }
    buffer.write(ocrColumnSeparator);
    if (end > cursor) {
      cursor = end;
    }
  }
  if (cursor < row.length) {
    buffer.write(row.substring(cursor));
  }

  return buffer
      .toString()
      .split(RegExp(r'\s{2,}|\t|\|'))
      .map(
        (field) =>
            field.trim().replaceAll(RegExp(r'^[-–—:,;]+|[-–—:,;]+$'), ''),
      )
      .map((field) => field.trim())
      .where((field) => RegExp(r'[A-Za-z]').hasMatch(field))
      .toList();
}

final _instructorPattern = RegExp(
  r"^(?:mr|mrs|ms|miss|dr|prof|engr|atty|sir|ma'?am|teacher|instructor|faculty)\b\.?",
  caseSensitive: false,
);
final _surnameFirstPattern = RegExp(r"^[A-Z][A-Za-z'\-]+,\s*[A-Z]");
final _roomPattern = RegExp(
  r'^(?:rm|room|lab|laboratory|bldg|building|hall|gym|court|field)\b\.?',
  caseSensitive: false,
);
final _inlineRoomPattern = RegExp(
  r'\b(?:rm|room)\.?\s*#?\s*[A-Za-z]?\d[\w-]*',
  caseSensitive: false,
);
final _codePattern = RegExp(r'^[A-Za-z]{1,6}\s?-?\d{1,4}[A-Za-z]?$');

({String title, String room, String instructor}) _classifyFields(
  List<String> fields,
) {
  var room = '';
  var instructor = '';
  final codes = <String>[];
  final others = <String>[];

  for (final field in fields) {
    final labelled = _fixCommonOcrMistakes(field).replaceFirst(
      RegExp(
        r'^(?:subject|course|title|description)\s*:\s*',
        caseSensitive: false,
      ),
      '',
    );
    if (instructor.isEmpty &&
        (_instructorPattern.hasMatch(labelled) ||
            _surnameFirstPattern.hasMatch(labelled))) {
      instructor = labelled
          .replaceFirst(
            RegExp(
              r'^(?:teacher|instructor|faculty)\s*:?\s*',
              caseSensitive: false,
            ),
            '',
          )
          .trim();
      continue;
    }
    if (room.isEmpty && _roomPattern.hasMatch(labelled)) {
      room = labelled;
      continue;
    }
    if (_codePattern.hasMatch(labelled)) {
      codes.add(labelled);
      continue;
    }
    others.add(labelled);
  }

  // The first code-like value is usually the course code; a later one is
  // usually the room (e.g. "IT101 ... CL2").
  if (room.isEmpty && codes.length > 1) {
    room = codes.removeLast();
  }

  // Pull an inline "Rm 301" out of a longer field when there are no columns.
  if (room.isEmpty) {
    for (var i = 0; i < others.length; i++) {
      final match = _inlineRoomPattern.firstMatch(others[i]);
      if (match != null) {
        room = match[0]!.trim();
        others[i] = others[i].replaceRange(match.start, match.end, ' ').trim();
        break;
      }
    }
  }

  others.removeWhere((field) => !RegExp(r'[A-Za-z]{2,}').hasMatch(field));
  others.sort((a, b) => _letterCount(b).compareTo(_letterCount(a)));

  var title = others.isNotEmpty ? others.first : '';
  if (title.isEmpty && codes.isNotEmpty) {
    title = codes.first;
  }

  return (
    title: title.replaceAll(RegExp(r'\s+'), ' '),
    room: room.replaceAll(RegExp(r'\s+'), ' '),
    instructor: instructor.replaceAll(RegExp(r'\s+'), ' '),
  );
}

/// OCR sometimes returns "Rm" and "301" as separate cells. Alone, the number
/// would be dropped, so put the two back together.
String _joinSplitRooms(String row) => row.replaceAllMapped(
  RegExp(
    r'\b(rm|rrn|room)(\.?)\s{2,}(?=#?[A-Za-z]?\d[\w-]*(?:\s|$))',
    caseSensitive: false,
  ),
  (match) => '${match[1]}${match[2]} ',
);

/// OCR often reads "m" as "rn" ("Rrn 204"), so repair the room prefix.
String _fixCommonOcrMistakes(String field) =>
    field.replaceFirst(RegExp(r'^R(?:rn|nn)(?=\.?\s*#?\s*\w*\d)'), 'Rm');

int _letterCount(String value) => RegExp(r'[A-Za-z]').allMatches(value).length;
