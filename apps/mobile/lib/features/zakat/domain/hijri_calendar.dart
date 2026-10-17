/// Tabular (arithmetic) Islamic calendar, convention `tabular-civil-2026.1`.
///
/// Policy rules CAL-01 to CAL-05 and HWL-07 of the UNAPPROVED policy
/// `provisional-2026.1`: civil (Friday) epoch JDN 1948440, a 30-year leap
/// cycle where year `y` is leap when `(14 + 11y) mod 30 < 11`, odd months of
/// 30 days and even months of 29, month 12 of 30 days in a leap year.
/// Integer arithmetic only. The convention is open decision D-POL-08; this
/// file depends on nothing but [CalendarDate] so it can be replaced.
library;

import '../../../core/time/effective_date.dart';

/// Identifier stored with every computed date (CAL-03).
const String tabularCivilConvention = 'tabular-civil-2026.1';

/// Julian Day Number of 1 Muharram 1 AH (civil epoch, a Friday).
const int islamicEpochJdn = 1948440;

/// First and last Gregorian dates the conversion accepts (CAL-01).
final CalendarDate supportedRangeStart = CalendarDate(1900, 1, 1);
final CalendarDate supportedRangeEnd = CalendarDate(2199, 12, 31);

final RegExp _isoHijri = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');

/// True when Hijri [year] has 355 days under the tabular rule.
bool isHijriLeapYear(int year) => (14 + 11 * year) % 30 < 11;

/// Days in Hijri [month] of [year].
int hijriMonthLength(int year, int month) {
  if (month == 12 && isHijriLeapYear(year)) return 30;
  return month.isOdd ? 30 : 29;
}

/// A validated tabular Hijri date.
final class HijriDate implements Comparable<HijriDate> {
  const HijriDate._(this.year, this.month, this.day);

  /// Returns null unless the fields name a real tabular Hijri date.
  static HijriDate? tryCreate(int year, int month, int day) {
    if (year < 1 || month < 1 || month > 12 || day < 1) return null;
    if (day > hijriMonthLength(year, month)) return null;
    return HijriDate._(year, month, day);
  }

  /// Parses canonical `YYYY-MM-DD` Hijri text.
  static HijriDate? tryParseIso(String text) {
    final match = _isoHijri.firstMatch(text);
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

  String toIso() =>
      '${year.toString().padLeft(4, '0')}-'
      '${month.toString().padLeft(2, '0')}-'
      '${day.toString().padLeft(2, '0')}';

  @override
  int compareTo(HijriDate other) {
    if (year != other.year) return year.compareTo(other.year);
    if (month != other.month) return month.compareTo(other.month);
    return day.compareTo(other.day);
  }

  @override
  bool operator ==(Object other) =>
      other is HijriDate &&
      other.year == year &&
      other.month == month &&
      other.day == day;

  @override
  int get hashCode => Object.hash(year, month, day);

  @override
  String toString() => toIso();
}

/// Fliegel–Van Flandern Gregorian date to Julian Day Number.
int gregorianToJdn(CalendarDate date) {
  final a = (14 - date.month) ~/ 12;
  final y = date.year + 4800 - a;
  final m = date.month + 12 * a - 3;
  return date.day +
      (153 * m + 2) ~/ 5 +
      365 * y +
      y ~/ 4 -
      y ~/ 100 +
      y ~/ 400 -
      32045;
}

/// Julian Day Number to proleptic Gregorian date (Fliegel–Van Flandern).
CalendarDate jdnToGregorian(int jdn) {
  var l = jdn + 68569;
  final n = 4 * l ~/ 146097;
  l = l - (146097 * n + 3) ~/ 4;
  final i = 4000 * (l + 1) ~/ 1461001;
  l = l - 1461 * i ~/ 4 + 31;
  final j = 80 * l ~/ 2447;
  final day = l - 2447 * j ~/ 80;
  l = j ~/ 11;
  final month = j + 2 - 12 * l;
  final year = 100 * (n - 49) + i + l;
  return CalendarDate(year, month, day);
}

/// Hijri date to Julian Day Number (CAL-01).
int hijriToJdn(HijriDate date) =>
    date.day +
    29 * (date.month - 1) +
    date.month ~/ 2 +
    354 * (date.year - 1) +
    (3 + 11 * date.year) ~/ 30 +
    islamicEpochJdn -
    1;

/// Julian Day Number (on or after the epoch) to Hijri date (CAL-01). Throws
/// [ArgumentError] before the epoch, where the floor divisions would be
/// applied to negative operands.
HijriDate jdnToHijri(int jdn) {
  if (jdn < islamicEpochJdn) {
    throw ArgumentError.value(jdn, 'jdn', 'before 1 Muharram 1 AH');
  }
  final year = (30 * (jdn - islamicEpochJdn) + 10646) ~/ 10631;
  final priorDays = jdn - hijriToJdn(HijriDate._(year, 1, 1));
  final month = (11 * priorDays + 330) ~/ 325;
  final day = jdn - hijriToJdn(HijriDate._(year, month, 1)) + 1;
  return HijriDate._(year, month, day);
}

/// Day of week of [jdn]: 0 = Sunday ... 6 = Saturday.
int weekdayOfJdn(int jdn) => (jdn + 1) % 7;

/// Whole days from [from] to [to] (negative when [to] is earlier).
int daysBetween(CalendarDate from, CalendarDate to) =>
    gregorianToJdn(to) - gregorianToJdn(from);

/// The anniversary of a hawl starting on [start]: the same month and day in
/// the next Hijri year, a missing day 30 clamped to 29 (HWL-07). Never a
/// Gregorian year or a fixed day count (CAL-05).
HijriDate anniversaryOf(HijriDate start) {
  final year = start.year + 1;
  final length = hijriMonthLength(year, start.month);
  return HijriDate._(
    year,
    start.month,
    start.day < length ? start.day : length,
  );
}

/// Outcome of a conversion: a value, or a date outside the supported range.
sealed class CalendarResult<T> {
  const CalendarResult();
}

final class CalendarOk<T> extends CalendarResult<T> {
  const CalendarOk(this.value);

  final T value;
}

/// The date is outside [supportedRangeStart]..[supportedRangeEnd]; nothing is
/// extrapolated or clamped.
final class CalendarOutOfRange<T> extends CalendarResult<T> {
  const CalendarOutOfRange();
}

bool _inRange(int jdn) =>
    jdn >= gregorianToJdn(supportedRangeStart) &&
    jdn <= gregorianToJdn(supportedRangeEnd);

/// Gregorian civil date to Hijri date (the civil date is authoritative;
/// sunset is ignored under this convention, CAL-02).
CalendarResult<HijriDate> toHijri(CalendarDate date) {
  final jdn = gregorianToJdn(date);
  if (!_inRange(jdn)) return const CalendarOutOfRange();
  return CalendarOk(jdnToHijri(jdn));
}

/// Hijri date to Gregorian civil date.
CalendarResult<CalendarDate> toGregorian(HijriDate date) {
  final jdn = hijriToJdn(date);
  if (!_inRange(jdn)) return const CalendarOutOfRange();
  return CalendarOk(jdnToGregorian(jdn));
}

/// A date shown in both calendars with its convention (CAL-03).
final class DualDate implements Comparable<DualDate> {
  const DualDate._(this.gregorian, this.hijri);

  final CalendarDate gregorian;
  final HijriDate hijri;

  String get convention => tabularCivilConvention;

  @override
  int compareTo(DualDate other) => gregorian.compareTo(other.gregorian);

  @override
  bool operator ==(Object other) =>
      other is DualDate && other.gregorian == gregorian && other.hijri == hijri;

  @override
  int get hashCode => Object.hash(gregorian, hijri);

  @override
  String toString() => '$gregorian ($hijri AH)';
}

/// [date] with its Hijri equivalent, or out of range.
CalendarResult<DualDate> dualDateOf(CalendarDate date) =>
    switch (toHijri(date)) {
      CalendarOk(:final value) => CalendarOk(DualDate._(date, value)),
      CalendarOutOfRange() => const CalendarOutOfRange(),
    };

/// [date] with its Gregorian equivalent, or out of range.
CalendarResult<DualDate> dualDateOfHijri(HijriDate date) =>
    switch (toGregorian(date)) {
      CalendarOk(:final value) => CalendarOk(DualDate._(value, date)),
      CalendarOutOfRange() => const CalendarOutOfRange(),
    };
