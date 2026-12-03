import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/dashboard/presentation/dashboard_page.dart';
import '../features/transactions/presentation/transactions_page.dart';
import '../features/accounts/presentation/accounts_page.dart';
import '../features/categories/presentation/categories_page.dart';
import '../features/budgets/presentation/budgets_page.dart';
import '../features/analytics/presentation/analytics_page.dart';
import '../features/settings/presentation/settings_page.dart';
import '../features/savings/presentation/savings_page.dart';
import '../features/guide/presentation/guide_page.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/',
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) => Scaffold(
          body: navigationShell,
          bottomNavigationBar: NavigationBar(
            selectedIndex: navigationShell.currentIndex,
            onDestinationSelected: navigationShell.goBranch,
            destinations: const [
              NavigationDestination(icon: Icon(Icons.dashboard_outlined), label: 'হোম'),
              NavigationDestination(icon: Icon(Icons.swap_horiz), label: 'লেনদেন'),
              NavigationDestination(icon: Icon(Icons.pie_chart_outline), label: 'রিপোর্ট'),
              NavigationDestination(icon: Icon(Icons.settings_outlined), label: 'সেটিংস'),
            ],
          ),
        ),
        branches: [
          StatefulShellBranch(routes: [GoRoute(path: '/', builder: (_, __) => const DashboardPage())]),
          StatefulShellBranch(routes: [GoRoute(path: '/transactions', builder: (_, __) => const TransactionsPage())]),
          StatefulShellBranch(routes: [GoRoute(path: '/analytics', builder: (_, __) => const AnalyticsPage())]),
          StatefulShellBranch(routes: [GoRoute(path: '/settings', builder: (_, __) => const SettingsPage())]),
        ],
      ),
      GoRoute(path: '/accounts', builder: (_, __) => const AccountsPage()),
      GoRoute(path: '/categories', builder: (_, __) => const CategoriesPage()),
      GoRoute(path: '/budgets', builder: (_, __) => const BudgetsPage()),
      GoRoute(path: '/savings', builder: (_, __) => const SavingsPage()),
      GoRoute(path: '/guide', builder: (_, __) => const GuidePage()),
    ],
  );
});
