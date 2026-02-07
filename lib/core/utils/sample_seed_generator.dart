import 'dart:math';

import 'package:ipon_tracker/domain/entities/app_transaction.dart';
import 'package:ipon_tracker/domain/entities/goal.dart';
import 'package:ipon_tracker/domain/repositories/tracker_repository.dart';

class SampleSeedGenerator {
  SampleSeedGenerator(this._repository);

  final TrackerRepository _repository;
  final Random _random = Random();

  Future<void> seed(String uid) async {
    final goal = Goal(
      id: _id('goal'),
      name: 'Emergency Fund',
      dailyGoalAmount: 80,
      startDate: DateTime.now().subtract(const Duration(days: 30)),
      createdAt: DateTime.now(),
      active: true,
    );
    await _repository.createGoal(uid, goal);

    for (var i = 0; i < 12; i++) {
      final amount = 40 + _random.nextInt(120).toDouble();
      await _repository.addTransaction(
        uid,
        AppTransaction(
          id: _id('tx'),
          goalId: goal.id,
          type: i % 3 == 0 ? TransactionType.bulk : TransactionType.singleDay,
          amount: amount,
          date: DateTime.now().subtract(Duration(days: i)),
          distributionStartDate: DateTime.now().subtract(Duration(days: i)),
          contributor: i % 2 == 0 ? 'Me' : 'Mom',
          note: 'Seed transaction $i',
          createdAt: DateTime.now(),
        ),
      );
    }
  }

  String _id(String prefix) {
    return '${prefix}_${DateTime.now().microsecondsSinceEpoch}_${_random.nextInt(9999)}';
  }
}
