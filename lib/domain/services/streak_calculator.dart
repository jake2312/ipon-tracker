import 'dart:math';

import 'package:ipon_tracker/core/utils/date_utils.dart';
import 'package:ipon_tracker/domain/entities/daily_summary.dart';
import 'package:ipon_tracker/domain/entities/streak_stats.dart';

class StreakCalculator {
  const StreakCalculator();

  StreakStats calculate({
    required List<DailySummary> allSummaries,
    required DateTime month,
    DateTime? referenceDate,
  }) {
    final today = normalizeDate(referenceDate ?? DateTime.now());
    final summariesByKey = <String, DailySummary>{
      for (final s in allSummaries) s.dateKey: s,
    };

    final currentStreak = _calculateCurrentStreak(summariesByKey, today);
    final longestStreak = _calculateLongestStreak(summariesByKey);
    final monthStats = _calculateMonthlyStats(summariesByKey, month, today);

    return StreakStats(
      currentStreak: currentStreak,
      longestStreak: longestStreak,
      monthlyCompletionRate: monthStats.$1,
      completedDaysInMonth: monthStats.$2,
      totalTrackedDaysInMonth: monthStats.$3,
    );
  }

  int _calculateCurrentStreak(
    Map<String, DailySummary> summariesByKey,
    DateTime today,
  ) {
    // Requirement: if today is incomplete, streak ends at latest completed day.
    DateTime? streakEnd;
    var cursor = today;
    for (var i = 0; i < 3650; i++) {
      final summary = summariesByKey[dateToKey(cursor)];
      if (summary != null && summary.completed) {
        streakEnd = cursor;
        break;
      }
      cursor = cursor.subtract(const Duration(days: 1));
    }

    if (streakEnd == null) {
      return 0;
    }

    var streak = 0;
    var walk = streakEnd;
    for (var i = 0; i < 3650; i++) {
      final summary = summariesByKey[dateToKey(walk)];
      if (summary == null || !summary.completed) {
        break;
      }
      streak++;
      walk = walk.subtract(const Duration(days: 1));
    }
    return streak;
  }

  int _calculateLongestStreak(Map<String, DailySummary> summariesByKey) {
    if (summariesByKey.isEmpty) {
      return 0;
    }

    final dates = summariesByKey.values.map((e) => normalizeDate(e.date)).toList()
      ..sort((a, b) => a.compareTo(b));
    final firstDate = dates.first;
    final lastDate = dates.last;

    var cursor = firstDate;
    var current = 0;
    var best = 0;
    while (!cursor.isAfter(lastDate)) {
      final completed = summariesByKey[dateToKey(cursor)]?.completed ?? false;
      if (completed) {
        current++;
      } else {
        best = max(best, current);
        current = 0;
      }
      cursor = cursor.add(const Duration(days: 1));
    }
    best = max(best, current);
    return best;
  }

  (double, int, int) _calculateMonthlyStats(
    Map<String, DailySummary> summariesByKey,
    DateTime month,
    DateTime referenceDate,
  ) {
    final start = firstDayOfMonth(month);
    final endOfMonth = lastDayOfMonth(month);
    final effectiveEnd =
        (month.year == referenceDate.year && month.month == referenceDate.month)
            ? referenceDate
            : endOfMonth;
    final days = daysInRange(start, effectiveEnd);
    final completedDays = days
        .where((day) => summariesByKey[dateToKey(day)]?.completed ?? false)
        .length;
    final totalDays = days.length;
    final rate = totalDays == 0 ? 0.0 : (completedDays / totalDays) * 100;
    return (rate, completedDays, totalDays);
  }
}
