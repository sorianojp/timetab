/// The school term: when classes run and which days are holidays. All
/// fields are optional; with nothing set, classes repeat every week forever.
class TermSettings {
  const TermSettings({this.startDate, this.endDate, this.holidays = const {}});

  static const empty = TermSettings();

  /// First day of the term (date only). Also anchors Week A / Week B.
  final DateTime? startDate;

  /// Last day of the term (date only), inclusive.
  final DateTime? endDate;

  /// Days with no classes (date only).
  final Set<DateTime> holidays;

  bool get isEmpty => startDate == null && endDate == null && holidays.isEmpty;

  /// Whether any setting can stop a weekly class from happening.
  bool get limitsOccurrences => !isEmpty;

  bool isHoliday(DateTime date) => holidays.contains(dateOnly(date));

  bool isBeforeTerm(DateTime date) {
    final start = startDate;
    return start != null && dateOnly(date).isBefore(start);
  }

  bool isAfterTerm(DateTime date) {
    final end = endDate;
    return end != null && dateOnly(date).isAfter(end);
  }

  TermSettings copyWith({
    DateTime? startDate,
    DateTime? endDate,
    Set<DateTime>? holidays,
    bool clearStartDate = false,
    bool clearEndDate = false,
  }) {
    return TermSettings(
      startDate: clearStartDate ? null : (startDate ?? this.startDate),
      endDate: clearEndDate ? null : (endDate ?? this.endDate),
      holidays: holidays ?? this.holidays,
    );
  }

  Map<String, dynamic> toJson() => {
    if (startDate != null) 'startDate': _formatDate(startDate!),
    if (endDate != null) 'endDate': _formatDate(endDate!),
    'holidays': [for (final day in holidays.toList()..sort()) _formatDate(day)],
  };

  factory TermSettings.fromJson(Map<String, dynamic> json) {
    DateTime? parse(Object? value) =>
        value is String ? DateTime.tryParse(value) : null;
    final start = parse(json['startDate']);
    final end = parse(json['endDate']);
    final rawHolidays = json['holidays'];
    return TermSettings(
      startDate: start == null ? null : dateOnly(start),
      endDate: end == null ? null : dateOnly(end),
      holidays: {
        if (rawHolidays is List)
          for (final value in rawHolidays)
            if (parse(value) case final DateTime day) dateOnly(day),
      },
    );
  }
}

DateTime dateOnly(DateTime value) =>
    DateTime(value.year, value.month, value.day);

String _formatDate(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';
