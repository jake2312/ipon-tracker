import 'package:flutter_test/flutter_test.dart';
import 'package:ipon_tracker/core/utils/date_utils.dart';
import 'package:ipon_tracker/domain/entities/daily_summary.dart';
import 'package:ipon_tracker/domain/services/streak_calculator.dart';

DailySummary _summary(DateTime date, bool completed, {double total = 80, double goal = 80}) {
  final key = dateToKey(date);
  return DailySummary(
    id: 'g1|$key',
    goalId: 'g1',
    date: normalizeDate(date),
    dateKey: key,
    totalSaved: completed ? total : 0,
    dailyGoalAmount: goal,
    completed: completed,
    updatedAt: DateTime.now(),
  );
}

void main() {
  group('StreakCalculator', () {
    const calculator = StreakCalculator();

    test('current streak ends at latest completed day when today is incomplete', () {
      final summaries = [
        _summary(DateTime(2026, 2, 1), true),
        _summary(DateTime(2026, 2, 2), true),
        _summary(DateTime(2026, 2, 3), false),
        _summary(DateTime(2026, 2, 4), true),
        _summary(DateTime(2026, 2, 5), true),
      ];

      final result = calculator.calculate(
        allSummaries: summaries,
        month: DateTime(2026, 2, 1),
        referenceDate: DateTime(2026, 2, 6),
      );

      expect(result.currentStreak, 2);
      expect(result.longestStreak, 2);
      expect(result.completedDaysInMonth, 4);
      expect(result.totalTrackedDaysInMonth, 6);
      expect(result.monthlyCompletionRate.toStringAsFixed(2), '66.67');
    });

    test('computes longest streak across entire range', () {
      final summaries = [
        _summary(DateTime(2026, 1, 1), true),
        _summary(DateTime(2026, 1, 2), true),
        _summary(DateTime(2026, 1, 3), true),
        _summary(DateTime(2026, 1, 4), false),
        _summary(DateTime(2026, 1, 5), true),
        _summary(DateTime(2026, 1, 6), true),
      ];

      final result = calculator.calculate(
        allSummaries: summaries,
        month: DateTime(2026, 1, 1),
        referenceDate: DateTime(2026, 1, 20),
      );

      expect(result.currentStreak, 2);
      expect(result.longestStreak, 3);
    });

    test('uses full month length for past months', () {
      final summaries = [
        _summary(DateTime(2025, 12, 1), true),
        _summary(DateTime(2025, 12, 2), true),
        _summary(DateTime(2025, 12, 3), false),
      ];

      final result = calculator.calculate(
        allSummaries: summaries,
        month: DateTime(2025, 12, 1),
        referenceDate: DateTime(2026, 1, 10),
      );

      expect(result.completedDaysInMonth, 2);
      expect(result.totalTrackedDaysInMonth, 31);
      expect(result.monthlyCompletionRate.toStringAsFixed(2), '6.45');
    });
  });
}
