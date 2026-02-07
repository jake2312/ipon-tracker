class Goal {
  const Goal({
    required this.id,
    required this.name,
    required this.dailyGoalAmount,
    required this.startDate,
    required this.createdAt,
    this.endDate,
    this.active = true,
  });

  final String id;
  final String name;
  final double dailyGoalAmount;
  final DateTime startDate;
  final DateTime? endDate;
  final bool active;
  final DateTime createdAt;

  Goal copyWith({
    String? id,
    String? name,
    double? dailyGoalAmount,
    DateTime? startDate,
    DateTime? endDate,
    bool? active,
    DateTime? createdAt,
    bool clearEndDate = false,
  }) {
    return Goal(
      id: id ?? this.id,
      name: name ?? this.name,
      dailyGoalAmount: dailyGoalAmount ?? this.dailyGoalAmount,
      startDate: startDate ?? this.startDate,
      endDate: clearEndDate ? null : (endDate ?? this.endDate),
      active: active ?? this.active,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
