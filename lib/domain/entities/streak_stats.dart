class StreakStats {
  const StreakStats({
    required this.currentStreak,
    required this.longestStreak,
    required this.monthlyCompletionRate,
    required this.completedDaysInMonth,
    required this.totalTrackedDaysInMonth,
  });

  final int currentStreak;
  final int longestStreak;
  final double monthlyCompletionRate;
  final int completedDaysInMonth;
  final int totalTrackedDaysInMonth;
}
