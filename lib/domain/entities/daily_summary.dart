class DailySummary {
  const DailySummary({
    required this.id,
    required this.goalId,
    required this.date,
    required this.dateKey,
    required this.totalSaved,
    required this.dailyGoalAmount,
    required this.completed,
    required this.updatedAt,
  });

  final String id;
  final String goalId;
  final DateTime date;
  final String dateKey;
  final double totalSaved;
  final double dailyGoalAmount;
  final bool completed;
  final DateTime updatedAt;

  DailySummary copyWith({
    String? id,
    String? goalId,
    DateTime? date,
    String? dateKey,
    double? totalSaved,
    double? dailyGoalAmount,
    bool? completed,
    DateTime? updatedAt,
  }) {
    return DailySummary(
      id: id ?? this.id,
      goalId: goalId ?? this.goalId,
      date: date ?? this.date,
      dateKey: dateKey ?? this.dateKey,
      totalSaved: totalSaved ?? this.totalSaved,
      dailyGoalAmount: dailyGoalAmount ?? this.dailyGoalAmount,
      completed: completed ?? this.completed,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
