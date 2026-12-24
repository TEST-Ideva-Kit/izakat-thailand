/// Activity days for the daily recording streak.
///
/// An activity day comes from a record being posted or reviewed. Its date is
/// the user's local calendar date of that action, captured once when it
/// happens. It is never re-derived from a UTC audit timestamp or taken from
/// the record's financial effective date.
/// Pure Dart: no Flutter, database, clock or network dependency.
library;

import '../../../core/time/effective_date.dart';
import 'streak.dart';

/// The user actions that count towards the streak.
enum ActivityKind { recordPosted, recordReviewed }

/// One counted action and the local date on which the user performed it.
final class ActivityEvent {
  /// Restores an event from its already captured [localDate].
  const ActivityEvent({required this.kind, required this.localDate});

  /// Captures the date of an action happening at [localTime], the device's
  /// wall-clock time. Throws [ArgumentError] for a UTC value, whose date may
  /// differ from the user's local date.
  factory ActivityEvent.capture({
    required ActivityKind kind,
    required DateTime localTime,
  }) {
    if (localTime.isUtc) {
      throw ArgumentError.value(localTime, 'localTime', 'must be local time');
    }
    return ActivityEvent(
      kind: kind,
      localDate: CalendarDate(localTime.year, localTime.month, localTime.day),
    );
  }

  final ActivityKind kind;
  final CalendarDate localDate;
}

/// The distinct local dates that have at least one posting or review.
Set<CalendarDate> activityDays(Iterable<ActivityEvent> events) =>
    Set.unmodifiable({for (final event in events) event.localDate});

/// The streak earned by [events], as seen on the user's local date [today].
StreakSummary computeActivityStreak(
  Iterable<ActivityEvent> events, {
  required CalendarDate today,
}) => computeStreak(activityDays(events), today: today);
