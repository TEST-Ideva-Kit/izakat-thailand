/// Financial effective-date evidence.
///
/// A calendar date is a plain proleptic Gregorian year/month/day. It has no
/// time of day and no time zone, so device time-zone changes cannot move it.
library;

final RegExp _isoDate = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');

bool _isLeapYear(int year) =>
    (year % 4 == 0 && year % 100 != 0) || year % 400 == 0;

int _daysInMonth(int year, int month) => switch (month) {
  2 => _isLeapYear(year) ? 29 : 28,
  4 || 6 || 9 || 11 => 30,
  _ => 31,
};

/// A canonical Gregorian calendar date (`YYYY-MM-DD`).
final class CalendarDate implements Comparable<CalendarDate> {
  const CalendarDate._(this.year, this.month, this.day);

  /// Creates a date from trusted constants; throws [ArgumentError] if invalid.
  factory CalendarDate(int year, int month, int day) {
    final date = tryCreate(year, month, day);
    if (date == null) {
      throw ArgumentError('Invalid calendar date $year-$month-$day');
    }
    return date;
  }

  /// Returns null when the fields do not name a real date in years 1–9999.
  static CalendarDate? tryCreate(int year, int month, int day) {
    if (year < 1 || year > 9999 || month < 1 || month > 12 || day < 1) {
      return null;
    }
    if (day > _daysInMonth(year, month)) return null;
    return CalendarDate._(year, month, day);
  }

  /// Parses canonical `YYYY-MM-DD` text.
  static CalendarDate? tryParseIso(String text) {
    final match = _isoDate.firstMatch(text);
    if (match == null) return null;
    return tryCreate(
      int.parse(match.group(1)!),
      int.parse(match.group(2)!),
      int.parse(match.group(3)!),
    );
  }

  final int year;
  final int month;
  final int day;

  bool isBefore(CalendarDate other) => compareTo(other) < 0;
  bool isAfter(CalendarDate other) => compareTo(other) > 0;

  String toIso() =>
      '${year.toString().padLeft(4, '0')}-'
      '${month.toString().padLeft(2, '0')}-'
      '${day.toString().padLeft(2, '0')}';

  @override
  int compareTo(CalendarDate other) {
    if (year != other.year) return year.compareTo(other.year);
    if (month != other.month) return month.compareTo(other.month);
    return day.compareTo(other.day);
  }

  @override
  bool operator ==(Object other) =>
      other is CalendarDate &&
      other.year == year &&
      other.month == month &&
      other.day == day;

  @override
  int get hashCode => Object.hash(year, month, day);

  @override
  String toString() => toIso();
}

/// Offset between Thai Buddhist Era and Gregorian years for modern dates.
const int buddhistEraOffset = 543;

/// Years at or above this value may be unlabelled Buddhist Era input.
const int _possibleBuddhistEraYear = 2400;

/// Calendar convention of the original input text.
enum DateCalendar { gregorian, buddhistEra }

/// Field order used to read numeric date text.
enum DateFieldOrder { yearMonthDay, dayMonthYear, monthDayYear }

/// How an effective date was supplied.
enum DateEvidenceSource {
  /// The visible, editable current-date default of quick entry.
  quickEntryDefault,
  userEntered,
  pasted,
  template,
}

/// The confirmed reading of original date text.
final class DateInterpretation {
  const DateInterpretation({
    required this.calendar,
    required this.order,
    required this.originalText,
  });

  final DateCalendar calendar;
  final DateFieldOrder order;
  final String originalText;

  @override
  bool operator ==(Object other) =>
      other is DateInterpretation &&
      other.calendar == calendar &&
      other.order == order &&
      other.originalText == originalText;

  @override
  int get hashCode => Object.hash(calendar, order, originalText);
}

/// One possible canonical date for some original text.
final class DateCandidate {
  const DateCandidate({required this.date, required this.interpretation});

  final CalendarDate date;
  final DateInterpretation interpretation;

  @override
  bool operator ==(Object other) =>
      other is DateCandidate &&
      other.date == date &&
      other.interpretation == interpretation;

  @override
  int get hashCode => Object.hash(date, interpretation);

  @override
  String toString() => 'DateCandidate($date, ${interpretation.order.name})';
}

enum DateInvalidReason { unrecognizedFormat, notACalendarDate }

/// Outcome of reading date text: resolved, needs confirmation, or invalid.
sealed class DateParseResult {
  const DateParseResult();

  String get originalText;
}

final class DateResolved extends DateParseResult {
  const DateResolved(this.candidate);

  final DateCandidate candidate;

  @override
  String get originalText => candidate.interpretation.originalText;
}

/// Several readings are possible; only an explicit user choice resolves it.
final class DateRequiresConfirmation extends DateParseResult {
  const DateRequiresConfirmation({
    required this.originalText,
    required this.candidates,
    required this.suggested,
  });

  @override
  final String originalText;
  final List<DateCandidate> candidates;

  /// A locale-derived hint for presentation. Never a confirmation.
  final DateCandidate? suggested;
}

final class DateInvalid extends DateParseResult {
  const DateInvalid(this.originalText, this.reason);

  @override
  final String originalText;
  final DateInvalidReason reason;
}

final RegExp _isoInput = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');
final RegExp _numericInput = RegExp(r'^(\d{1,2})([/.\-])(\d{1,2})\2(\d{4})$');

/// Reads typed or pasted date text without trusting locale.
///
/// [calendar] is the user's explicit calendar label; when null, a year that
/// could be Buddhist Era (>= 2400) yields both readings for confirmation.
/// [localeSuggestion] only marks a suggested candidate.
DateParseResult parseDateText(
  String text, {
  DateCalendar? calendar,
  DateFieldOrder? localeSuggestion,
}) {
  final original = text;
  final trimmed = text.trim();
  final readings = <(DateFieldOrder, int, int, int)>[];
  final iso = _isoInput.firstMatch(trimmed);
  final numeric = _numericInput.firstMatch(trimmed);
  final int year;
  if (iso != null) {
    year = int.parse(iso.group(1)!);
    readings.add((
      DateFieldOrder.yearMonthDay,
      year,
      int.parse(iso.group(2)!),
      int.parse(iso.group(3)!),
    ));
  } else if (numeric != null) {
    final first = int.parse(numeric.group(1)!);
    final second = int.parse(numeric.group(3)!);
    year = int.parse(numeric.group(4)!);
    readings
      ..add((DateFieldOrder.dayMonthYear, year, second, first))
      ..add((DateFieldOrder.monthDayYear, year, first, second));
  } else {
    return DateInvalid(original, DateInvalidReason.unrecognizedFormat);
  }

  final calendars = calendar != null
      ? [calendar]
      : year >= _possibleBuddhistEraYear
      ? const [DateCalendar.buddhistEra, DateCalendar.gregorian]
      : const [DateCalendar.gregorian];

  final candidates = <DateCandidate>[];
  final seen = <CalendarDate>{};
  for (final cal in calendars) {
    for (final (order, y, month, day) in readings) {
      final gregorianYear = cal == DateCalendar.buddhistEra
          ? y - buddhistEraOffset
          : y;
      final date = CalendarDate.tryCreate(gregorianYear, month, day);
      if (date == null || !seen.add(date)) continue;
      candidates.add(
        DateCandidate(
          date: date,
          interpretation: DateInterpretation(
            calendar: cal,
            order: order,
            originalText: original,
          ),
        ),
      );
    }
  }

  if (candidates.isEmpty) {
    return DateInvalid(original, DateInvalidReason.notACalendarDate);
  }
  // An unlabelled year in the Buddhist Era range always needs an explicit
  // calendar choice, even when only one reading is a real date.
  final unlabelledEra = calendar == null && year >= _possibleBuddhistEraYear;
  if (candidates.length == 1 && !unlabelledEra) {
    return DateResolved(candidates.single);
  }
  DateCandidate? suggested;
  for (final candidate in candidates) {
    if (candidate.interpretation.order == localeSuggestion) {
      suggested = candidate;
      break;
    }
  }
  return DateRequiresConfirmation(
    originalText: original,
    candidates: List.unmodifiable(candidates),
    suggested: suggested,
  );
}

/// Records the user's explicit choice. Throws [ArgumentError] when [choice]
/// is not one of the offered candidates.
DateResolved confirmDateCandidate(
  DateRequiresConfirmation pending,
  DateCandidate choice,
) {
  if (!pending.candidates.contains(choice)) {
    throw ArgumentError.value(choice, 'choice', 'not an offered candidate');
  }
  return DateResolved(choice);
}

/// A confirmed local wall-clock time.
final class LocalTime {
  const LocalTime._(this.hour, this.minute, this.second);

  static LocalTime? tryCreate(int hour, int minute, [int second = 0]) {
    if (hour < 0 || hour > 23 || minute < 0 || minute > 59) return null;
    if (second < 0 || second > 59) return null;
    return LocalTime._(hour, minute, second);
  }

  final int hour;
  final int minute;
  final int second;

  @override
  bool operator ==(Object other) =>
      other is LocalTime &&
      other.hour == hour &&
      other.minute == minute &&
      other.second == second;

  @override
  int get hashCode => Object.hash(hour, minute, second);
}

enum TimePrecision { dateOnly, instant }

/// Largest supported absolute UTC offset (±18:00).
const int _maxOffsetMinutes = 18 * 60;

/// The financial effective date of a record, with how precisely it is known.
///
/// The local [date] is authoritative and never recomputed from the device
/// time zone. A date-only value has no manufactured time or instant.
final class EffectiveDate {
  const EffectiveDate._({
    required this.date,
    required this.timeZoneId,
    required this.source,
    required this.precision,
    this.localTime,
    this.utcOffsetMinutes,
    this.instantUtc,
    this.interpretation,
  });

  /// A date-only effective date captured in [timeZoneId].
  factory EffectiveDate.dateOnly({
    required CalendarDate date,
    required String timeZoneId,
    required DateEvidenceSource source,
    DateInterpretation? interpretation,
  }) {
    if (timeZoneId.isEmpty) {
      throw ArgumentError.value(timeZoneId, 'timeZoneId', 'must be captured');
    }
    return EffectiveDate._(
      date: date,
      timeZoneId: timeZoneId,
      source: source,
      precision: TimePrecision.dateOnly,
      interpretation: interpretation,
    );
  }

  /// A confirmed local date and time with its UTC offset. Returns null for an
  /// out-of-range offset or missing time-zone identifier.
  static EffectiveDate? instant({
    required CalendarDate date,
    required LocalTime time,
    required int utcOffsetMinutes,
    required String timeZoneId,
    required DateEvidenceSource source,
    DateInterpretation? interpretation,
  }) {
    if (timeZoneId.isEmpty || utcOffsetMinutes.abs() > _maxOffsetMinutes) {
      return null;
    }
    final instant = DateTime.utc(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
      time.second,
    ).subtract(Duration(minutes: utcOffsetMinutes));
    return EffectiveDate._(
      date: date,
      timeZoneId: timeZoneId,
      source: source,
      precision: TimePrecision.instant,
      localTime: time,
      utcOffsetMinutes: utcOffsetMinutes,
      instantUtc: instant,
      interpretation: interpretation,
    );
  }

  final CalendarDate date;
  final String timeZoneId;
  final DateEvidenceSource source;
  final TimePrecision precision;
  final LocalTime? localTime;
  final int? utcOffsetMinutes;
  final DateTime? instantUtc;

  /// Original text and reading when the date was typed or pasted.
  final DateInterpretation? interpretation;

  /// True when this date is after the user's current local date [today].
  bool isFutureOn(CalendarDate today) => date.isAfter(today);

  @override
  bool operator ==(Object other) =>
      other is EffectiveDate &&
      other.date == date &&
      other.timeZoneId == timeZoneId &&
      other.source == source &&
      other.precision == precision &&
      other.localTime == localTime &&
      other.utcOffsetMinutes == utcOffsetMinutes &&
      other.instantUtc == instantUtc &&
      other.interpretation == interpretation;

  @override
  int get hashCode => Object.hash(
    date,
    timeZoneId,
    source,
    precision,
    localTime,
    utcOffsetMinutes,
    instantUtc,
    interpretation,
  );

  @override
  String toString() => 'EffectiveDate($date, ${precision.name})';
}

/// Known chronological relation between two effective dates.
enum ChronologyRelation { before, after, simultaneous, unknownOrder }

/// Compares financial chronology. Only known instants or different dates
/// establish order; recorded/audit time is never consulted.
ChronologyRelation compareChronology(EffectiveDate a, EffectiveDate b) {
  final ia = a.instantUtc;
  final ib = b.instantUtc;
  if (ia != null && ib != null) {
    final order = ia.compareTo(ib);
    if (order < 0) return ChronologyRelation.before;
    if (order > 0) return ChronologyRelation.after;
    return ChronologyRelation.simultaneous;
  }
  final order = a.date.compareTo(b.date);
  if (order < 0) return ChronologyRelation.before;
  if (order > 0) return ChronologyRelation.after;
  return ChronologyRelation.unknownOrder;
}

/// A stable total display order: date, then known instants, then date-only
/// items by stable ID. Display order is not chronology evidence.
int compareForDisplay(
  EffectiveDate a,
  String aStableId,
  EffectiveDate b,
  String bStableId,
) {
  final byDate = a.date.compareTo(b.date);
  if (byDate != 0) return byDate;
  final ia = a.instantUtc;
  final ib = b.instantUtc;
  if (ia != null && ib != null) {
    final byInstant = ia.compareTo(ib);
    if (byInstant != 0) return byInstant;
  } else if (ia != null) {
    return -1;
  } else if (ib != null) {
    return 1;
  }
  return aStableId.compareTo(bStableId);
}
