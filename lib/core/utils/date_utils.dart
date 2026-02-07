import 'package:intl/intl.dart';

DateTime normalizeDate(DateTime date) => DateTime(date.year, date.month, date.day);

String dateToKey(DateTime date) => DateFormat('yyyy-MM-dd').format(normalizeDate(date));

DateTime keyToDate(String key) {
  final parts = key.split('-');
  return DateTime(
    int.parse(parts[0]),
    int.parse(parts[1]),
    int.parse(parts[2]),
  );
}

bool isSameCalendarDay(DateTime a, DateTime b) => normalizeDate(a) == normalizeDate(b);

List<DateTime> daysInRange(DateTime start, DateTime endInclusive) {
  final normalizedStart = normalizeDate(start);
  final normalizedEnd = normalizeDate(endInclusive);
  final days = <DateTime>[];
  var cursor = normalizedStart;
  while (!cursor.isAfter(normalizedEnd)) {
    days.add(cursor);
    cursor = cursor.add(const Duration(days: 1));
  }
  return days;
}

DateTime firstDayOfMonth(DateTime month) => DateTime(month.year, month.month, 1);

DateTime lastDayOfMonth(DateTime month) => DateTime(month.year, month.month + 1, 0);

int weekNumber(DateTime date) {
  final dayOfYear = int.parse(DateFormat('D').format(date));
  return ((dayOfYear - date.weekday + 10) / 7).floor();
}
