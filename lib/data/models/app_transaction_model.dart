import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:ipon_tracker/domain/entities/app_transaction.dart';

import 'model_utils.dart';

class AppTransactionModel {
  static AppTransaction fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? <String, dynamic>{};
    final type = (data['type'] as String?) == 'bulk' ? TransactionType.bulk : TransactionType.singleDay;
    return AppTransaction(
      id: doc.id,
      goalId: (data['goalId'] as String?) ?? '',
      type: type,
      amount: ((data['amount'] as num?) ?? 0).toDouble(),
      date: data['date'] != null ? parseTimestamp(data['date']) : null,
      distributionStartDate:
          data['distributionStartDate'] != null ? parseTimestamp(data['distributionStartDate']) : null,
      contributor: data['contributor'] as String?,
      note: data['note'] as String?,
      createdAt: parseTimestamp(data['createdAt']),
      unallocatedAmount: ((data['unallocatedAmount'] as num?) ?? 0).toDouble(),
    );
  }

  static Map<String, dynamic> toMap(AppTransaction transaction) {
    return {
      'goalId': transaction.goalId,
      'type': transaction.type == TransactionType.bulk ? 'bulk' : 'single',
      'amount': transaction.amount,
      'date': transaction.date != null ? Timestamp.fromDate(transaction.date!) : null,
      'distributionStartDate': transaction.distributionStartDate != null
          ? Timestamp.fromDate(transaction.distributionStartDate!)
          : null,
      'effectiveDate': Timestamp.fromDate(transaction.effectiveDate),
      'contributor': transaction.contributor,
      'note': transaction.note,
      'createdAt': Timestamp.fromDate(transaction.createdAt),
      'unallocatedAmount': transaction.unallocatedAmount,
    };
  }
}
