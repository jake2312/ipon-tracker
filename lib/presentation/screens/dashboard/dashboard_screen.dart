import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ipon_tracker/core/utils/date_utils.dart';
import 'package:ipon_tracker/presentation/providers/app_providers.dart';
import 'package:ipon_tracker/presentation/widgets/async_views.dart';
import 'package:ipon_tracker/presentation/widgets/primary_scaffold.dart';
import 'package:ipon_tracker/presentation/widgets/stat_card.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final goalsAsync = ref.watch(goalsStreamProvider);
    final activeGoal = ref.watch(activeGoalProvider);

    return PrimaryScaffold(
      title: 'Ipon Tracker',
      currentIndex: 0,
      floatingActionButton: activeGoal == null
          ? null
          : FloatingActionButton.extended(
              onPressed: () => context.push('/add-deposit?goalId=${activeGoal.id}'),
              icon: const Icon(Icons.add),
              label: const Text('Add Deposit'),
            ),
      body: goalsAsync.when(
        loading: () => const LoadingView(),
        error: (error, _) => ErrorView(message: error.toString()),
        data: (goals) {
          if (user == null) {
            return const ErrorView(message: 'Please sign in.');
          }
          if (goals.isEmpty || activeGoal == null) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('No goals created yet.'),
                  const SizedBox(height: 8),
                  FilledButton(
                    onPressed: () => context.push('/goals'),
                    child: const Text('Create Goal'),
                  ),
                ],
              ),
            );
          }

          final selectedGoalIdFromState = ref.watch(selectedGoalIdProvider);
          final selectedGoalId = goals.any((goal) => goal.id == selectedGoalIdFromState)
              ? selectedGoalIdFromState!
              : activeGoal.id;
          final today = normalizeDate(DateTime.now());
          final todaySummaryAsync = ref.watch(
            dailySummariesProvider(
              SummaryQuery(goalId: activeGoal.id, from: today, to: today),
            ),
          );
          final streakStatsAsync = ref.watch(
            streakStatsProvider(
              StreakQuery(goalId: activeGoal.id, month: today),
            ),
          );
          final txAsync = ref.watch(
            transactionsStreamProvider(
              TransactionsQuery(
                goalId: activeGoal.id,
                from: today.subtract(const Duration(days: 365)),
                to: today.add(const Duration(days: 365)),
              ),
            ),
          );

          final todaySaved = todaySummaryAsync.valueOrNull?.firstOrNull?.totalSaved ?? 0.0;
          final completedToday = todaySaved >= activeGoal.dailyGoalAmount;
          final unallocatedTotal = txAsync.valueOrNull
                  ?.where((tx) => tx.unallocatedAmount > 0)
                  .fold<double>(0, (sum, tx) => sum + tx.unallocatedAmount) ??
              0;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              DropdownButtonFormField<String>(
                value: selectedGoalId,
                items: goals
                    .map(
                      (goal) => DropdownMenuItem<String>(
                        value: goal.id,
                        child: Text(goal.name),
                      ),
                    )
                    .toList(),
                onChanged: (value) => ref.read(selectedGoalIdProvider.notifier).state = value,
                decoration: const InputDecoration(labelText: 'Selected Goal'),
              ),
              const SizedBox(height: 14),
              Card(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Today: ${todaySaved.toStringAsFixed(2)} / ${activeGoal.dailyGoalAmount.toStringAsFixed(2)}',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      LinearProgressIndicator(
                        value: activeGoal.dailyGoalAmount <= 0
                            ? 1
                            : (todaySaved / activeGoal.dailyGoalAmount).clamp(0, 1),
                        minHeight: 10,
                        borderRadius: BorderRadius.circular(999),
                        color: completedToday ? Colors.blue : Theme.of(context).colorScheme.primary,
                        backgroundColor: Colors.grey.shade300,
                      ),
                      const SizedBox(height: 8),
                      Text(completedToday ? 'Goal completed for today' : 'Keep saving to complete today'),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              streakStatsAsync.when(
                data: (stats) => GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: 2,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 1.35,
                  children: [
                    StatCard(
                      title: 'Current Streak',
                      value: '${stats.currentStreak} days',
                      subtitle: 'Consecutive completed days',
                      color: const Color(0xFF0A7EA4),
                    ),
                    StatCard(
                      title: 'Longest Streak',
                      value: '${stats.longestStreak} days',
                      subtitle: 'All-time record',
                      color: const Color(0xFF247A58),
                    ),
                    StatCard(
                      title: 'Month Completion',
                      value: '${stats.monthlyCompletionRate.toStringAsFixed(1)}%',
                      subtitle: '${stats.completedDaysInMonth}/${stats.totalTrackedDaysInMonth} days',
                      color: const Color(0xFFD97706),
                    ),
                    StatCard(
                      title: 'Unallocated Bulk',
                      value: unallocatedTotal.toStringAsFixed(2),
                      subtitle: 'Beyond goal end date',
                      color: const Color(0xFFB91C1C),
                    ),
                  ],
                ),
                error: (error, _) => ErrorView(message: error.toString()),
                loading: () => const LoadingView(label: 'Loading streak stats...'),
              ),
              const SizedBox(height: 12),
              Card(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => context.go('/calendar'),
                          icon: const Icon(Icons.calendar_month_outlined),
                          label: const Text('Calendar'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => context.go('/analytics'),
                          icon: const Icon(Icons.insights_outlined),
                          label: const Text('Analytics'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
