import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/utils/finance_rules.dart';
import '../../../authentication/domain/entities/app_user.dart';
import '../../../authentication/presentation/providers/auth_providers.dart';
import '../../../borrowing/domain/entities/borrowing_record.dart';
import '../../../borrowing/presentation/providers/borrowing_providers.dart';
import '../../../contacts/domain/entities/contact.dart';
import '../../../contacts/presentation/providers/contacts_providers.dart';
import '../../../expenses/domain/entities/expense_record.dart';
import '../../../expenses/presentation/providers/expenses_providers.dart';
import '../../../income/domain/entities/income_record.dart';
import '../../../income/presentation/providers/income_providers.dart';
import '../../../lending/domain/entities/lending_record.dart';
import '../../../lending/presentation/providers/lending_providers.dart';
import '../../../orders/domain/entities/customer_order.dart';
import '../../../orders/presentation/providers/orders_providers.dart';
import '../../../transactions/domain/entities/transaction_entry.dart';
import '../../../transactions/presentation/providers/transactions_providers.dart';

/// Dashboard showing live summaries across all financial modules.
class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  Future<void> _pickCustomerAndNavigate(
    BuildContext context,
    WidgetRef ref, {
    required bool forPayment,
  }) async {
    final List<Contact> customers =
        (ref.read(contactsStreamProvider).value ?? const <Contact>[])
            .where((Contact c) => c.hasRole('customer'))
            .toList(growable: false);

    if (customers.isEmpty) {
      if (context.mounted) {
        context.push('/customers/add');
      }
      return;
    }

    final Contact? selected = await showModalBottomSheet<Contact>(
      context: context,
      builder: (BuildContext sheetContext) {
        return ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.symmetric(vertical: 16),
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Text(
                forPayment ? 'Collect Payment From' : 'New Order For',
                style: Theme.of(
                  sheetContext,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            ...customers.map(
              (Contact c) => ListTile(
                leading: const Icon(Icons.storefront_outlined),
                title: Text(c.name),
                subtitle: c.phone.isNotEmpty ? Text(c.phone) : null,
                onTap: () => Navigator.of(sheetContext).pop(c),
              ),
            ),
          ],
        );
      },
    );

    if (selected != null && context.mounted) {
      context.push(
        forPayment
            ? '/customers/${selected.id}/pay'
            : '/customers/${selected.id}/orders/new',
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppUser? user = ref.watch(authStateProvider).value;
    final List<LendingRecord> lendings =
        ref.watch(lendingsStreamProvider).value ?? const <LendingRecord>[];
    final List<BorrowingRecord> borrowings =
        ref.watch(borrowingsStreamProvider).value ?? const <BorrowingRecord>[];
    final List<CustomerOrder> orders =
        ref.watch(allOrdersStreamProvider).value ?? const <CustomerOrder>[];
    final List<ExpenseRecord> expenses =
        ref.watch(expensesStreamProvider).value ?? const <ExpenseRecord>[];
    final List<IncomeRecord> incomes =
        ref.watch(incomesStreamProvider).value ?? const <IncomeRecord>[];
    final List<TransactionEntry> transactions =
        ref.watch(transactionsStreamProvider).value ??
        const <TransactionEntry>[];

    final DateTime now = DateTime.now();

    final int lendingReceivablePaise = lendings.fold<int>(
      0,
      (int sum, LendingRecord item) => sum + item.remainingPaise,
    );
    final int customerOutstandingPaise = orders.fold<int>(
      0,
      (int sum, CustomerOrder item) => sum + item.outstandingPaise,
    );
    final int totalReceivablePaise =
        lendingReceivablePaise + customerOutstandingPaise;
    final int borrowingPayablePaise = borrowings.fold<int>(
      0,
      (int sum, BorrowingRecord item) => sum + item.remainingPaise,
    );

    final int todayExpensesPaise = expenses
        .where((ExpenseRecord e) => FinanceRules.isSameDay(e.spentAt, now))
        .fold<int>(0, (int sum, ExpenseRecord e) => sum + e.amountPaise);
    final int monthExpensesPaise = expenses
        .where(
          (ExpenseRecord e) =>
              FinanceRules.isInMonth(e.spentAt, now.year, now.month),
        )
        .fold<int>(0, (int sum, ExpenseRecord e) => sum + e.amountPaise);
    final int monthIncomePaise = incomes
        .where(
          (IncomeRecord i) =>
              FinanceRules.isInMonth(i.receivedAt, now.year, now.month),
        )
        .fold<int>(0, (int sum, IncomeRecord i) => sum + i.amountPaise);

    final FinanceColors financeColors =
        Theme.of(context).extension<FinanceColors>() ?? FinanceColors.light;
    final ColorScheme colors = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;

    final String greetingName =
        (user != null && user.fullName.trim().isNotEmpty)
        ? user.fullName.trim().split(' ').first
        : 'there';

    final List<TransactionEntry> recentTransactions = transactions
        .take(5)
        .toList(growable: false);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'Hi, $greetingName',
              style: textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              'Financial overview',
              style: textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: <Widget>[
          Text(
            'Summary',
            style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          GridView.count(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.48,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            children: <Widget>[
              _SummaryCard(
                title: 'Total Receivable',
                subtitle: 'Lent + Customer due',
                amountPaise: totalReceivablePaise,
                accentColor: financeColors.received,
                containerColor: financeColors.receivedContainer,
                icon: Icons.south_west_rounded,
              ),
              _SummaryCard(
                title: 'Total Payable',
                subtitle: 'Borrowed from others',
                amountPaise: borrowingPayablePaise,
                accentColor: financeColors.paidOrPayable,
                containerColor: financeColors.paidOrPayableContainer,
                icon: Icons.north_east_rounded,
              ),
              _SummaryCard(
                title: 'Customer Due',
                subtitle: 'Unpaid orders',
                amountPaise: customerOutstandingPaise,
                accentColor: financeColors.pending,
                containerColor: financeColors.pendingContainer,
                icon: Icons.storefront_outlined,
              ),
              _SummaryCard(
                title: "Today's Expenses",
                subtitle: 'Spent today',
                amountPaise: todayExpensesPaise,
                accentColor: financeColors.paidOrPayable,
                containerColor: financeColors.paidOrPayableContainer,
                icon: Icons.today_outlined,
                onTap: () => context.push('/expenses'),
              ),
              _SummaryCard(
                title: 'Month Expenses',
                subtitle: 'Current calendar month',
                amountPaise: monthExpensesPaise,
                accentColor: financeColors.neutral,
                containerColor: financeColors.neutralContainer,
                icon: Icons.calendar_month_outlined,
                onTap: () => context.push('/expenses'),
              ),
              _SummaryCard(
                title: 'Other Income',
                subtitle: 'This month',
                amountPaise: monthIncomePaise,
                accentColor: financeColors.received,
                containerColor: financeColors.receivedContainer,
                icon: Icons.savings_outlined,
                onTap: () => context.push('/income'),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Text(
            'Quick Actions',
            style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: <Widget>[
              _QuickActionButton(
                icon: Icons.arrow_upward_rounded,
                label: 'Give Money',
                onPressed: () => context.push('/lending/add'),
              ),
              _QuickActionButton(
                icon: Icons.arrow_downward_rounded,
                label: 'Borrow Money',
                onPressed: () => context.push('/borrowing/add'),
              ),
              _QuickActionButton(
                icon: Icons.receipt_long_outlined,
                label: 'New Order',
                onPressed: () =>
                    _pickCustomerAndNavigate(context, ref, forPayment: false),
              ),
              _QuickActionButton(
                icon: Icons.payments_outlined,
                label: 'Collect Payment',
                onPressed: () =>
                    _pickCustomerAndNavigate(context, ref, forPayment: true),
              ),
              _QuickActionButton(
                icon: Icons.remove_circle_outline,
                label: 'Add Expense',
                onPressed: () => context.push('/expenses/add'),
              ),
              _QuickActionButton(
                icon: Icons.add_circle_outline,
                label: 'Add Income',
                onPressed: () => context.push('/income/add'),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Text(
            'Recent Transactions',
            style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          if (recentTransactions.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: <Widget>[
                    Icon(
                      Icons.receipt_outlined,
                      size: 36,
                      color: colors.onSurfaceVariant,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'No transactions yet',
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Record lending, borrowing, customer orders, or expenses to see your latest activity here.',
                      textAlign: TextAlign.center,
                      style: textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            Column(
              children: recentTransactions.map((TransactionEntry tx) {
                final Color accent = tx.isInflow
                    ? financeColors.received
                    : financeColors.paidOrPayable;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Card(
                    child: ListTile(
                      onTap: () {
                        if (tx.referenceType == 'lending' &&
                            tx.referenceId.isNotEmpty) {
                          context.push('/lending/${tx.referenceId}');
                        } else if (tx.referenceType == 'borrowing' &&
                            tx.referenceId.isNotEmpty) {
                          context.push('/borrowing/${tx.referenceId}');
                        } else if (tx.referenceType == 'order' &&
                            tx.referenceId.isNotEmpty) {
                          context.push('/orders/${tx.referenceId}');
                        } else if (tx.referenceType == 'customer' &&
                            tx.referenceId.isNotEmpty) {
                          context.push('/customers/${tx.referenceId}');
                        } else if (tx.referenceType == 'expense') {
                          context.push('/expenses');
                        } else if (tx.referenceType == 'income') {
                          context.push('/income');
                        }
                      },
                      title: Text(
                        tx.typeLabel,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        '${tx.contactName.isNotEmpty ? '${tx.contactName} • ' : ''}${DateFormatter.formatDate(tx.occurredAt)}',
                      ),
                      trailing: Text(
                        CurrencyFormatter.formatPaise(tx.amountPaise),
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: accent,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.title,
    required this.subtitle,
    required this.amountPaise,
    required this.accentColor,
    required this.containerColor,
    required this.icon,
    this.onTap,
  });

  final String title;
  final String subtitle;
  final int amountPaise;
  final Color accentColor;
  final Color containerColor;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final ColorScheme colors = Theme.of(context).colorScheme;

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: containerColor,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(icon, size: 18, color: accentColor),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    CurrencyFormatter.formatPaise(amountPaise),
                    style: textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: colors.onSurface,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickActionButton extends StatelessWidget {
  const _QuickActionButton({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return ActionChip(
      avatar: Icon(icon, size: 18),
      label: Text(label),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      onPressed: onPressed,
    );
  }
}
