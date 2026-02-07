enum TransactionType {
  singleDay,
  bulk,
}

class AppTransaction {
  const AppTransaction({
    required this.id,
    required this.goalId,
    required this.type,
    required this.amount,
    required this.createdAt,
    this.date,
    this.distributionStartDate,
    this.contributor,
    this.note,
    this.unallocatedAmount = 0,
  });

  final String id;
  final String goalId;
  final TransactionType type;
  final double amount;
  final DateTime? date;
  final DateTime? distributionStartDate;
  final String? contributor;
  final String? note;
  final DateTime createdAt;
  final double unallocatedAmount;

  DateTime get effectiveDate =>
      type == TransactionType.singleDay ? (date ?? createdAt) : (distributionStartDate ?? createdAt);

  AppTransaction copyWith({
    String? id,
    String? goalId,
    TransactionType? type,
    double? amount,
    DateTime? date,
    DateTime? distributionStartDate,
    String? contributor,
    String? note,
    DateTime? createdAt,
    double? unallocatedAmount,
    bool clearContributor = false,
    bool clearNote = false,
  }) {
    return AppTransaction(
      id: id ?? this.id,
      goalId: goalId ?? this.goalId,
      type: type ?? this.type,
      amount: amount ?? this.amount,
      date: date ?? this.date,
      distributionStartDate: distributionStartDate ?? this.distributionStartDate,
      contributor: clearContributor ? null : (contributor ?? this.contributor),
      note: clearNote ? null : (note ?? this.note),
      createdAt: createdAt ?? this.createdAt,
      unallocatedAmount: unallocatedAmount ?? this.unallocatedAmount,
    );
  }
}
