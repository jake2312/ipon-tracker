import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ipon_tracker/domain/entities/goal.dart';
import 'package:ipon_tracker/presentation/controllers/goal_controller.dart';
import 'package:ipon_tracker/presentation/providers/app_providers.dart';
import 'package:ipon_tracker/presentation/widgets/async_views.dart';

class GoalListScreen extends ConsumerWidget {
  const GoalListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen<AsyncValue<void>>(goalControllerProvider, (previous, next) {
      next.whenOrNull(
        error: (error, _) => ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.toString())),
        ),
      );
    });

    final user = ref.watch(currentUserProvider);
    final goalsAsync = ref.watch(goalsStreamProvider);
    final selectedGoalId = ref.watch(selectedGoalIdProvider);
    final loading = ref.watch(goalControllerProvider) is AsyncLoading;

    return Scaffold(
      appBar: AppBar(title: const Text('Savings Goals')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: user == null || loading
            ? null
            : () async {
                final created = await showDialog<_GoalDialogResult>(
                  context: context,
                  builder: (_) => const _GoalDialog(),
                );
                if (created == null) {
                  return;
                }
                await ref.read(goalControllerProvider.notifier).createGoal(
                      uid: user.uid,
                      name: created.name,
                      dailyGoalAmount: created.dailyGoalAmount,
                      startDate: created.startDate,
                      endDate: created.endDate,
                    );
              },
        icon: const Icon(Icons.add),
        label: const Text('Add Goal'),
      ),
      body: goalsAsync.when(
        data: (goals) {
          if (goals.isEmpty) {
            return const Center(child: Text('No goals yet. Create your first daily savings goal.'));
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemBuilder: (context, index) {
              final goal = goals[index];
              final selected = selectedGoalId == goal.id;
              return Card(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                child: ListTile(
                  leading: Radio<String>(
                    value: goal.id,
                    groupValue: selectedGoalId,
                    onChanged: (value) => ref.read(selectedGoalIdProvider.notifier).state = value,
                  ),
                  title: Text(goal.name),
                  subtitle: Text(
                    'Daily: ${goal.dailyGoalAmount.toStringAsFixed(2)}'
                    '${goal.endDate != null ? ' • Ends ${_date(goal.endDate!)}' : ''}'
                    '${goal.active ? '' : ' • Inactive'}',
                  ),
                  trailing: Wrap(
                    spacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Switch(
                        value: goal.active,
                        onChanged: loading || user == null
                            ? null
                            : (value) {
                                ref.read(goalControllerProvider.notifier).updateGoal(
                                      uid: user.uid,
                                      goal: goal.copyWith(active: value),
                                    );
                              },
                      ),
                      IconButton(
                        onPressed: loading || user == null
                            ? null
                            : () async {
                                final updated = await showDialog<_GoalDialogResult>(
                                  context: context,
                                  builder: (_) => _GoalDialog(goal: goal),
                                );
                                if (updated == null) {
                                  return;
                                }
                                await ref.read(goalControllerProvider.notifier).updateGoal(
                                      uid: user.uid,
                                      goal: goal.copyWith(
                                        name: updated.name,
                                        dailyGoalAmount: updated.dailyGoalAmount,
                                        startDate: updated.startDate,
                                        endDate: updated.endDate,
                                        clearEndDate: updated.endDate == null,
                                      ),
                                    );
                              },
                        icon: const Icon(Icons.edit_outlined),
                      ),
                      IconButton(
                        onPressed: loading || user == null
                            ? null
                            : () async {
                                await ref.read(goalControllerProvider.notifier).deleteGoal(
                                      uid: user.uid,
                                      goalId: goal.id,
                                    );
                                if (selected) {
                                  ref.read(selectedGoalIdProvider.notifier).state = null;
                                }
                              },
                        icon: const Icon(Icons.delete_outline),
                      ),
                    ],
                  ),
                  onTap: () => ref.read(selectedGoalIdProvider.notifier).state = goal.id,
                ),
              );
            },
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemCount: goals.length,
          );
        },
        error: (error, _) => ErrorView(message: error.toString()),
        loading: () => const LoadingView(),
      ),
    );
  }
}

class _GoalDialogResult {
  const _GoalDialogResult({
    required this.name,
    required this.dailyGoalAmount,
    required this.startDate,
    this.endDate,
  });

  final String name;
  final double dailyGoalAmount;
  final DateTime startDate;
  final DateTime? endDate;
}

class _GoalDialog extends StatefulWidget {
  const _GoalDialog({this.goal});

  final Goal? goal;

  @override
  State<_GoalDialog> createState() => _GoalDialogState();
}

class _GoalDialogState extends State<_GoalDialog> {
  late final TextEditingController _nameController;
  late final TextEditingController _dailyController;
  late DateTime _startDate;
  DateTime? _endDate;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.goal?.name ?? '');
    _dailyController = TextEditingController(
      text: widget.goal?.dailyGoalAmount.toStringAsFixed(2) ?? '',
    );
    _startDate = widget.goal?.startDate ?? DateTime.now();
    _endDate = widget.goal?.endDate;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _dailyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.goal == null ? 'New Goal' : 'Edit Goal'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(labelText: 'Goal name'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _dailyController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Daily amount'),
            ),
            const SizedBox(height: 10),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Start date'),
              subtitle: Text(_date(_startDate)),
              trailing: const Icon(Icons.calendar_today_outlined),
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _startDate,
                  firstDate: DateTime(2020),
                  lastDate: DateTime(2100),
                );
                if (picked != null) {
                  setState(() => _startDate = picked);
                }
              },
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('End date (optional)'),
              subtitle: Text(_endDate != null ? _date(_endDate!) : 'None'),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_endDate != null)
                    IconButton(
                      onPressed: () => setState(() => _endDate = null),
                      icon: const Icon(Icons.clear),
                    ),
                  const Icon(Icons.calendar_today_outlined),
                ],
              ),
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _endDate ?? _startDate,
                  firstDate: _startDate,
                  lastDate: DateTime(2100),
                );
                if (picked != null) {
                  setState(() => _endDate = picked);
                }
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _submit,
          child: const Text('Save'),
        ),
      ],
    );
  }

  void _submit() {
    final name = _nameController.text.trim();
    final amount = double.tryParse(_dailyController.text.trim());
    if (name.isEmpty || amount == null || amount < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid goal name and amount.')),
      );
      return;
    }
    Navigator.of(context).pop(
      _GoalDialogResult(
        name: name,
        dailyGoalAmount: amount,
        startDate: _startDate,
        endDate: _endDate,
      ),
    );
  }
}

String _date(DateTime value) {
  return '${value.year}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';
}
