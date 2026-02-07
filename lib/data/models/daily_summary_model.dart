import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:ipon_tracker/domain/entities/daily_summary.dart';

import 'model_utils.dart';

class DailySummaryModel {
  static DailySummary fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? <String, dynamic>{};
    return DailySummary(
      id: doc.id,
      goalId: (data['goalId'] as String?) ?? '',
      date: parseTimestamp(data['date']),
      dateKey: (data['dateKey'] as String?) ?? '',
      totalSaved: ((data['totalSaved'] as num?) ?? 0).toDouble(),
      dailyGoalAmount: ((data['dailyGoalAmount'] as num?) ?? 0).toDouble(),
      completed: (data['completed'] as bool?) ?? false,
      updatedAt: parseTimestamp(data['updatedAt']),
    );
  }

  static Map<String, dynamic> toMap(DailySummary summary) {
    return {
      'goalId': summary.goalId,
      'date': Timestamp.fromDate(summary.date),
      'dateKey': summary.dateKey,
      'totalSaved': summary.totalSaved,
      'dailyGoalAmount': summary.dailyGoalAmount,
      'completed': summary.completed,
      'updatedAt': Timestamp.fromDate(summary.updatedAt),
    };
  }
}
