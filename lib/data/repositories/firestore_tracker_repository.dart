import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:collection/collection.dart';
import 'package:ipon_tracker/core/utils/date_utils.dart';
import 'package:ipon_tracker/data/datasources/firestore_tracker_datasource.dart';
import 'package:ipon_tracker/data/models/app_transaction_model.dart';
import 'package:ipon_tracker/data/models/daily_allocation_model.dart';
import 'package:ipon_tracker/data/models/daily_summary_model.dart';
import 'package:ipon_tracker/data/models/goal_model.dart';
import 'package:ipon_tracker/domain/entities/analytics_summary.dart';
import 'package:ipon_tracker/domain/entities/app_transaction.dart';
import 'package:ipon_tracker/domain/entities/daily_allocation.dart';
import 'package:ipon_tracker/domain/entities/daily_summary.dart';
import 'package:ipon_tracker/domain/entities/goal.dart';
import 'package:ipon_tracker/domain/entities/streak_stats.dart';
import 'package:ipon_tracker/domain/repositories/tracker_repository.dart';
import 'package:ipon_tracker/domain/services/bulk_allocator.dart';
import 'package:ipon_tracker/domain/services/streak_calculator.dart';

class FirestoreTrackerRepository implements TrackerRepository {
  FirestoreTrackerRepository({
    required FirestoreTrackerDataSource dataSource,
    required BulkAllocator bulkAllocator,
    required StreakCalculator streakCalculator,
  })  : _dataSource = dataSource,
        _bulkAllocator = bulkAllocator,
        _streakCalculator = streakCalculator;

  final FirestoreTrackerDataSource _dataSource;
  final BulkAllocator _bulkAllocator;
  final StreakCalculator _streakCalculator;

  @override
  Stream<List<Goal>> watchGoals(String uid) {
    return _dataSource.goals(uid).orderBy('createdAt', descending: true).snapshots().map(
          (snapshot) => snapshot.docs.map(GoalModel.fromDoc).toList(),
        );
  }

  @override
  Future<void> createGoal(String uid, Goal goal) async {
    await _ensureUserDoc(uid);
    await _dataSource.goals(uid).doc(goal.id).set(GoalModel.toMap(goal));
  }

  @override
  Future<void> updateGoal(String uid, Goal goal) async {
    await _dataSource.goals(uid).doc(goal.id).update(GoalModel.toMap(goal));
  }

  @override
  Future<void> deleteGoal(String uid, String goalId) async {
    await _dataSource.goals(uid).doc(goalId).delete();
  }

  @override
  Future<Goal?> getGoalById(String uid, String goalId) async {
    final snapshot = await _dataSource.goals(uid).doc(goalId).get();
    if (!snapshot.exists) {
      return null;
    }
    return GoalModel.fromDoc(snapshot);
  }

  @override
  Stream<List<AppTransaction>> watchTransactions(
    String uid, {
    String? goalId,
    DateTime? from,
    DateTime? to,
  }) {
    Query<Map<String, dynamic>> query = _dataSource.transactions(uid);
    if (goalId != null && goalId.isNotEmpty) {
      query = query.where('goalId', isEqualTo: goalId);
    }
    if (from != null) {
      query = query.where(
        'effectiveDate',
        isGreaterThanOrEqualTo: Timestamp.fromDate(normalizeDate(from)),
      );
    }
    if (to != null) {
      query = query.where(
        'effectiveDate',
        isLessThan: Timestamp.fromDate(normalizeDate(to).add(const Duration(days: 1))),
      );
    }
    query = query.orderBy('effectiveDate', descending: true);
    return query.snapshots().map(
          (snapshot) => snapshot.docs.map(AppTransactionModel.fromDoc).toList(),
        );
  }

  @override
  Future<AppTransaction?> getTransactionById(String uid, String txId) async {
    final snapshot = await _dataSource.transactions(uid).doc(txId).get();
    if (!snapshot.exists) {
      return null;
    }
    return AppTransactionModel.fromDoc(snapshot);
  }

  @override
  Future<void> addTransaction(String uid, AppTransaction transaction) async {
    await _ensureUserDoc(uid);
    final txId = transaction.id.isEmpty ? _dataSource.transactions(uid).doc().id : transaction.id;
    final goal = await getGoalById(uid, transaction.goalId);
    if (goal == null) {
      throw StateError('Goal not found for transaction.');
    }
    final normalizedTransaction = transaction.copyWith(
      id: txId,
      createdAt: transaction.createdAt,
    );

    if (normalizedTransaction.type == TransactionType.singleDay) {
      await _applySingleTransaction(uid, goal, normalizedTransaction);
    } else {
      await _applyBulkTransaction(uid, goal, normalizedTransaction);
    }
    final contributor = normalizedTransaction.contributor?.trim();
    if (contributor != null && contributor.isNotEmpty) {
      await addContributor(uid, contributor);
    }
  }

  @override
  Future<void> updateTransaction(String uid, AppTransaction transaction) async {
    final current = await getTransactionById(uid, transaction.id);
    if (current == null) {
      throw StateError('Transaction not found.');
    }
    final currentGoal = await getGoalById(uid, current.goalId);
    await _removeAllocationsByTx(
      uid,
      current,
      currentGoal?.dailyGoalAmount ?? 0,
      deleteTransactionDoc: false,
    );

    final updatedTransaction = transaction.copyWith(
      id: current.id,
      createdAt: current.createdAt,
    );
    final updatedGoal = await getGoalById(uid, updatedTransaction.goalId);
    if (updatedGoal == null) {
      throw StateError('Goal not found for updated transaction.');
    }
    if (updatedTransaction.type == TransactionType.singleDay) {
      await _applySingleTransaction(uid, updatedGoal, updatedTransaction);
    } else {
      await _applyBulkTransaction(uid, updatedGoal, updatedTransaction);
    }
    final contributor = updatedTransaction.contributor?.trim();
    if (contributor != null && contributor.isNotEmpty) {
      await addContributor(uid, contributor);
    }
  }

  @override
  Future<void> deleteTransaction(String uid, String txId) async {
    final transaction = await getTransactionById(uid, txId);
    if (transaction == null) {
      return;
    }
    final goal = await getGoalById(uid, transaction.goalId);
    await _removeAllocationsByTx(
      uid,
      transaction,
      goal?.dailyGoalAmount ?? 0,
      deleteTransactionDoc: true,
    );
  }

  @override
  Stream<List<DailySummary>> watchDailySummaries(
    String uid, {
    required String goalId,
    required DateTime from,
    required DateTime to,
  }) {
    return _dataSource
        .dailySummaries(uid)
        .where('goalId', isEqualTo: goalId)
        .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(normalizeDate(from)))
        .where('date', isLessThan: Timestamp.fromDate(normalizeDate(to).add(const Duration(days: 1))))
        .orderBy('date')
        .snapshots()
        .map((snapshot) => snapshot.docs.map(DailySummaryModel.fromDoc).toList());
  }

  @override
  Future<List<DailySummary>> getDailySummaries(
    String uid, {
    required String goalId,
    required DateTime from,
    required DateTime to,
  }) async {
    final snapshot = await _dataSource
        .dailySummaries(uid)
        .where('goalId', isEqualTo: goalId)
        .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(normalizeDate(from)))
        .where('date', isLessThan: Timestamp.fromDate(normalizeDate(to).add(const Duration(days: 1))))
        .orderBy('date')
        .get();
    return snapshot.docs.map(DailySummaryModel.fromDoc).toList();
  }

  @override
  Future<List<DailyAllocation>> getAllocationsForDay(
    String uid, {
    required String goalId,
    required DateTime date,
  }) async {
    final key = dateToKey(date);
    final snapshot = await _dataSource
        .dailyAllocations(uid)
        .where('goalId', isEqualTo: goalId)
        .where('dateKey', isEqualTo: key)
        .orderBy('createdAt')
        .get();
    return snapshot.docs.map(DailyAllocationModel.fromDoc).toList();
  }

  @override
  Future<StreakStats> getStreakStats(
    String uid, {
    required String goalId,
    required DateTime month,
  }) async {
    final goal = await getGoalById(uid, goalId);
    if (goal == null) {
      return const StreakStats(
        currentStreak: 0,
        longestStreak: 0,
        monthlyCompletionRate: 0,
        completedDaysInMonth: 0,
        totalTrackedDaysInMonth: 0,
      );
    }
    final end = goal.endDate != null && goal.endDate!.isBefore(DateTime.now()) ? goal.endDate! : DateTime.now();
    final summaries = await getDailySummaries(
      uid,
      goalId: goalId,
      from: goal.startDate,
      to: end,
    );
    return _streakCalculator.calculate(
      allSummaries: summaries,
      month: month,
    );
  }

  @override
  Future<AnalyticsSummary> getAnalyticsSummary(
    String uid, {
    required String goalId,
    required DateTime from,
    required DateTime to,
  }) async {
    final summaries = await getDailySummaries(uid, goalId: goalId, from: from, to: to);
    final sorted = [...summaries]..sort((a, b) => a.date.compareTo(b.date));
    final dailyTrend = sorted.map((summary) => DailyPoint(date: summary.date, amount: summary.totalSaved)).toList();

    final weekTotals = <String, double>{};
    for (final summary in sorted) {
      final label = '${summary.date.year}-W${weekNumber(summary.date).toString().padLeft(2, '0')}';
      weekTotals[label] = (weekTotals[label] ?? 0) + summary.totalSaved;
    }
    final weeklyTotals =
        weekTotals.entries.map((entry) => WeeklyTotal(weekLabel: entry.key, total: entry.value)).toList();

    final allocationsSnapshot = await _dataSource
        .dailyAllocations(uid)
        .where('goalId', isEqualTo: goalId)
        .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(normalizeDate(from)))
        .where('date', isLessThan: Timestamp.fromDate(normalizeDate(to).add(const Duration(days: 1))))
        .get();
    final byContributor = <String, double>{};
    for (final doc in allocationsSnapshot.docs) {
      final allocation = DailyAllocationModel.fromDoc(doc);
      final name = (allocation.contributor == null || allocation.contributor!.trim().isEmpty)
          ? 'Unknown'
          : allocation.contributor!.trim();
      byContributor[name] = (byContributor[name] ?? 0) + allocation.amount;
    }
    final contributionBreakdown = byContributor.entries
        .map((entry) => ContributorSlice(contributor: entry.key, amount: entry.value))
        .sortedBy<num>((entry) => -entry.amount)
        .toList();

    return AnalyticsSummary(
      dailyTrend: dailyTrend,
      weeklyTotals: weeklyTotals,
      contributionBreakdown: contributionBreakdown,
    );
  }

  @override
  Stream<List<String>> watchContributors(String uid) {
    return _dataSource
        .contributors(uid)
        .orderBy('name')
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => (doc.data()['name'] as String?) ?? doc.id).toList());
  }

  @override
  Future<void> addContributor(String uid, String name) async {
    final normalized = name.trim();
    if (normalized.isEmpty) {
      return;
    }
    final id = _normalizeContributorId(normalized);
    await _dataSource.contributors(uid).doc(id).set(
      {
        'name': normalized,
        'createdAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }

  @override
  Future<void> deleteContributor(String uid, String name) async {
    final id = _normalizeContributorId(name);
    await _dataSource.contributors(uid).doc(id).delete();
  }

  Future<void> _applySingleTransaction(
    String uid,
    Goal goal,
    AppTransaction transaction,
  ) async {
    final txRef = _dataSource.transactions(uid).doc(transaction.id);
    final effectiveDate = normalizeDate(transaction.date ?? DateTime.now());
    final key = dateToKey(effectiveDate);
    final allocationRef = _dataSource.dailyAllocations(uid).doc('${transaction.id}|$key');
    final summaryRef = _dataSource.dailySummaries(uid).doc(_summaryDocId(goal.id, key));

    final normalizedTx = transaction.copyWith(
      date: effectiveDate,
      distributionStartDate: null,
      unallocatedAmount: 0,
    );
    final allocation = DailyAllocation(
      id: allocationRef.id,
      goalId: goal.id,
      txId: transaction.id,
      date: effectiveDate,
      dateKey: key,
      amount: transaction.amount,
      contributor: transaction.contributor,
      note: transaction.note,
      createdAt: DateTime.now(),
    );

    await _dataSource.firestore.runTransaction((txn) async {
      final summarySnapshot = await txn.get(summaryRef);
      final summaryData = summarySnapshot.data();
      final currentTotal = ((summaryData?['totalSaved'] as num?) ?? 0).toDouble();
      final newTotal = max(0, currentTotal + transaction.amount);
      txn.set(txRef, AppTransactionModel.toMap(normalizedTx));
      txn.set(allocationRef, DailyAllocationModel.toMap(allocation));
      txn.set(
        summaryRef,
        {
          'goalId': goal.id,
          'date': Timestamp.fromDate(effectiveDate),
          'dateKey': key,
          'totalSaved': newTotal,
          'dailyGoalAmount': goal.dailyGoalAmount,
          'completed': newTotal >= goal.dailyGoalAmount,
          'updatedAt': Timestamp.now(),
        },
        SetOptions(merge: true),
      );
    });
  }

  Future<void> _applyBulkTransaction(
    String uid,
    Goal goal,
    AppTransaction transaction,
  ) async {
    final startDate = normalizeDate(transaction.distributionStartDate ?? DateTime.now());
    final estimatedDays =
        goal.dailyGoalAmount <= 0 ? 1 : (transaction.amount / goal.dailyGoalAmount).ceil() + 120;
    final fallbackHorizon = startDate.add(Duration(days: max(120, estimatedDays)));
    final endDate = goal.endDate != null ? normalizeDate(goal.endDate!) : null;
    final horizon = endDate ?? fallbackHorizon;

    final snapshot = await _dataSource
        .dailySummaries(uid)
        .where('goalId', isEqualTo: goal.id)
        .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(startDate))
        .where('date', isLessThanOrEqualTo: Timestamp.fromDate(horizon))
        .orderBy('date')
        .get();
    final existingTotals = <String, double>{
      for (final doc in snapshot.docs)
        if ((doc.data()['dateKey'] as String?)?.isNotEmpty ?? false)
          (doc.data()['dateKey'] as String): ((doc.data()['totalSaved'] as num?) ?? 0).toDouble(),
    };

    final result = _bulkAllocator.allocate(
      BulkAllocationInput(
        amount: transaction.amount,
        dailyGoalAmount: goal.dailyGoalAmount,
        startDate: startDate,
        endDate: endDate,
        existingTotalsByDateKey: existingTotals,
      ),
    );

    final normalizedTx = transaction.copyWith(
      distributionStartDate: startDate,
      date: null,
      unallocatedAmount: result.unallocatedAmount,
    );

    final batch = _dataSource.firestore.batch();
    final txRef = _dataSource.transactions(uid).doc(transaction.id);
    batch.set(txRef, AppTransactionModel.toMap(normalizedTx));

    final affectedDateKeys = <String>{};
    // Persist every planned day allocation so reloads remain idempotent.
    for (final planned in result.allocations) {
      final key = dateToKey(planned.date);
      affectedDateKeys.add(key);
      final allocationRef = _dataSource.dailyAllocations(uid).doc('${transaction.id}|$key');
      final summaryRef = _dataSource.dailySummaries(uid).doc(_summaryDocId(goal.id, key));
      final allocation = DailyAllocation(
        id: allocationRef.id,
        goalId: goal.id,
        txId: transaction.id,
        date: planned.date,
        dateKey: key,
        amount: planned.amount,
        contributor: transaction.contributor,
        note: transaction.note,
        createdAt: DateTime.now(),
      );
      batch.set(allocationRef, DailyAllocationModel.toMap(allocation));
      batch.set(
        summaryRef,
        {
          'goalId': goal.id,
          'date': Timestamp.fromDate(planned.date),
          'dateKey': key,
          'dailyGoalAmount': goal.dailyGoalAmount,
          'totalSaved': FieldValue.increment(planned.amount),
          'completed': false,
          'updatedAt': Timestamp.now(),
        },
        SetOptions(merge: true),
      );
    }

    await batch.commit();
    await _recalculateSummaries(
      uid,
      goalId: goal.id,
      dateKeys: affectedDateKeys,
      fallbackDailyGoalAmount: goal.dailyGoalAmount,
    );
  }

  Future<void> _removeAllocationsByTx(
    String uid,
    AppTransaction transaction,
    double fallbackDailyGoalAmount, {
    required bool deleteTransactionDoc,
  }) async {
    final allocationsSnapshot =
        await _dataSource.dailyAllocations(uid).where('txId', isEqualTo: transaction.id).get();
    final affectedDateKeys = <String>{};
    final batch = _dataSource.firestore.batch();
    var hasWrites = false;

    for (final doc in allocationsSnapshot.docs) {
      final allocation = DailyAllocationModel.fromDoc(doc);
      affectedDateKeys.add(allocation.dateKey);
      batch.delete(doc.reference);
      hasWrites = true;
      final summaryRef = _dataSource.dailySummaries(uid).doc(_summaryDocId(transaction.goalId, allocation.dateKey));
      batch.set(
        summaryRef,
        {
          'goalId': transaction.goalId,
          'date': Timestamp.fromDate(allocation.date),
          'dateKey': allocation.dateKey,
          'dailyGoalAmount': fallbackDailyGoalAmount,
          'totalSaved': FieldValue.increment(-allocation.amount),
          'updatedAt': Timestamp.now(),
        },
        SetOptions(merge: true),
      );
      hasWrites = true;
    }

    if (deleteTransactionDoc) {
      batch.delete(_dataSource.transactions(uid).doc(transaction.id));
      hasWrites = true;
    }

    if (hasWrites) {
      await batch.commit();
    }
    if (affectedDateKeys.isNotEmpty) {
      // Rebuild affected day totals from source allocations to avoid drift.
      await _recalculateSummaries(
        uid,
        goalId: transaction.goalId,
        dateKeys: affectedDateKeys,
        fallbackDailyGoalAmount: fallbackDailyGoalAmount,
      );
    }
  }

  Future<void> _recalculateSummaries(
    String uid, {
    required String goalId,
    required Set<String> dateKeys,
    required double fallbackDailyGoalAmount,
  }) async {
    if (dateKeys.isEmpty) {
      return;
    }

    final batch = _dataSource.firestore.batch();
    var hasWrites = false;
    for (final key in dateKeys) {
      final allocationsSnapshot = await _dataSource
          .dailyAllocations(uid)
          .where('goalId', isEqualTo: goalId)
          .where('dateKey', isEqualTo: key)
          .get();
      final total = allocationsSnapshot.docs.fold<double>(
        0,
        (sum, doc) => sum + (((doc.data()['amount'] as num?) ?? 0).toDouble()),
      );
      final summaryRef = _dataSource.dailySummaries(uid).doc(_summaryDocId(goalId, key));
      if (total <= 0) {
        batch.delete(summaryRef);
        hasWrites = true;
        continue;
      }
      final existingSummary = await summaryRef.get();
      final existingGoal = ((existingSummary.data()?['dailyGoalAmount'] as num?) ?? fallbackDailyGoalAmount)
          .toDouble();
      batch.set(
        summaryRef,
        {
          'goalId': goalId,
          'date': Timestamp.fromDate(keyToDate(key)),
          'dateKey': key,
          'dailyGoalAmount': existingGoal,
          'totalSaved': total,
          'completed': total >= existingGoal,
          'updatedAt': Timestamp.now(),
        },
        SetOptions(merge: true),
      );
      hasWrites = true;
    }
    if (hasWrites) {
      await batch.commit();
    }
  }

  Future<void> _ensureUserDoc(String uid) async {
    await _dataSource.userDoc(uid).set(
      {
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }

  String _summaryDocId(String goalId, String dateKey) => '$goalId|$dateKey';

  String _normalizeContributorId(String input) {
    final normalized = input.trim().toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_');
    return normalized.isEmpty ? 'unknown' : normalized;
  }
}
