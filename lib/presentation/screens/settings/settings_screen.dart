import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ipon_tracker/presentation/controllers/auth_controller.dart';
import 'package:ipon_tracker/presentation/controllers/goal_controller.dart';
import 'package:ipon_tracker/presentation/controllers/settings_controller.dart';
import 'package:ipon_tracker/presentation/providers/app_providers.dart';
import 'package:ipon_tracker/presentation/widgets/async_views.dart';
import 'package:ipon_tracker/presentation/widgets/primary_scaffold.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final _newContributorController = TextEditingController();

  @override
  void dispose() {
    _newContributorController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AsyncValue<void>>(settingsControllerProvider, (previous, next) {
      next.whenOrNull(
        error: (error, _) => ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.toString())),
        ),
      );
    });
    ref.listen<AsyncValue<void>>(goalControllerProvider, (previous, next) {
      next.whenOrNull(
        error: (error, _) => ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.toString())),
        ),
      );
    });

    final user = ref.watch(currentUserProvider);
    final activeGoal = ref.watch(activeGoalProvider);
    final contributorsAsync = ref.watch(contributorsStreamProvider);
    final loadingSettings = ref.watch(settingsControllerProvider) is AsyncLoading;
    final loadingGoal = ref.watch(goalControllerProvider) is AsyncLoading;
    final loadingAuth = ref.watch(authControllerProvider) is AsyncLoading;

    return PrimaryScaffold(
      title: 'Settings',
      currentIndex: 4,
      actions: [
        IconButton(
          onPressed: loadingAuth || user == null
              ? null
              : () => ref.read(authControllerProvider.notifier).signOut(),
          icon: const Icon(Icons.logout),
          tooltip: 'Sign out',
        ),
      ],
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Goal Settings', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 10),
                  if (activeGoal == null)
                    const Text('No active goal selected.')
                  else ...[
                    Text('Current Goal: ${activeGoal.name}'),
                    Text('Daily Goal: ${activeGoal.dailyGoalAmount.toStringAsFixed(2)}'),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: loadingGoal || user == null
                                ? null
                                : () async {
                                    final amount = await _promptDailyAmount(
                                      context,
                                      activeGoal.dailyGoalAmount,
                                    );
                                    if (amount == null) {
                                      return;
                                    }
                                    await ref.read(goalControllerProvider.notifier).updateGoal(
                                          uid: user.uid,
                                          goal: activeGoal.copyWith(dailyGoalAmount: amount),
                                        );
                                  },
                            icon: const Icon(Icons.edit_outlined),
                            label: const Text('Edit Daily Amount'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Switch(
                          value: activeGoal.active,
                          onChanged: loadingGoal || user == null
                              ? null
                              : (value) {
                                  ref.read(goalControllerProvider.notifier).updateGoal(
                                        uid: user.uid,
                                        goal: activeGoal.copyWith(active: value),
                                      );
                                },
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Contributors', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _newContributorController,
                          decoration: const InputDecoration(
                            labelText: 'Contributor name',
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        onPressed: loadingSettings || user == null
                            ? null
                            : () async {
                                final name = _newContributorController.text.trim();
                                if (name.isEmpty) {
                                  return;
                                }
                                await ref.read(settingsControllerProvider.notifier).addContributor(
                                      uid: user.uid,
                                      name: name,
                                    );
                                _newContributorController.clear();
                              },
                        child: const Text('Add'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  contributorsAsync.when(
                    loading: () => const LoadingView(),
                    error: (error, _) => ErrorView(message: error.toString()),
                    data: (contributors) {
                      if (contributors.isEmpty) {
                        return const Text('No contributors yet.');
                      }
                      return ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemBuilder: (context, index) {
                          final name = contributors[index];
                          return ListTile(
                            dense: true,
                            title: Text(name),
                            trailing: IconButton(
                              onPressed: loadingSettings || user == null
                                  ? null
                                  : () => ref.read(settingsControllerProvider.notifier).deleteContributor(
                                        uid: user.uid,
                                        name: name,
                                      ),
                              icon: const Icon(Icons.delete_outline),
                            ),
                          );
                        },
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemCount: contributors.length,
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<double?> _promptDailyAmount(BuildContext context, double currentValue) async {
    final controller = TextEditingController(text: currentValue.toStringAsFixed(2));
    final result = await showDialog<double>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Daily Goal Amount'),
        content: TextField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(labelText: 'Amount'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final amount = double.tryParse(controller.text.trim());
              if (amount == null || amount < 0) {
                return;
              }
              Navigator.pop(context, amount);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();
    return result;
  }
}
