import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:ipon_tracker/core/utils/date_utils.dart';
import 'package:ipon_tracker/domain/entities/app_transaction.dart';
import 'package:ipon_tracker/presentation/controllers/transaction_controller.dart';
import 'package:ipon_tracker/presentation/providers/app_providers.dart';
import 'package:ipon_tracker/presentation/widgets/async_views.dart';
import 'package:ipon_tracker/presentation/widgets/primary_scaffold.dart';

class TransactionsScreen extends ConsumerStatefulWidget {
  const TransactionsScreen({super.key});

  @override
  ConsumerState<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends ConsumerState<TransactionsScreen> {
  DateTime _month = DateTime.now();
  String? _goalId;

  @override
  Widget build(BuildContext context) {
    ref.listen<AsyncValue<void>>(transactionControllerProvider, (previous, next) {
      next.whenOrNull(
        error: (error, _) => ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.toString())),
        ),
      );
    });

    final user = ref.watch(currentUserProvider);
    final goalsAsync = ref.watch(goalsStreamProvider);
    final loadingAction = ref.watch(transactionControllerProvider) is AsyncLoading;

    return PrimaryScaffold(
      title: 'Transactions',
      currentIndex: 2,
      body: goalsAsync.when(
        loading: () => const LoadingView(),
        error: (error, _) => ErrorView(message: error.toString()),
        data: (goals) {
          if (goals.isEmpty || user == null) {
            return const Center(child: Text('Create a goal first.'));
          }
          if (!goals.any((goal) => goal.id == _goalId)) {
            _goalId = ref.read(activeGoalProvider)?.id ?? goals.first.id;
          }

          final start = firstDayOfMonth(_month);
          final end = lastDayOfMonth(_month);
          final txAsync = ref.watch(
            transactionsStreamProvider(
              TransactionsQuery(goalId: _goalId, from: start, to: end),
            ),
          );

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _goalId,
                        items: goals
                            .map((goal) => DropdownMenuItem(value: goal.id, child: Text(goal.name)))
                            .toList(),
                        onChanged: (value) => setState(() => _goalId = value),
                        decoration: const InputDecoration(labelText: 'Goal'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    OutlinedButton.icon(
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: _month,
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2100),
                          initialDatePickerMode: DatePickerMode.year,
                        );
                        if (picked != null) {
                          setState(() {
                            _month = DateTime(picked.year, picked.month, 1);
                          });
                        }
                      },
                      icon: const Icon(Icons.date_range_outlined),
                      label: Text(DateFormat('MMM yyyy').format(_month)),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: txAsync.when(
                  loading: () => const LoadingView(),
                  error: (error, _) => ErrorView(message: error.toString()),
                  data: (transactions) {
                    if (transactions.isEmpty) {
                      return const Center(child: Text('No transactions for this filter.'));
                    }
                    return ListView.separated(
                      itemCount: transactions.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final tx = transactions[index];
                        final date = tx.type == TransactionType.singleDay
                            ? (tx.date ?? tx.createdAt)
                            : (tx.distributionStartDate ?? tx.createdAt);
                        return ListTile(
                          leading: CircleAvatar(
                            backgroundColor: tx.type == TransactionType.bulk
                                ? Colors.deepPurple.withOpacity(0.15)
                                : Colors.blue.withOpacity(0.15),
                            child: Icon(
                              tx.type == TransactionType.bulk ? Icons.auto_awesome : Icons.today,
                              color: tx.type == TransactionType.bulk ? Colors.deepPurple : Colors.blue,
                            ),
                          ),
                          title: Text('${tx.amount.toStringAsFixed(2)} • ${tx.contributor ?? 'Unknown'}'),
                          subtitle: Text(
                            '${tx.type == TransactionType.bulk ? 'Bulk start' : 'Single'}: ${DateFormat.yMMMd().format(date)}'
                            '${tx.unallocatedAmount > 0 ? ' • Unallocated: ${tx.unallocatedAmount.toStringAsFixed(2)}' : ''}',
                          ),
                          trailing: PopupMenuButton<String>(
                            onSelected: loadingAction
                                ? null
                                : (action) {
                                    if (action == 'edit') {
                                      _editTransaction(context, user.uid, tx);
                                    }
                                    if (action == 'delete') {
                                      _deleteTransaction(context, user.uid, tx.id);
                                    }
                                  },
                            itemBuilder: (_) => const [
                              PopupMenuItem(value: 'edit', child: Text('Edit')),
                              PopupMenuItem(value: 'delete', child: Text('Delete')),
                            ],
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _editTransaction(
    BuildContext context,
    String uid,
    AppTransaction transaction,
  ) async {
    final result = await showDialog<_EditTxResult>(
      context: context,
      builder: (_) => _EditTransactionDialog(transaction: transaction),
    );
    if (result == null) {
      return;
    }
    final updated = transaction.copyWith(
      amount: result.amount,
      date: transaction.type == TransactionType.singleDay ? result.date : transaction.date,
      distributionStartDate:
          transaction.type == TransactionType.bulk ? result.date : transaction.distributionStartDate,
      contributor: result.contributor,
      note: result.note,
      clearContributor: result.contributor.trim().isEmpty,
      clearNote: result.note.trim().isEmpty,
    );
    await ref.read(transactionControllerProvider.notifier).updateTransaction(
          uid: uid,
          transaction: updated,
        );
  }

  Future<void> _deleteTransaction(BuildContext context, String uid, String txId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete transaction'),
        content: const Text('Allocations and summaries tied to this transaction will be recalculated.'),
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
    if (confirm != true) {
      return;
    }
    await ref.read(transactionControllerProvider.notifier).deleteTransaction(uid: uid, txId: txId);
  }
}

class _EditTxResult {
  const _EditTxResult({
    required this.amount,
    required this.date,
    required this.contributor,
    required this.note,
  });

  final double amount;
  final DateTime date;
  final String contributor;
  final String note;
}

class _EditTransactionDialog extends StatefulWidget {
  const _EditTransactionDialog({required this.transaction});

  final AppTransaction transaction;

  @override
  State<_EditTransactionDialog> createState() => _EditTransactionDialogState();
}

class _EditTransactionDialogState extends State<_EditTransactionDialog> {
  late final TextEditingController _amountController;
  late final TextEditingController _contributorController;
  late final TextEditingController _noteController;
  late DateTime _date;

  @override
  void initState() {
    super.initState();
    _amountController = TextEditingController(text: widget.transaction.amount.toStringAsFixed(2));
    _contributorController = TextEditingController(text: widget.transaction.contributor ?? '');
    _noteController = TextEditingController(text: widget.transaction.note ?? '');
    _date = widget.transaction.type == TransactionType.singleDay
        ? (widget.transaction.date ?? widget.transaction.createdAt)
        : (widget.transaction.distributionStartDate ?? widget.transaction.createdAt);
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
    return AlertDialog(
      title: const Text('Edit Transaction'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _amountController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Amount'),
            ),
            const SizedBox(height: 8),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(widget.transaction.type == TransactionType.singleDay ? 'Date' : 'Start date'),
              subtitle: Text(DateFormat.yMMMd().format(_date)),
              trailing: const Icon(Icons.calendar_today_outlined),
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _date,
                  firstDate: DateTime(2020),
                  lastDate: DateTime(2100),
                );
                if (picked != null) {
                  setState(() => _date = picked);
                }
              },
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _contributorController,
              decoration: const InputDecoration(labelText: 'Contributor'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _noteController,
              decoration: const InputDecoration(labelText: 'Note'),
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
          onPressed: () {
            final amount = double.tryParse(_amountController.text.trim());
            if (amount == null || amount <= 0) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Enter a valid amount')),
              );
              return;
            }
            Navigator.of(context).pop(
              _EditTxResult(
                amount: amount,
                date: normalizeDate(_date),
                contributor: _contributorController.text.trim(),
                note: _noteController.text.trim(),
              ),
            );
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}
