import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class PrimaryScaffold extends StatelessWidget {
  const PrimaryScaffold({
    required this.title,
    required this.body,
    required this.currentIndex,
    super.key,
    this.floatingActionButton,
    this.actions,
  });

  final String title;
  final Widget body;
  final int currentIndex;
  final Widget? floatingActionButton;
  final List<Widget>? actions;

  static const _paths = <String>[
    '/dashboard',
    '/calendar',
    '/transactions',
    '/analytics',
    '/settings',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          ...?actions,
          IconButton(
            onPressed: () => context.push('/goals'),
            icon: const Icon(Icons.flag_outlined),
            tooltip: 'Goals',
          ),
        ],
      ),
      body: SafeArea(child: body),
      floatingActionButton: floatingActionButton,
      bottomNavigationBar: NavigationBar(
        selectedIndex: currentIndex,
        onDestinationSelected: (index) => context.go(_paths[index]),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month),
            label: 'Calendar',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long),
            label: 'Tx',
          ),
          NavigationDestination(
            icon: Icon(Icons.insights_outlined),
            selectedIcon: Icon(Icons.insights),
            label: 'Charts',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}
