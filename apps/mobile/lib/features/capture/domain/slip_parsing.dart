/// Thai and Latin slip text parsing for amounts and dates.
///
/// Amounts go through the 002 [Money] string parser, so no binary
/// floating-point value is ever involved. Dates yield the 002 date-evidence
/// results: several readings (Buddhist Era/Common Era, day/month order) need
/// an explicit user choice and are never resolved from locale.
/// Pure Dart: no Flutter, database or network dependency.
library;

import '../../../core/money/currency_registry.dart';
import '../../../core/money/money.dart';
import '../../../core/time/effective_date.dart';

/// Thai digit zero (U+0E50); ๐–๙ are contiguous.
const int _thaiZero = 0x0E50;

/// Maps Thai digits ๐–๙ to 0–9 and leaves every other character unchanged,
/// so the result has the same length as [text].
String normalizeThaiDigits(String text) => String.fromCharCodes(
  text.codeUnits.map(
    (unit) => unit >= _thaiZero && unit <= _thaiZero + 9
        ? 0x30 + unit - _thaiZero
        : unit,
  ),
);

/// Replaces NIKHAHIT + SARA AA (U+0E4D U+0E32), which OCR engines often
/// emit, with SARA AM (U+0E33): the canonical form the backup passphrase
/// policy also uses (`canonicalPassphrase`).
String composeSaraAm(String text) => text.replaceAll('\u0e4d\u0e32', '\u0e33');

/// Markers that name Thai baht on a slip.
const Map<String, String> _currencyMarkers = {
  'บาท': 'THB',
  'THB': 'THB',
  '฿': 'THB',
};

final RegExp _markedAmount = RegExp(
  r'^(?:(THB|฿)\s*)?([0-9][0-9,]*(?:\.[0-9]+)?)\s*(บาท|THB|฿)?$',
  caseSensitive: false,
);

/// An amount read from slip text.
final class SlipAmount {
  const SlipAmount({required this.amount, this.currencyMarker});

  /// Nonnegative magnitude in the template currency.
  final Money amount;

  /// The verbatim currency marker (`บาท`, `THB` or `฿`), when the text has
  /// one.
  final String? currencyMarker;
}

/// Reads a slip amount such as `1,250.00 บาท`, `THB 1,250.00`, `฿1,250.00`
/// or Thai-digit `๑,๒๕๐.๐๐`. Returns null, never a rounded or default value,
/// for malformed grouping, excess fractional digits, a sign, or a marker that
/// does not name [currency].
SlipAmount? parseSlipAmount(String text, Currency currency) {
  final match = _markedAmount.firstMatch(normalizeThaiDigits(text.trim()));
  if (match == null) return null;
  final prefix = match.group(1);
  final suffix = match.group(3);
  if (prefix != null && suffix != null) return null;
  final marker = prefix ?? suffix;
  if (marker != null &&
      _currencyMarkers[marker.toUpperCase()] != currency.code) {
    return null;
  }
  return switch (Money.parseMagnitude(match.group(2)!, currency)) {
    MoneyOk(:final value) => SlipAmount(amount: value, currencyMarker: marker),
    MoneyFailure() => null,
  };
}

/// Thai month abbreviations and full names, January first.
const List<(String, String)> _thaiMonths = [
  ('ม.ค.', 'มกราคม'),
  ('ก.พ.', 'กุมภาพันธ์'),
  ('มี.ค.', 'มีนาคม'),
  ('เม.ย.', 'เมษายน'),
  ('พ.ค.', 'พฤษภาคม'),
  ('มิ.ย.', 'มิถุนายน'),
  ('ก.ค.', 'กรกฎาคม'),
  ('ส.ค.', 'สิงหาคม'),
  ('ก.ย.', 'กันยายน'),
  ('ต.ค.', 'ตุลาคม'),
  ('พ.ย.', 'พฤศจิกายน'),
  ('ธ.ค.', 'ธันวาคม'),
];

const _englishMonths = [
  'january',
  'february',
  'march',
  'april',
  'may',
  'june',
  'july',
  'august',
  'september',
  'october',
  'november',
  'december',
];

// Keep matching and parsing in sync. OCR may split Thai initials or omit dots.
final _monthNames = <String, int>{
  for (var i = 0; i < 12; i++) ...{
    _thaiMonths[i].$1.replaceAll('.', ''): i + 1,
    _thaiMonths[i].$2: i + 1,
    _englishMonths[i]: i + 1,
    _englishMonths[i].substring(0, 3): i + 1,
  },
};
final _monthPattern = [
  for (final (short, full) in _thaiMonths) ...[
    full,
    short.split('.').where((s) => s.isNotEmpty).join(r'\s*\.?\s*') + r'\.?',
  ],
  for (final name in _englishMonths) ...[name, name.substring(0, 3) + r'\.?'],
].join('|');

const _numericPattern =
    r'(\d{1,2})\s*([/.\-])\s*(\d{1,2})\s*\2\s*(\d{4}|\d{2})';
final _namedPattern = r'(\d{1,2})\s*(' + _monthPattern + r')\s*(\d{4}|\d{2})';
final _numericDate = RegExp('^$_numericPattern\$');
final _namedMonthDate = RegExp('^$_namedPattern\$', caseSensitive: false);

/// Search the normalized OCR text but return the original Thai digits and spacing.
final _datePatterns = [
  for (final pattern in [_numericPattern, _namedPattern])
    RegExp(
      r'(?<![a-z0-9])(?<![0-9][.,])' + pattern + r'(?![a-z0-9])',
      caseSensitive: false,
    ),
];
Iterable<String> slipDateFragments(String text) sync* {
  final digits = normalizeThaiDigits(text);
  for (final pattern in _datePatterns) {
    for (final match in pattern.allMatches(digits)) {
      yield text.substring(match.start, match.end);
    }
  }
}

/// Four-digit years at or above this value are Buddhist Era.
const int _buddhistEraYear = 2400;

/// Gregorian readings of a year as written on a slip: a four-digit year
/// ≥2400 is Buddhist Era, a smaller four-digit year is Common Era, and a
/// two-digit year gives both BE 25yy and CE 20yy.
List<(DateCalendar, int)> _yearReadings(String digits) {
  final year = int.parse(digits);
  if (digits.length == 2) {
    return [
      (DateCalendar.buddhistEra, 2500 + year - buddhistEraOffset),
      (DateCalendar.gregorian, 2000 + year),
    ];
  }
  return year >= _buddhistEraYear
      ? [(DateCalendar.buddhistEra, year - buddhistEraOffset)]
      : [(DateCalendar.gregorian, year)];
}

/// Reads slip date text such as `17 ต.ค. 69`, `๑๗ ตุลาคม ๒๕๖๙`,
/// `17/10/2569` or `03/04/26`.
///
/// Every valid reading becomes a candidate. The result is resolved only when
/// exactly one candidate exists and the template declares the format
/// unambiguous ([unambiguousFormat]); otherwise it requires confirmation with
/// no suggested candidate.
DateParseResult parseSlipDate(String text, {bool unambiguousFormat = false}) {
  final normalized = normalizeThaiDigits(text.trim());
  // (order, gregorian year, month, day, calendar)
  final readings = <(DateFieldOrder, DateCalendar, int, int, int)>[];
  final numeric = _numericDate.firstMatch(normalized);
  final named = numeric == null ? _namedMonthDate.firstMatch(normalized) : null;
  if (numeric != null) {
    final first = int.parse(numeric.group(1)!);
    final second = int.parse(numeric.group(3)!);
    for (final (calendar, year) in _yearReadings(numeric.group(4)!)) {
      readings
        ..add((DateFieldOrder.dayMonthYear, calendar, year, second, first))
        ..add((DateFieldOrder.monthDayYear, calendar, year, first, second));
    }
  } else if (named != null) {
    final month =
        _monthNames[named
            .group(2)!
            .toLowerCase()
            .replaceAll(RegExp(r'[.\s]'), '')];
    if (month == null) {
      return DateInvalid(text, DateInvalidReason.unrecognizedFormat);
    }
    final day = int.parse(named.group(1)!);
    for (final (calendar, year) in _yearReadings(named.group(3)!)) {
      readings.add((DateFieldOrder.dayMonthYear, calendar, year, month, day));
    }
  } else {
    return DateInvalid(text, DateInvalidReason.unrecognizedFormat);
  }

  final candidates = <DateCandidate>[];
  final seen = <CalendarDate>{};
  for (final (order, calendar, year, month, day) in readings) {
    final date = CalendarDate.tryCreate(year, month, day);
    if (date == null || !seen.add(date)) continue;
    candidates.add(
      DateCandidate(
        date: date,
        interpretation: DateInterpretation(
          calendar: calendar,
          order: order,
          originalText: text,
        ),
      ),
    );
  }
  if (candidates.isEmpty) {
    return DateInvalid(text, DateInvalidReason.notACalendarDate);
  }
  if (candidates.length == 1 && unambiguousFormat) {
    return DateResolved(candidates.single);
  }
  return DateRequiresConfirmation(
    originalText: text,
    candidates: List.unmodifiable(candidates),
    suggested: null,
  );
}

/// An abbreviated year can mean either 20yy CE or 25yy BE. Compare both
/// in the current Buddhist era before checking whether the date is in range.
int paymentYear(String digits, int currentYear) {
  final currentBE = currentYear + buddhistEraOffset;
  int distance(int year) => (year + buddhistEraOffset - currentBE).abs();
  return _yearReadings(digits)
      .map((reading) => reading.$2)
      .reduce((a, b) => distance(a) < distance(b) ? a : b);
}

/// Compare normalized slip years in BE. Only resolve competing calendars,
/// never competing day/month orders or unrelated OCR readings.
List<DateCandidate> paymentDateOptions(
  List<DateCandidate> readings,
  CalendarDate today,
) {
  if (readings.isEmpty) return const [];
  final original = readings.first.interpretation.originalText;
  var options = readings;
  if (readings.every((c) => c.interpretation.originalText == original)) {
    final source = normalizeThaiDigits(original.trim());
    final digits =
        _numericDate.firstMatch(source)?.group(4) ??
        _namedMonthDate.firstMatch(source)?.group(3);
    if (digits != null && digits.length == 2) {
      final year = paymentYear(digits, today.year);
      options = readings.where((c) => c.date.year == year).toList();
    }
  }
  if (options.any((c) => c.date.isAfter(today))) {
    // Do not turn a future reading into a different date by elimination.
    return const [];
  }
  return {for (final c in options) c.date: c}.values.toList();
}
