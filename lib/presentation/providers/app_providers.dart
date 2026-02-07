import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:collection/collection.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ipon_tracker/core/utils/date_utils.dart';
import 'package:ipon_tracker/data/datasources/firebase_auth_datasource.dart';
import 'package:ipon_tracker/data/datasources/firestore_tracker_datasource.dart';
import 'package:ipon_tracker/data/repositories/firebase_auth_repository.dart';
import 'package:ipon_tracker/data/repositories/firestore_tracker_repository.dart';
import 'package:ipon_tracker/domain/entities/analytics_summary.dart';
import 'package:ipon_tracker/domain/entities/app_transaction.dart';
import 'package:ipon_tracker/domain/entities/app_user.dart';
import 'package:ipon_tracker/domain/entities/daily_allocation.dart';
import 'package:ipon_tracker/domain/entities/daily_summary.dart';
import 'package:ipon_tracker/domain/entities/goal.dart';
import 'package:ipon_tracker/domain/entities/streak_stats.dart';
import 'package:ipon_tracker/domain/repositories/auth_repository.dart';
import 'package:ipon_tracker/domain/repositories/tracker_repository.dart';
import 'package:ipon_tracker/domain/services/bulk_allocator.dart';
import 'package:ipon_tracker/domain/services/streak_calculator.dart';
import 'package:ipon_tracker/domain/usecases/add_transaction_usecase.dart';
import 'package:ipon_tracker/domain/usecases/delete_transaction_usecase.dart';
import 'package:ipon_tracker/domain/usecases/get_streak_stats_usecase.dart';
import 'package:ipon_tracker/domain/usecases/update_transaction_usecase.dart';

final firebaseAuthProvider = Provider<FirebaseAuth>((ref) => FirebaseAuth.instance);
final firebaseFirestoreProvider = Provider<FirebaseFirestore>((ref) => FirebaseFirestore.instance);

final authDataSourceProvider = Provider<FirebaseAuthDataSource>(
  (ref) => FirebaseAuthDataSource(ref.watch(firebaseAuthProvider)),
);
final trackerDataSourceProvider = Provider<FirestoreTrackerDataSource>(
  (ref) => FirestoreTrackerDataSource(ref.watch(firebaseFirestoreProvider)),
);

final bulkAllocatorProvider = Provider<BulkAllocator>((ref) => const BulkAllocator());
final streakCalculatorProvider = Provider<StreakCalculator>((ref) => const StreakCalculator());

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => FirebaseAuthRepository(ref.watch(authDataSourceProvider)),
);

final trackerRepositoryProvider = Provider<TrackerRepository>(
  (ref) => FirestoreTrackerRepository(
    dataSource: ref.watch(trackerDataSourceProvider),
    bulkAllocator: ref.watch(bulkAllocatorProvider),
    streakCalculator: ref.watch(streakCalculatorProvider),
  ),
);

final addTransactionUseCaseProvider = Provider<AddTransactionUseCase>(
  (ref) => AddTransactionUseCase(ref.watch(trackerRepositoryProvider)),
);
final updateTransactionUseCaseProvider = Provider<UpdateTransactionUseCase>(
  (ref) => UpdateTransactionUseCase(ref.watch(trackerRepositoryProvider)),
);
final deleteTransactionUseCaseProvider = Provider<DeleteTransactionUseCase>(
  (ref) => DeleteTransactionUseCase(ref.watch(trackerRepositoryProvider)),
);
final getStreakStatsUseCaseProvider = Provider<GetStreakStatsUseCase>(
  (ref) => GetStreakStatsUseCase(ref.watch(trackerRepositoryProvider)),
);

final authStateProvider = StreamProvider<AppUser?>(
  (ref) => ref.watch(authRepositoryProvider).authStateChanges(),
);

final currentUserProvider = Provider<AppUser?>(
  (ref) => ref.watch(authStateProvider).valueOrNull,
);

final selectedGoalIdProvider = StateProvider<String?>((ref) => null);

final goalsStreamProvider = StreamProvider<List<Goal>>((ref) {
  final user = ref.watch(currentUserProvider);
  if (user == null) {
    return Stream.value(const <Goal>[]);
  }
  return ref.watch(trackerRepositoryProvider).watchGoals(user.uid);
});

final activeGoalProvider = Provider<Goal?>((ref) {
  final goals = ref.watch(goalsStreamProvider).valueOrNull ?? const <Goal>[];
  if (goals.isEmpty) {
    return null;
  }
  final selectedGoalId = ref.watch(selectedGoalIdProvider);
  final selectedGoal = goals.where((goal) => goal.id == selectedGoalId).firstOrNull;
  if (selectedGoal != null) {
    return selectedGoal;
  }
  return goals.firstWhere((goal) => goal.active, orElse: () => goals.first);
});

class SummaryQuery {
  const SummaryQuery({
    required this.goalId,
    required this.from,
    required this.to,
  });

  final String goalId;
  final DateTime from;
  final DateTime to;

  @override
  bool operator ==(Object other) {
    return other is SummaryQuery &&
        other.goalId == goalId &&
        normalizeDate(other.from) == normalizeDate(from) &&
        normalizeDate(other.to) == normalizeDate(to);
  }

  @override
  int get hashCode => Object.hash(
        goalId,
        normalizeDate(from),
        normalizeDate(to),
      );
}

class TransactionsQuery {
  const TransactionsQuery({
    this.goalId,
    this.from,
    this.to,
  });

  final String? goalId;
  final DateTime? from;
  final DateTime? to;

  @override
  bool operator ==(Object other) {
    return other is TransactionsQuery &&
        other.goalId == goalId &&
        normalizeDate(other.from ?? DateTime(1970)) == normalizeDate(from ?? DateTime(1970)) &&
        normalizeDate(other.to ?? DateTime(1970)) == normalizeDate(to ?? DateTime(1970));
  }

  @override
  int get hashCode => Object.hash(
        goalId,
        normalizeDate(from ?? DateTime(1970)),
        normalizeDate(to ?? DateTime(1970)),
      );
}

class DayAllocationsQuery {
  const DayAllocationsQuery({
    required this.goalId,
    required this.date,
  });

  final String goalId;
  final DateTime date;

  @override
  bool operator ==(Object other) {
    return other is DayAllocationsQuery &&
        other.goalId == goalId &&
        normalizeDate(other.date) == normalizeDate(date);
  }

  @override
  int get hashCode => Object.hash(goalId, normalizeDate(date));
}

class StreakQuery {
  const StreakQuery({
    required this.goalId,
    required this.month,
  });

  final String goalId;
  final DateTime month;

  @override
  bool operator ==(Object other) {
    return other is StreakQuery &&
        other.goalId == goalId &&
        other.month.year == month.year &&
        other.month.month == month.month;
  }

  @override
  int get hashCode => Object.hash(goalId, month.year, month.month);
}

class AnalyticsQuery {
  const AnalyticsQuery({
    required this.goalId,
    required this.from,
    required this.to,
  });

  final String goalId;
  final DateTime from;
  final DateTime to;

  @override
  bool operator ==(Object other) {
    return other is AnalyticsQuery &&
        other.goalId == goalId &&
        normalizeDate(other.from) == normalizeDate(from) &&
        normalizeDate(other.to) == normalizeDate(to);
  }

  @override
  int get hashCode => Object.hash(goalId, normalizeDate(from), normalizeDate(to));
}

final dailySummariesProvider = StreamProvider.family<List<DailySummary>, SummaryQuery>((ref, query) {
  final user = ref.watch(currentUserProvider);
  if (user == null) {
    return Stream.value(const <DailySummary>[]);
  }
  return ref.watch(trackerRepositoryProvider).watchDailySummaries(
        user.uid,
        goalId: query.goalId,
        from: query.from,
        to: query.to,
      );
});

final transactionsStreamProvider = StreamProvider.family<List<AppTransaction>, TransactionsQuery>((ref, query) {
  final user = ref.watch(currentUserProvider);
  if (user == null) {
    return Stream.value(const <AppTransaction>[]);
  }
  return ref.watch(trackerRepositoryProvider).watchTransactions(
        user.uid,
        goalId: query.goalId,
        from: query.from,
        to: query.to,
      );
});

final dayAllocationsProvider = FutureProvider.family<List<DailyAllocation>, DayAllocationsQuery>((ref, query) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) {
    return const <DailyAllocation>[];
  }
  return ref.watch(trackerRepositoryProvider).getAllocationsForDay(
        user.uid,
        goalId: query.goalId,
        date: query.date,
      );
});

final streakStatsProvider = FutureProvider.family<StreakStats, StreakQuery>((ref, query) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) {
    return const StreakStats(
      currentStreak: 0,
      longestStreak: 0,
      monthlyCompletionRate: 0,
      completedDaysInMonth: 0,
      totalTrackedDaysInMonth: 0,
    );
  }
  return ref.watch(getStreakStatsUseCaseProvider)(user.uid, goalId: query.goalId, month: query.month);
});

final analyticsSummaryProvider = FutureProvider.family<AnalyticsSummary, AnalyticsQuery>((ref, query) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) {
    return const AnalyticsSummary(
      dailyTrend: [],
      weeklyTotals: [],
      contributionBreakdown: [],
    );
  }
  return ref.watch(trackerRepositoryProvider).getAnalyticsSummary(
        user.uid,
        goalId: query.goalId,
        from: query.from,
        to: query.to,
      );
});

final contributorsStreamProvider = StreamProvider<List<String>>((ref) {
  final user = ref.watch(currentUserProvider);
  if (user == null) {
    return Stream.value(const <String>[]);
  }
  return ref.watch(trackerRepositoryProvider).watchContributors(user.uid);
});
