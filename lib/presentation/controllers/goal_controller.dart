import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ipon_tracker/domain/entities/goal.dart';
import 'package:ipon_tracker/presentation/providers/app_providers.dart';

final goalControllerProvider = StateNotifierProvider<GoalController, AsyncValue<void>>(
  (ref) => GoalController(ref),
);

class GoalController extends StateNotifier<AsyncValue<void>> {
  GoalController(this._ref) : super(const AsyncData(null));

  final Ref _ref;
  final Random _random = Random();

  Future<void> createGoal({
    required String uid,
    required String name,
    required double dailyGoalAmount,
    required DateTime startDate,
    DateTime? endDate,
    bool active = true,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final goal = Goal(
        id: _generateId('goal'),
        name: name.trim(),
        dailyGoalAmount: dailyGoalAmount,
        startDate: startDate,
        endDate: endDate,
        active: active,
        createdAt: DateTime.now(),
      );
      await _ref.read(trackerRepositoryProvider).createGoal(uid, goal);
    });
  }

  Future<void> updateGoal({
    required String uid,
    required Goal goal,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => _ref.read(trackerRepositoryProvider).updateGoal(uid, goal),
    );
  }

  Future<void> deleteGoal({
    required String uid,
    required String goalId,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => _ref.read(trackerRepositoryProvider).deleteGoal(uid, goalId),
    );
  }

  String _generateId(String prefix) {
    final now = DateTime.now().microsecondsSinceEpoch;
    final salt = _random.nextInt(999999).toString().padLeft(6, '0');
    return '${prefix}_$now$salt';
  }
}
