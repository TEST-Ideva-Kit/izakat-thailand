// T004: tabular Islamic calendar (CAL-01..05, HWL-07), civil epoch.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/time/effective_date.dart';
import 'package:mobile/features/zakat/domain/hijri_calendar.dart';

import 'support/fixture_loader.dart';

HijriDate hijri(int y, int m, int d) => HijriDate.tryCreate(y, m, d)!;

HijriDate toHijriOk(CalendarDate value) => switch (toHijri(value)) {
  CalendarOk(:final value) => value,
  CalendarOutOfRange() => fail('out of range $value'),
};

CalendarDate toGregorianOk(HijriDate value) => switch (toGregorian(value)) {
  CalendarOk(:final value) => value,
  CalendarOutOfRange() => fail('out of range $value'),
};

void main() {
  test('JDN 1948440 is 1 Muharram 1 AH and a Friday', () {
    expect(islamicEpochJdn, 1948440);
    expect(hijriToJdn(hijri(1, 1, 1)), 1948440);
    expect(jdnToHijri(1948440), hijri(1, 1, 1));
    expect(weekdayOfJdn(1948440), 5); // 0 = Sunday
    expect(jdnToGregorian(1948440), CalendarDate(622, 7, 19));
  });

  test('worked check: 2026-06-16 is 30 Dhu al-Hijjah 1447', () {
    expect(gregorianToJdn(CalendarDate(2026, 6, 16)), 2461208);
    expect(hijriToJdn(hijri(1447, 1, 1)), 2460854);
    expect(hijriToJdn(hijri(1447, 12, 1)), 2461179);
    expect(toHijriOk(CalendarDate(2026, 6, 16)), hijri(1447, 12, 30));
  });

  test('round trip and day-to-day continuity, 1900-01-01 to 2199-12-31', () {
    final epoch = DateTime.utc(1970, 1, 1);
    final first = gregorianToJdn(CalendarDate(1900, 1, 1));
    final last = gregorianToJdn(CalendarDate(2199, 12, 31));
    HijriDate? previous;
    var days = 0;
    for (var jdn = first; jdn <= last; jdn++) {
      final g = jdnToGregorian(jdn);
      expect(gregorianToJdn(g), jdn);
      // Cross-check against SDK UTC epoch-day arithmetic (+2440588).
      final utc = DateTime.utc(g.year, g.month, g.day);
      if (jdn % 97 == 0 || jdn == first || jdn == last) {
        expect(utc.difference(epoch).inDays + 2440588, jdn, reason: '$g');
      }
      final h = toHijriOk(g);
      expect(hijriToJdn(h), jdn, reason: '$g');
      expect(toGregorianOk(h), g);
      if (previous != null) {
        final expectedNext =
            previous.day < hijriMonthLength(previous.year, previous.month)
            ? hijri(previous.year, previous.month, previous.day + 1)
            : previous.month < 12
            ? hijri(previous.year, previous.month + 1, 1)
            : hijri(previous.year + 1, 1, 1);
        expect(h, expectedNext, reason: '$g');
      }
      previous = h;
      days++;
    }
    expect(days, last - first + 1);
  });

  test('SDK epoch-day cross-check for every day of the supported range', () {
    final epoch = DateTime.utc(1970, 1, 1);
    var utc = DateTime.utc(1900, 1, 1);
    final end = DateTime.utc(2199, 12, 31);
    while (!utc.isAfter(end)) {
      final g = CalendarDate(utc.year, utc.month, utc.day);
      expect(gregorianToJdn(g), utc.difference(epoch).inDays + 2440588);
      utc = DateTime.utc(utc.year, utc.month, utc.day + 1);
    }
  });

  test('leap years in the cycle 1441-1470 follow (14 + 11y) mod 30 < 11', () {
    final leap = [
      for (var y = 1441; y <= 1470; y++)
        if (isHijriLeapYear(y)) y,
    ];
    expect(leap, [
      1442,
      1445,
      1447,
      1450,
      1453,
      1456,
      1458,
      1461,
      1464,
      1466,
      1469,
    ]);
    var cycleDays = 0;
    for (var y = 1441; y <= 1470; y++) {
      final length =
          hijriToJdn(hijri(y + 1, 1, 1)) - hijriToJdn(hijri(y, 1, 1));
      expect(length, isHijriLeapYear(y) ? 355 : 354, reason: '$y');
      cycleDays += length;
    }
    expect(cycleDays, 10631);
    expect(hijriMonthLength(1447, 12), 30);
    expect(hijriMonthLength(1448, 12), 29);
    expect(hijriMonthLength(1448, 1), 30);
    expect(hijriMonthLength(1448, 2), 29);
    expect(HijriDate.tryCreate(1448, 12, 30), isNull);
    expect(HijriDate.tryCreate(1447, 12, 30), isNotNull);
    expect(HijriDate.tryCreate(1447, 13, 1), isNull);
    expect(HijriDate.tryCreate(1447, 2, 30), isNull);
    expect(HijriDate.tryCreate(1447, 1, 0), isNull);
  });

  test('every Gregorian/Hijri pair in fixtures.json converts both ways', () {
    final pairs = datePairs(loadFixtureDocument());
    // 115 originally; +13 from the 2026-10-17 review (assessment hawl starts
    // and receipts, and the FX-16 dipping-order variant).
    expect(pairs, hasLength(128));
    for (final (g, h) in pairs) {
      final gregorian = date(g);
      expect(toHijriOk(gregorian).toIso(), h, reason: g);
      expect(toGregorianOk(HijriDate.tryParseIso(h)!), gregorian, reason: h);
    }
  });

  test('the date reference table in fixtures.md matches every column', () {
    const weekdays = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
    final lines = File(fixturesMdPath).readAsLinesSync();
    final from = lines.indexOf('### Date reference table');
    expect(from, isNonNegative);
    final rows = lines
        .skip(from)
        .takeWhile((line) => !line.startsWith('## '))
        .where((line) => RegExp(r'^\| \d{4}-\d{2}-\d{2} \|').hasMatch(line))
        .toList();
    expect(rows, hasLength(31));
    for (final row in rows) {
      final cells = row.split('|').map((c) => c.trim()).toList()
        ..removeAt(0)
        ..removeLast();
      final g = date(cells[0]);
      final jdn = gregorianToJdn(g);
      expect(weekdays[weekdayOfJdn(jdn)], cells[1], reason: row);
      expect(jdn, int.parse(cells[2]), reason: row);
      final h = toHijriOk(g);
      expect(h.year, int.parse(cells[3]), reason: row);
      final yearStart = hijriToJdn(hijri(h.year, 1, 1));
      expect(yearStart, int.parse(cells[4]), reason: row);
      expect(jdn - yearStart, int.parse(cells[5]), reason: row);
      expect(h.month, int.parse(cells[6]), reason: row);
      expect(hijriToJdn(hijri(h.year, h.month, 1)), int.parse(cells[7]));
      expect(cells[8], startsWith(h.toIso()), reason: row);
    }
  });

  test('year starts quoted in fixtures.md', () {
    expect(toGregorianOk(hijri(1446, 1, 1)), CalendarDate(2024, 7, 8));
    expect(toGregorianOk(hijri(1447, 1, 1)), CalendarDate(2025, 6, 27));
    expect(toGregorianOk(hijri(1448, 1, 1)), CalendarDate(2026, 6, 17));
    expect(toGregorianOk(hijri(1449, 1, 1)), CalendarDate(2027, 6, 6));
    expect(isHijriLeapYear(1446), isFalse);
    expect(isHijriLeapYear(1447), isTrue);
    expect(isHijriLeapYear(1448), isFalse);
  });

  group('FX-12 anniversary across the Hijri year boundary', () {
    final start = CalendarDate(2026, 6, 16);

    test('30 Dhu al-Hijjah 1447 clamps to 29 Dhu al-Hijjah 1448', () {
      final h = toHijriOk(start);
      expect(h, hijri(1447, 12, 30));
      final anniversary = anniversaryOf(h);
      expect(anniversary, hijri(1448, 12, 29));
      expect(toGregorianOk(anniversary), CalendarDate(2027, 6, 5));
    });

    test('negative checks 2027-06-16 and 2027-06-06 are not produced', () {
      final anniversary = toGregorianOk(anniversaryOf(toHijriOk(start)));
      expect(anniversary, isNot(CalendarDate(2027, 6, 16)));
      expect(anniversary, isNot(CalendarDate(2027, 6, 6)));
      // +354 days happens to coincide here; it is not the method.
      expect(gregorianToJdn(anniversary) - gregorianToJdn(start), 354);
    });

    test('an event at 23:30 Bangkok uses its captured civil date', () {
      final effective = bangkokInstant(start, 23);
      // A device in another zone would see 2026-06-16T16:00Z differently;
      // the captured civil date is authoritative (CAL-02).
      expect(effective.instantUtc, DateTime.utc(2026, 6, 16, 16));
      expect(toHijriOk(effective.date), hijri(1447, 12, 30));
    });
  });

  test('anniversaries keep month and day except the lost day 30', () {
    expect(anniversaryOf(hijri(1446, 8, 2)), hijri(1447, 8, 2));
    expect(anniversaryOf(hijri(1447, 9, 30)), hijri(1448, 9, 30));
    expect(anniversaryOf(hijri(1446, 12, 29)), hijri(1447, 12, 29));
    expect(anniversaryOf(hijri(1447, 12, 29)), hijri(1448, 12, 29));
    // A common-year day 29 never grows to 30 in a following leap year.
    expect(isHijriLeapYear(1450), isTrue);
    expect(anniversaryOf(hijri(1449, 12, 29)), hijri(1450, 12, 29));
  });

  test('out-of-range dates return a typed failure', () {
    expect(toHijri(CalendarDate(1899, 12, 31)), isA<CalendarOutOfRange>());
    expect(toHijri(CalendarDate(2200, 1, 1)), isA<CalendarOutOfRange>());
    expect(toHijri(CalendarDate(1900, 1, 1)), isA<CalendarOk<HijriDate>>());
    expect(toHijri(CalendarDate(2199, 12, 31)), isA<CalendarOk<HijriDate>>());
    final beyond = toHijriOk(CalendarDate(2199, 12, 31));
    expect(toGregorian(anniversaryOf(beyond)), isA<CalendarOutOfRange>());
    expect(toGregorian(hijri(1, 1, 1)), isA<CalendarOutOfRange>());
    expect(dualDateOf(CalendarDate(2200, 1, 1)), isA<CalendarOutOfRange>());
  });

  test('ISO text round-trips', () {
    expect(hijri(1447, 9, 12).toIso(), '1447-09-12');
    expect(HijriDate.tryParseIso('1447-09-12'), hijri(1447, 9, 12));
    expect(HijriDate.tryParseIso('1448-12-30'), isNull);
    expect(HijriDate.tryParseIso('1447-9-12'), isNull);
  });
}
