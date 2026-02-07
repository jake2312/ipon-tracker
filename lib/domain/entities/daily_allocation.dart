class DailyAllocation {
  const DailyAllocation({
    required this.id,
    required this.goalId,
    required this.txId,
    required this.date,
    required this.dateKey,
    required this.amount,
    required this.createdAt,
    this.contributor,
    this.note,
  });

  final String id;
  final String goalId;
  final String txId;
  final DateTime date;
  final String dateKey;
  final double amount;
  final String? contributor;
  final String? note;
  final DateTime createdAt;
}
