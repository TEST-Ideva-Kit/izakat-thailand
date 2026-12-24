import '../../../core/time/effective_date.dart';

CalendarDate addDays(CalendarDate date, int days) {
  final t = DateTime.utc(
    date.year,
    date.month,
    date.day,
  ).add(Duration(days: days));
  return CalendarDate(t.year, t.month, t.day);
}
