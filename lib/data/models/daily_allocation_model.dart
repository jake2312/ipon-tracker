import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:ipon_tracker/domain/entities/daily_allocation.dart';

import 'model_utils.dart';

class DailyAllocationModel {
  static DailyAllocation fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? <String, dynamic>{};
    return DailyAllocation(
      id: doc.id,
      goalId: (data['goalId'] as String?) ?? '',
      txId: (data['txId'] as String?) ?? '',
      date: parseTimestamp(data['date']),
      dateKey: (data['dateKey'] as String?) ?? '',
      amount: ((data['amount'] as num?) ?? 0).toDouble(),
      contributor: data['contributor'] as String?,
      note: data['note'] as String?,
      createdAt: parseTimestamp(data['createdAt']),
    );
  }

  static Map<String, dynamic> toMap(DailyAllocation allocation) {
    return {
      'goalId': allocation.goalId,
      'txId': allocation.txId,
      'date': Timestamp.fromDate(allocation.date),
      'dateKey': allocation.dateKey,
      'amount': allocation.amount,
      'contributor': allocation.contributor,
      'note': allocation.note,
      'createdAt': Timestamp.fromDate(allocation.createdAt),
    };
  }
}
