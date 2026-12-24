import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/time/effective_date.dart';
import 'package:mobile/features/habits/domain/activity_days.dart';

ActivityEvent _posted(int day) => ActivityEvent(
  kind: ActivityKind.recordPosted,
  localDate: CalendarDate(2026, 3, day),
);

ActivityEvent _reviewed(int day) => ActivityEvent(
  kind: ActivityKind.recordReviewed,
  localDate: CalendarDate(2026, 3, day),
);

void main() {
  test('no events give no days and no streak', () {
    expect(activityDays(const []), isEmpty);
    final streak = computeActivityStreak(
      const [],
      today: CalendarDate(2026, 3, 10),
    );
    expect(streak.current, 0);
    expect(streak.longest, 0);
    expect(streak.activeToday, isFalse);
  });

  test('postings and reviews on one date count as one day', () {
    final days = activityDays([_posted(5), _reviewed(5), _posted(5)]);
    expect(days, {CalendarDate(2026, 3, 5)});
  });

  test('postings and reviews together form one unordered run', () {
    final streak = computeActivityStreak([
      _posted(10),
      _reviewed(9),
      _posted(8),
    ], today: CalendarDate(2026, 3, 10));
    expect(streak.current, 3);
    expect(streak.longest, 3);
    expect(streak.activeToday, isTrue);
  });

  test('yesterday keeps the streak alive but two days ago does not', () {
    final events = [_posted(8), _reviewed(9)];
    final open = computeActivityStreak(
      events,
      today: CalendarDate(2026, 3, 10),
    );
    expect(open.current, 2);
    expect(open.activeToday, isFalse);
    final broken = computeActivityStreak(
      events,
      today: CalendarDate(2026, 3, 11),
    );
    expect(broken.current, 0);
    expect(broken.longest, 2);
  });

  test('capture keeps the local date on both sides of midnight', () {
    final late = ActivityEvent.capture(
      kind: ActivityKind.recordPosted,
      localTime: DateTime(2026, 12, 31, 23, 59, 59),
    );
    final early = ActivityEvent.capture(
      kind: ActivityKind.recordReviewed,
      localTime: DateTime(2027, 1, 1, 0, 0, 1),
    );
    expect(late.localDate, CalendarDate(2026, 12, 31));
    expect(late.kind, ActivityKind.recordPosted);
    expect(early.localDate, CalendarDate(2027, 1, 1));
    expect(early.kind, ActivityKind.recordReviewed);
    final streak = computeActivityStreak([
      late,
      early,
    ], today: CalendarDate(2027, 1, 1));
    expect(streak.current, 2);
  });

  test('capture rejects a UTC time', () {
    expect(
      () => ActivityEvent.capture(
        kind: ActivityKind.recordPosted,
        localTime: DateTime.utc(2026, 3, 5, 23),
      ),
      throwsArgumentError,
    );
  });

  test('the returned days cannot be modified', () {
    final days = activityDays([_posted(5)]);
    expect(() => days.add(CalendarDate(2026, 3, 6)), throwsUnsupportedError);
  });
}
