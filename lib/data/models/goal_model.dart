import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:ipon_tracker/domain/entities/goal.dart';

import 'model_utils.dart';

class GoalModel {
  static Goal fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? <String, dynamic>{};
    return Goal(
      id: doc.id,
      name: (data['name'] as String?) ?? '',
      dailyGoalAmount: ((data['dailyGoalAmount'] as num?) ?? 0).toDouble(),
      startDate: parseTimestamp(data['startDate']),
      endDate: data['endDate'] != null ? parseTimestamp(data['endDate']) : null,
      active: (data['active'] as bool?) ?? true,
      createdAt: parseTimestamp(data['createdAt']),
    );
  }

  static Map<String, dynamic> toMap(Goal goal) {
    return {
      'name': goal.name,
      'dailyGoalAmount': goal.dailyGoalAmount,
      'startDate': Timestamp.fromDate(goal.startDate),
      'endDate': goal.endDate != null ? Timestamp.fromDate(goal.endDate!) : null,
      'active': goal.active,
      'createdAt': Timestamp.fromDate(goal.createdAt),
    };
  }
}
