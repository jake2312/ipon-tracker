import 'package:ipon_tracker/domain/entities/analytics_summary.dart';
import 'package:ipon_tracker/domain/entities/app_transaction.dart';
import 'package:ipon_tracker/domain/entities/daily_allocation.dart';
import 'package:ipon_tracker/domain/entities/daily_summary.dart';
import 'package:ipon_tracker/domain/entities/goal.dart';
import 'package:ipon_tracker/domain/entities/streak_stats.dart';

abstract class TrackerRepository {
  Stream<List<Goal>> watchGoals(String uid);
  Future<void> createGoal(String uid, Goal goal);
  Future<void> updateGoal(String uid, Goal goal);
  Future<void> deleteGoal(String uid, String goalId);
  Future<Goal?> getGoalById(String uid, String goalId);

  Stream<List<AppTransaction>> watchTransactions(
    String uid, {
    String? goalId,
    DateTime? from,
    DateTime? to,
  });
  Future<AppTransaction?> getTransactionById(String uid, String txId);
  Future<void> addTransaction(String uid, AppTransaction transaction);
  Future<void> updateTransaction(String uid, AppTransaction transaction);
  Future<void> deleteTransaction(String uid, String txId);

  Stream<List<DailySummary>> watchDailySummaries(
    String uid, {
    required String goalId,
    required DateTime from,
    required DateTime to,
  });
  Future<List<DailySummary>> getDailySummaries(
    String uid, {
    required String goalId,
    required DateTime from,
    required DateTime to,
  });

  Future<List<DailyAllocation>> getAllocationsForDay(
    String uid, {
    required String goalId,
    required DateTime date,
  });

  Future<StreakStats> getStreakStats(
    String uid, {
    required String goalId,
    required DateTime month,
  });

  Future<AnalyticsSummary> getAnalyticsSummary(
    String uid, {
    required String goalId,
    required DateTime from,
    required DateTime to,
  });

  Stream<List<String>> watchContributors(String uid);
  Future<void> addContributor(String uid, String name);
  Future<void> deleteContributor(String uid, String name);
}
