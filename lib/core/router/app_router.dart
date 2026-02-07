import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ipon_tracker/presentation/providers/app_providers.dart';
import 'package:ipon_tracker/presentation/screens/analytics/analytics_screen.dart';
import 'package:ipon_tracker/presentation/screens/auth/login_register_screen.dart';
import 'package:ipon_tracker/presentation/screens/calendar/calendar_screen.dart';
import 'package:ipon_tracker/presentation/screens/dashboard/dashboard_screen.dart';
import 'package:ipon_tracker/presentation/screens/deposits/add_deposit_screen.dart';
import 'package:ipon_tracker/presentation/screens/goals/goal_list_screen.dart';
import 'package:ipon_tracker/presentation/screens/settings/settings_screen.dart';
import 'package:ipon_tracker/presentation/screens/transactions/transactions_screen.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final authRepository = ref.watch(authRepositoryProvider);
  final authChanges = authRepository.authStateChanges();

  return GoRouter(
    initialLocation: '/dashboard',
    refreshListenable: GoRouterRefreshStream(authChanges),
    redirect: (context, state) {
      final isLoggedIn = authRepository.currentUser() != null;
      final onLogin = state.matchedLocation == '/login';
      if (!isLoggedIn && !onLogin) {
        return '/login';
      }
      if (isLoggedIn && onLogin) {
        return '/dashboard';
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginRegisterScreen(),
      ),
      GoRoute(
        path: '/goals',
        builder: (context, state) => const GoalListScreen(),
      ),
      GoRoute(
        path: '/dashboard',
        builder: (context, state) => const DashboardScreen(),
      ),
      GoRoute(
        path: '/calendar',
        builder: (context, state) => const CalendarScreen(),
      ),
      GoRoute(
        path: '/add-deposit',
        builder: (context, state) => AddDepositScreen(
          initialGoalId: state.uri.queryParameters['goalId'],
        ),
      ),
      GoRoute(
        path: '/transactions',
        builder: (context, state) => const TransactionsScreen(),
      ),
      GoRoute(
        path: '/analytics',
        builder: (context, state) => const AnalyticsScreen(),
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) => const SettingsScreen(),
      ),
    ],
  );
});

class GoRouterRefreshStream extends ChangeNotifier {
  GoRouterRefreshStream(Stream<dynamic> stream) {
    _subscription = stream.asBroadcastStream().listen((dynamic _) => notifyListeners());
  }

  late final StreamSubscription<dynamic> _subscription;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}
