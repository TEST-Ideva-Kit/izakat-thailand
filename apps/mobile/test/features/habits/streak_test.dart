import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/time/effective_date.dart';
import 'package:mobile/features/habits/domain/streak.dart';

CalendarDate _d(String iso) => CalendarDate.tryParseIso(iso)!;

StreakSummary _streak(List<String> days, {String today = '2026-03-10'}) =>
    computeStreak(days.map(_d), today: _d(today));

void _expectStreak(
  StreakSummary summary, {
  required int current,
  required int longest,
  required bool activeToday,
}) {
  expect(summary.current, current);
  expect(summary.longest, longest);
  expect(summary.activeToday, activeToday);
}

void main() {
  test('no activity has no streak', () {
    _expectStreak(_streak([]), current: 0, longest: 0, activeToday: false);
  });

  test('activity today starts a streak', () {
    _expectStreak(
      _streak(['2026-03-10']),
      current: 1,
      longest: 1,
      activeToday: true,
    );
  });

  test('yesterday keeps the streak while today is open', () {
    _expectStreak(
      _streak(['2026-03-08', '2026-03-09']),
      current: 2,
      longest: 2,
      activeToday: false,
    );
  });

  test('a full missed day breaks the current streak only', () {
    _expectStreak(
      _streak(['2026-03-07', '2026-03-08']),
      current: 0,
      longest: 2,
      activeToday: false,
    );
  });

  test('repeated and unordered events count each day once', () {
    _expectStreak(
      _streak(['2026-03-10', '2026-03-09', '2026-03-10', '2026-03-09']),
      current: 2,
      longest: 2,
      activeToday: true,
    );
  });

  test('longest streak may be older than the current one', () {
    _expectStreak(
      _streak([
        '2026-02-01',
        '2026-02-02',
        '2026-02-03',
        '2026-03-09',
        '2026-03-10',
      ]),
      current: 2,
      longest: 3,
      activeToday: true,
    );
  });

  test('runs continue across leap day, month and year ends', () {
    expect(
      _streak([
        '2028-02-28',
        '2028-02-29',
        '2028-03-01',
      ], today: '2028-03-01').current,
      3,
    );
    expect(
      _streak(['2026-12-31', '2027-01-01'], today: '2027-01-02').current,
      2,
    );
    expect(
      _streak(['2026-02-28', '2026-03-01'], today: '2026-03-01').current,
      2,
    );
  });

  test('dates after today are not counted yet', () {
    _expectStreak(
      _streak(['2026-03-09', '2026-03-11', '2026-03-12']),
      current: 1,
      longest: 1,
      activeToday: false,
    );
    _expectStreak(
      _streak(['2026-03-11']),
      current: 0,
      longest: 0,
      activeToday: false,
    );
  });
}
