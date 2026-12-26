import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/authentication/domain/entities/app_user.dart';
import '../features/authentication/presentation/providers/auth_providers.dart';
import '../features/authentication/presentation/screens/forgot_password_screen.dart';
import '../features/authentication/presentation/screens/login_screen.dart';
import '../features/authentication/presentation/screens/register_screen.dart';
import '../features/authentication/presentation/screens/splash_screen.dart';
import '../features/borrowing/presentation/screens/add_borrowing_screen.dart';
import '../features/borrowing/presentation/screens/borrowing_detail_screen.dart';
import '../features/contacts/presentation/screens/people_screen.dart';
import '../features/customers/presentation/screens/customer_detail_screen.dart';
import '../features/customers/presentation/screens/customer_form_screen.dart';
import '../features/customers/presentation/screens/customer_statement_screen.dart';
import '../features/dashboard/presentation/screens/dashboard_screen.dart';
import '../features/expenses/presentation/screens/add_expense_screen.dart';
import '../features/expenses/presentation/screens/expense_categories_screen.dart';
import '../features/expenses/presentation/screens/expense_history_screen.dart';
import '../features/income/presentation/screens/add_income_screen.dart';
import '../features/income/presentation/screens/income_history_screen.dart';
import '../features/lending/presentation/screens/add_lending_screen.dart';
import '../features/lending/presentation/screens/lending_detail_screen.dart';
import '../features/orders/presentation/screens/create_order_screen.dart';
import '../features/orders/presentation/screens/order_detail_screen.dart';
import '../features/payments/presentation/screens/collect_payment_screen.dart';
import '../features/reports/presentation/screens/reports_screen.dart';
import '../features/settings/presentation/screens/settings_screen.dart';
import '../features/transactions/presentation/screens/transactions_screen.dart';

final Provider<GoRouter> appRouterProvider = Provider<GoRouter>((Ref ref) {
  final AsyncValue<AppUser?> authState = ref.watch(authStateProvider);

  return GoRouter(
    initialLocation: '/splash',
    redirect: (BuildContext context, GoRouterState state) {
      final String location = state.matchedLocation;
      final bool isAuthRoute =
          location == '/login' ||
          location == '/register' ||
          location == '/forgot-password';

      if (authState.isLoading) {
        return location == '/splash' ? null : '/splash';
      }

      final AppUser? user = authState.value;
      if (user == null) {
        return isAuthRoute ? null : '/login';
      }

      if (location == '/splash' || isAuthRoute) {
        return '/home';
      }

      return null;
    },
    routes: <RouteBase>[
      GoRoute(
        path: '/splash',
        builder: (BuildContext context, GoRouterState state) =>
            const SplashScreen(),
      ),
      GoRoute(
        path: '/login',
        builder: (BuildContext context, GoRouterState state) =>
            const LoginScreen(),
      ),
      GoRoute(
        path: '/register',
        builder: (BuildContext context, GoRouterState state) =>
            const RegisterScreen(),
      ),
      GoRoute(
        path: '/forgot-password',
        builder: (BuildContext context, GoRouterState state) =>
            const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: '/lending/add',
        builder: (BuildContext context, GoRouterState state) =>
            const AddLendingScreen(),
      ),
      GoRoute(
        path: '/lending/:id',
        builder: (BuildContext context, GoRouterState state) =>
            LendingDetailScreen(lendingId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/borrowing/add',
        builder: (BuildContext context, GoRouterState state) =>
            const AddBorrowingScreen(),
      ),
      GoRoute(
        path: '/borrowing/:id',
        builder: (BuildContext context, GoRouterState state) =>
            BorrowingDetailScreen(borrowingId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/customers/add',
        builder: (BuildContext context, GoRouterState state) =>
            const CustomerFormScreen(),
      ),
      GoRoute(
        path: '/customers/:id',
        builder: (BuildContext context, GoRouterState state) =>
            CustomerDetailScreen(customerId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/customers/:id/edit',
        builder: (BuildContext context, GoRouterState state) =>
            CustomerFormScreen(customerId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/customers/:id/statement',
        builder: (BuildContext context, GoRouterState state) =>
            CustomerStatementScreen(customerId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/customers/:id/orders/new',
        builder: (BuildContext context, GoRouterState state) =>
            CreateOrderScreen(customerId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/customers/:id/pay',
        builder: (BuildContext context, GoRouterState state) =>
            CollectPaymentScreen(customerId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/orders/:id',
        builder: (BuildContext context, GoRouterState state) =>
            OrderDetailScreen(orderId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/expenses',
        builder: (BuildContext context, GoRouterState state) =>
            const ExpenseHistoryScreen(),
      ),
      GoRoute(
        path: '/expenses/add',
        builder: (BuildContext context, GoRouterState state) =>
            const AddExpenseScreen(),
      ),
      GoRoute(
        path: '/expenses/categories',
        builder: (BuildContext context, GoRouterState state) =>
            const ExpenseCategoriesScreen(),
      ),
      GoRoute(
        path: '/income',
        builder: (BuildContext context, GoRouterState state) =>
            const IncomeHistoryScreen(),
      ),
      GoRoute(
        path: '/income/add',
        builder: (BuildContext context, GoRouterState state) =>
            const AddIncomeScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder:
            (
              BuildContext context,
              GoRouterState state,
              StatefulNavigationShell navigationShell,
            ) {
              return _AppShell(navigationShell: navigationShell);
            },
        branches: <StatefulShellBranch>[
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: '/home',
                builder: (BuildContext context, GoRouterState state) =>
                    const DashboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: '/people',
                builder: (BuildContext context, GoRouterState state) =>
                    const PeopleScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: '/transactions',
                builder: (BuildContext context, GoRouterState state) =>
                    const TransactionsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: '/reports',
                builder: (BuildContext context, GoRouterState state) =>
                    const ReportsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: '/settings',
                builder: (BuildContext context, GoRouterState state) =>
                    const SettingsScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
});

class _AppShell extends StatelessWidget {
  const _AppShell({required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: (int index) {
          navigationShell.goBranch(
            index,
            initialLocation: index == navigationShell.currentIndex,
          );
        },
        destinations: const <NavigationDestination>[
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.people_outline_rounded),
            selectedIcon: Icon(Icons.people_rounded),
            label: 'People',
          ),
          NavigationDestination(
            icon: Icon(Icons.swap_horiz_rounded),
            selectedIcon: Icon(Icons.swap_horiz_rounded),
            label: 'Transactions',
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart_outlined),
            selectedIcon: Icon(Icons.bar_chart_rounded),
            label: 'Reports',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings_rounded),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}
