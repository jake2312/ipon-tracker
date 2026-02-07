import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ipon_tracker/core/utils/date_utils.dart';
import 'package:ipon_tracker/domain/entities/app_transaction.dart';
import 'package:ipon_tracker/presentation/controllers/transaction_controller.dart';
import 'package:ipon_tracker/presentation/providers/app_providers.dart';

class AddDepositScreen extends ConsumerStatefulWidget {
  const AddDepositScreen({super.key, this.initialGoalId});

  final String? initialGoalId;

  @override
  ConsumerState<AddDepositScreen> createState() => _AddDepositScreenState();
}

class _AddDepositScreenState extends ConsumerState<AddDepositScreen> {
  final _amountController = TextEditingController();
  final _contributorController = TextEditingController();
  final _noteController = TextEditingController();
  TransactionType _type = TransactionType.singleDay;
  DateTime _selectedDate = DateTime.now();
  String? _goalId;

  @override
  void initState() {
    super.initState();
    _goalId = widget.initialGoalId;
  }

  @override
  void dispose() {
    _amountController.dispose();
    _contributorController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AsyncValue<void>>(transactionControllerProvider, (previous, next) {
      next.whenOrNull(
        error: (error, _) => ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.toString())),
        ),
        data: (_) {
          if (previous is AsyncLoading && mounted) {
            Navigator.of(context).pop();
          }
        },
      );
    });

    final user = ref.watch(currentUserProvider);
    final goalsAsync = ref.watch(goalsStreamProvider);
    final loading = ref.watch(transactionControllerProvider) is AsyncLoading;

    return Scaffold(
      appBar: AppBar(title: const Text('Add Deposit')),
      body: goalsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(child: Text(error.toString())),
        data: (goals) {
          if (goals.isEmpty || user == null) {
            return const Center(child: Text('Create a goal first.'));
          }
          if (!goals.any((goal) => goal.id == _goalId)) {
            _goalId = ref.read(activeGoalProvider)?.id ?? goals.first.id;
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              DropdownButtonFormField<String>(
                value: _goalId,
                items: goals
                    .map((goal) => DropdownMenuItem(value: goal.id, child: Text(goal.name)))
                    .toList(),
                onChanged: loading ? null : (value) => setState(() => _goalId = value),
                decoration: const InputDecoration(labelText: 'Goal'),
              ),
              const SizedBox(height: 14),
              SegmentedButton<TransactionType>(
                segments: const [
                  ButtonSegment(
                    value: TransactionType.singleDay,
                    label: Text('Single-day'),
                    icon: Icon(Icons.today_outlined),
                  ),
                  ButtonSegment(
                    value: TransactionType.bulk,
                    label: Text('Bulk'),
                    icon: Icon(Icons.auto_awesome_outlined),
                  ),
                ],
                selected: {_type},
                onSelectionChanged: loading
                    ? null
                    : (selection) {
                        setState(() {
                          _type = selection.first;
                          _selectedDate = DateTime.now();
                        });
                      },
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _amountController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Amount'),
              ),
              const SizedBox(height: 14),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(_type == TransactionType.singleDay ? 'Date' : 'Distribution Start'),
                subtitle: Text(
                  '${_selectedDate.year}-${_selectedDate.month.toString().padLeft(2, '0')}-${_selectedDate.day.toString().padLeft(2, '0')}',
                ),
                trailing: const Icon(Icons.calendar_today_outlined),
                onTap: loading
                    ? null
                    : () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: _selectedDate,
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2100),
                        );
                        if (picked != null) {
                          setState(() => _selectedDate = picked);
                        }
                      },
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _contributorController,
                decoration: const InputDecoration(labelText: 'Contributor (optional)'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _noteController,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'Note (optional)'),
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: loading ? null : () => _submit(user.uid),
                icon: const Icon(Icons.save_outlined),
                label: Text(loading ? 'Saving...' : 'Save Deposit'),
              ),
              const SizedBox(height: 10),
              Text(
                _type == TransactionType.bulk
                    ? 'Bulk deposit auto-distributes to upcoming incomplete days first.'
                    : 'Single-day deposit is allocated directly to this date.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _submit(String uid) async {
    final amount = double.tryParse(_amountController.text.trim());
    if (_goalId == null || amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid goal and amount.')),
      );
      return;
    }

    await ref.read(transactionControllerProvider.notifier).addTransaction(
          uid: uid,
          goalId: _goalId!,
          type: _type,
          amount: amount,
          date: _type == TransactionType.singleDay ? normalizeDate(_selectedDate) : null,
          distributionStartDate: _type == TransactionType.bulk ? normalizeDate(_selectedDate) : null,
          contributor: _contributorController.text.trim(),
          note: _noteController.text.trim(),
        );
  }
}
