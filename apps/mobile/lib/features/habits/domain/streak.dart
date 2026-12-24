/// Daily recording streak.
///
/// An activity day is the user's local calendar date on which they recorded or
/// reviewed records. It is the date of that action, not the financial effective
/// date of the record, so back-dating a record cannot fill a missed day.
/// Days are [CalendarDate] values, so a later time-zone change cannot move them.
/// Pure Dart: no Flutter, database, clock or network dependency.
library;

import '../../../core/time/effective_date.dart';

/// Streak lengths, in days, as seen on one local date.
final class StreakSummary {
  const StreakSummary({
    required this.current,
    required this.longest,
    required this.activeToday,
  });

  /// The run ending today, or ending yesterday while today is still open.
  final int current;

  /// The longest run up to and including today.
  final int longest;

  /// Whether today already counts.
  final bool activeToday;
}

/// Computes the streak on the user's local date [today].
///
/// [activityDays] may be unordered and repeat a date once per event. Dates
/// after [today] (for example after travelling west) are not counted until
/// [today] reaches them.
StreakSummary computeStreak(
  Iterable<CalendarDate> activityDays, {
  required CalendarDate today,
}) {
  final todayNumber = _dayNumber(today);
  final days = <int>{
    for (final date in activityDays)
      if (!date.isAfter(today)) _dayNumber(date),
  };
  final sorted = days.toList()..sort();

  var run = 0;
  var longest = 0;
  int? previous;
  for (final day in sorted) {
    run = previous != null && day == previous + 1 ? run + 1 : 1;
    if (run > longest) longest = run;
    previous = day;
  }

  // `run` is now the length of the latest run, which ends on `previous`.
  final alive = previous != null && todayNumber - previous <= 1;
  return StreakSummary(
    current: alive ? run : 0,
    longest: longest,
    activeToday: days.contains(todayNumber),
  );
}

/// Consecutive calendar dates have consecutive numbers. UTC has no daylight
/// saving, so every day is exactly the same length.
int _dayNumber(CalendarDate date) =>
    DateTime.utc(date.year, date.month, date.day).millisecondsSinceEpoch ~/
    Duration.millisecondsPerDay;
