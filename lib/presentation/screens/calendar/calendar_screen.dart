import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:ipon_tracker/core/utils/date_utils.dart';
import 'package:ipon_tracker/domain/entities/daily_allocation.dart';
import 'package:ipon_tracker/domain/entities/daily_summary.dart';
import 'package:ipon_tracker/presentation/controllers/transaction_controller.dart';
import 'package:ipon_tracker/presentation/providers/app_providers.dart';
import 'package:ipon_tracker/presentation/widgets/async_views.dart';
import 'package:ipon_tracker/presentation/widgets/primary_scaffold.dart';
import 'package:table_calendar/table_calendar.dart';

class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  DateTime _focusedDay = DateTime.now();
  DateTime _selectedDay = DateTime.now();

  @override
  Widget build(BuildContext context) {
    ref.listen<AsyncValue<void>>(transactionControllerProvider, (previous, next) {
      next.whenOrNull(
        error: (error, _) => ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.toString())),
        ),
      );
    });

    final activeGoal = ref.watch(activeGoalProvider);
    if (activeGoal == null) {
      return const PrimaryScaffold(
        title: 'Calendar',
        currentIndex: 1,
        body: Center(child: Text('Create a goal first.')),
      );
    }

    final monthStart = firstDayOfMonth(_focusedDay);
    final monthEnd = lastDayOfMonth(_focusedDay);
    final summariesAsync = ref.watch(
      dailySummariesProvider(
        SummaryQuery(goalId: activeGoal.id, from: monthStart, to: monthEnd),
      ),
    );
    final allocationsAsync = ref.watch(
      dayAllocationsProvider(
        DayAllocationsQuery(goalId: activeGoal.id, date: _selectedDay),
      ),
    );
    final user = ref.watch(currentUserProvider);

    return PrimaryScaffold(
      title: 'Calendar',
      currentIndex: 1,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    DateFormat.yMMMM().format(_focusedDay),
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                IconButton(
                  onPressed: () => setState(() => _focusedDay = _focusedDay.subtract(const Duration(days: 30))),
                  icon: const Icon(Icons.chevron_left),
                ),
                IconButton(
                  onPressed: () => setState(() => _focusedDay = _focusedDay.add(const Duration(days: 30))),
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
          ),
          Expanded(
            child: summariesAsync.when(
              loading: () => const LoadingView(),
              error: (error, _) => ErrorView(message: error.toString()),
              data: (summaries) {
                final byDate = {for (final s in summaries) s.dateKey: s};
                return Column(
                  children: [
                    Card(
                      margin: const EdgeInsets.symmetric(horizontal: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: TableCalendar<DailySummary>(
                          firstDay: DateTime(2020),
                          lastDay: DateTime(2100),
                          focusedDay: _focusedDay,
                          selectedDayPredicate: (day) => isSameCalendarDay(day, _selectedDay),
                          onDaySelected: (selectedDay, focusedDay) {
                            setState(() {
                              _selectedDay = selectedDay;
                              _focusedDay = focusedDay;
                            });
                          },
                          onPageChanged: (focusedDay) {
                            setState(() {
                              _focusedDay = focusedDay;
                            });
                          },
                          headerVisible: false,
                          calendarBuilders: CalendarBuilders(
                            defaultBuilder: (context, day, focusedDay) {
                              return _buildDayCell(
                                day,
                                byDate[dateToKey(day)],
                                goalAmount: activeGoal.dailyGoalAmount,
                                selected: isSameCalendarDay(day, _selectedDay),
                              );
                            },
                            todayBuilder: (context, day, focusedDay) {
                              return _buildDayCell(
                                day,
                                byDate[dateToKey(day)],
                                goalAmount: activeGoal.dailyGoalAmount,
                                selected: isSameCalendarDay(day, _selectedDay),
                                forceTodayBorder: true,
                              );
                            },
                            selectedBuilder: (context, day, focusedDay) {
                              return _buildDayCell(
                                day,
                                byDate[dateToKey(day)],
                                goalAmount: activeGoal.dailyGoalAmount,
                                selected: true,
                                forceTodayBorder: true,
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Card(
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: allocationsAsync.when(
                              loading: () => const LoadingView(label: 'Loading day details...'),
                              error: (error, _) => ErrorView(message: error.toString()),
                              data: (allocations) {
                                if (allocations.isEmpty) {
                                  return Center(
                                    child: Text(
                                      'No allocations on ${DateFormat.yMMMd().format(_selectedDay)}',
                                    ),
                                  );
                                }
                                return Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Allocations for ${DateFormat.yMMMd().format(_selectedDay)}',
                                      style: Theme.of(context).textTheme.titleMedium,
                                    ),
                                    const SizedBox(height: 8),
                                    Expanded(
                                      child: ListView.separated(
                                        itemCount: allocations.length,
                                        separatorBuilder: (_, __) => const Divider(height: 1),
                                        itemBuilder: (context, index) {
                                          final allocation = allocations[index];
                                          return ListTile(
                                            dense: true,
                                            title: Text(
                                              '${allocation.amount.toStringAsFixed(2)} '
                                              '• ${allocation.contributor ?? 'Unknown'}',
                                            ),
                                            subtitle: allocation.note == null ? null : Text(allocation.note!),
                                            trailing: PopupMenuButton<String>(
                                              onSelected: (value) {
                                                if (user == null) {
                                                  return;
                                                }
                                                if (value == 'edit') {
                                                  _showEditDialog(context, user.uid, allocation);
                                                }
                                                if (value == 'delete') {
                                                  _deleteTransaction(context, user.uid, allocation.txId);
                                                }
                                              },
                                              itemBuilder: (context) => const [
                                                PopupMenuItem(
                                                  value: 'edit',
                                                  child: Text('Edit transaction'),
                                                ),
                                                PopupMenuItem(
                                                  value: 'delete',
                                                  child: Text('Delete transaction'),
                                                ),
                                              ],
                                            ),
                                          );
                                        },
                                      ),
                                    ),
                                  ],
                                );
                              },
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDayCell(
    DateTime day,
    DailySummary? summary, {
    required double goalAmount,
    required bool selected,
    bool forceTodayBorder = false,
  }) {
    final today = normalizeDate(DateTime.now());
    final total = summary?.totalSaved ?? 0;
    final completed = (summary?.completed ?? false) || (goalAmount > 0 && total >= goalAmount);
    final baseColor = completed
        ? Colors.blue
        : normalizeDate(day).isBefore(today)
            ? Colors.red
            : Colors.grey;
    final textColor = selected ? Colors.white : Colors.black87;

    return Container(
      margin: const EdgeInsets.all(4),
      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
      decoration: BoxDecoration(
        color: selected ? baseColor : baseColor.withOpacity(0.12),
        borderRadius: BorderRadius.circular(10),
        border: forceTodayBorder ? Border.all(color: Colors.black26, width: 1.2) : null,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            '${day.day}',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: textColor,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '${total.toStringAsFixed(0)}/${goalAmount.toStringAsFixed(0)}',
            style: TextStyle(
              fontSize: 9,
              color: selected ? Colors.white : Colors.black54,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showEditDialog(
    BuildContext context,
    String uid,
    DailyAllocation allocation,
  ) async {
    final repo = ref.read(trackerRepositoryProvider);
    final existing = await repo.getTransactionById(uid, allocation.txId);
    if (existing == null || !mounted) {
      return;
    }
    final amountController = TextEditingController(text: existing.amount.toStringAsFixed(2));
    final contributorController = TextEditingController(text: existing.contributor ?? '');
    final noteController = TextEditingController(text: existing.note ?? '');

    final shouldSave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit transaction'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: amountController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Amount'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: contributorController,
              decoration: const InputDecoration(labelText: 'Contributor'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: noteController,
              decoration: const InputDecoration(labelText: 'Note'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (shouldSave != true || !mounted) {
      return;
    }

    final amount = double.tryParse(amountController.text.trim());
    if (amount == null || amount < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid amount')),
      );
      return;
    }
    final updated = existing.copyWith(
      amount: amount,
      contributor: contributorController.text.trim(),
      note: noteController.text.trim(),
      clearContributor: contributorController.text.trim().isEmpty,
      clearNote: noteController.text.trim().isEmpty,
    );
    await ref.read(transactionControllerProvider.notifier).updateTransaction(
          uid: uid,
          transaction: updated,
        );
  }

  Future<void> _deleteTransaction(
    BuildContext context,
    String uid,
    String txId,
  ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete transaction'),
        content: const Text('This will remove all allocations tied to this transaction.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) {
      return;
    }
    await ref.read(transactionControllerProvider.notifier).deleteTransaction(uid: uid, txId: txId);
  }
}
